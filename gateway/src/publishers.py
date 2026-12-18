"""Output publishers for telemetry snapshots, fall events, and optional SMTP dispatch."""

from __future__ import annotations

import json
import threading
import time
from abc import ABC, abstractmethod
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional, Sequence, Tuple

from .email_notifier import MAX_EMERGENCY_CONTACTS, EmergencyEmailNotifier


class BasePublisher(ABC):
    """Abstract sink for gateway telemetry and fall event records."""

    @abstractmethod
    def publish_telemetry(self, device_id: str, payload: Dict[str, Any]) -> None:
        """Persists or logs the latest device telemetry snapshot."""

    @abstractmethod
    def publish_fall_event(self, event_id: str, payload: Dict[str, Any]) -> None:
        """Persists or logs a confirmed Fall Detected event."""

    def is_event_reviewed(self, event_id: str) -> bool:
        """Returns True if the given event has been marked reviewed in the backend."""
        return False

    def mark_event_reviewed(self, event_id: str, reviewed_by: str = "microswitch") -> None:
        """Marks the given fall event as reviewed in the backend (optional)."""


class InMemoryPublisher(BasePublisher):
    """Captures published payloads in memory for unit and integration tests."""

    def __init__(self) -> None:
        self.telemetry_history: List[Tuple[str, Dict[str, Any]]] = []
        self.fall_events: List[Tuple[str, Dict[str, Any]]] = []
        self.reviewed_event_ids: set[str] = set()

    def publish_telemetry(self, device_id: str, payload: Dict[str, Any]) -> None:
        self.telemetry_history.append((device_id, dict(payload)))

    def publish_fall_event(self, event_id: str, payload: Dict[str, Any]) -> None:
        self.fall_events.append((event_id, dict(payload)))

    def is_event_reviewed(self, event_id: str) -> bool:
        return event_id in self.reviewed_event_ids

    def mark_event_reviewed(self, event_id: str, reviewed_by: str = "microswitch") -> None:
        self.reviewed_event_ids.add(event_id)
        for eid, payload in self.fall_events:
            if eid == event_id:
                payload["status"] = "reviewed"
                payload["reviewedBy"] = reviewed_by


class ConsolePublisher(BasePublisher):
    """Prints telemetry summaries and fall alerts to stdout cleanly."""

    def __init__(
        self,
        verbose: bool = False,
        email_notifier: Optional[EmergencyEmailNotifier] = None,
        fallback_emails: Sequence[str] = (),
    ) -> None:
        self.verbose = verbose
        self.email_notifier = email_notifier
        self.fallback_emails = tuple(fallback_emails)
        self.telemetry_count: int = 0
        self.fall_event_count: int = 0

    def publish_telemetry(self, device_id: str, payload: Dict[str, Any]) -> None:
        self.telemetry_count += 1
        if self.verbose or not payload.get("isConnected", True):
            status = (
                "FALL"
                if payload.get("isFallDetected")
                else ("NORMAL" if payload.get("isConnected") else "OFFLINE")
            )
            print(
                f"[TELEMETRY] {device_id} | {status} | "
                f"x={payload.get('x')} y={payload.get('y')} z={payload.get('z')} m/s^2 | "
                f"samples={len(payload.get('recentSamples', []))}",
                flush=True,
            )

    def publish_fall_event(self, event_id: str, payload: Dict[str, Any]) -> None:
        self.fall_event_count += 1
        print(
            f"[FALL EVENT] {event_id} -> "
            f"{json.dumps(payload, ensure_ascii=False)}",
            flush=True,
        )
        if self.email_notifier is not None:
            result = self.email_notifier.send_fall_alert(
                event_id=event_id,
                event_payload=payload,
                recipient_emails=self.fallback_emails,
            )
            print(
                f"[EMAIL] {event_id} -> status={result.status} | "
                f"notified={result.notified_count} | skipped={result.skipped_duplicate}",
                flush=True,
            )


def _parse_utc_iso(value: Any) -> Any:
    if isinstance(value, str):
        return datetime.fromisoformat(value.replace("Z", "+00:00")).astimezone(
            timezone.utc
        )
    return value


class FirestorePublisher(BasePublisher):
    """Publishes telemetry and fall events to Cloud Firestore via firebase-admin."""

    def __init__(
        self,
        credentials_path: Optional[str] = None,
        email_notifier: Optional[EmergencyEmailNotifier] = None,
        fallback_emails: Sequence[str] = (),
    ) -> None:
        # Lazy-import firebase_admin so console/replay/unittest modes require only numpy.
        import firebase_admin
        from firebase_admin import credentials, firestore

        if not firebase_admin._apps:
            if credentials_path:
                cred = credentials.Certificate(credentials_path)
                firebase_admin.initialize_app(cred)
            else:
                firebase_admin.initialize_app()

        self._db = firestore.client()
        self.email_notifier = email_notifier
        self.fallback_emails = tuple(fallback_emails)
        self._lock = threading.Lock()
        self._latest_telemetry_job: Optional[Tuple[str, Dict[str, Any]]] = None
        self._telemetry_event = threading.Event()
        self._reviewed_cache: set[str] = set()
        self._pending_review_check: Optional[str] = None
        self._worker_thread = threading.Thread(
            target=self._telemetry_worker,
            name="firestore-telemetry-worker",
            daemon=True,
        )
        self._worker_thread.start()

    def fetch_owner_profile_and_contacts(
        self,
        owner_uid: str,
        max_contacts: int = MAX_EMERGENCY_CONTACTS,
    ) -> Tuple[Optional[str], List[str]]:
        """Loads monitored user's name and up to 3 registered emergency contact emails."""
        clean_uid = owner_uid.strip()
        if not clean_uid:
            return None, []

        user_doc = self._db.collection("users").document(clean_uid).get()
        user_data = user_doc.to_dict() if user_doc.exists else None
        full_name = (
            str(user_data.get("fullName")).strip()
            if isinstance(user_data, dict) and user_data.get("fullName")
            else None
        )

        contact_docs = (
            self._db.collection("users")
            .document(clean_uid)
            .collection("contacts")
            .limit(max(1, min(max_contacts, MAX_EMERGENCY_CONTACTS)))
            .get()
        )
        emails: List[str] = []
        for doc in contact_docs:
            data = doc.to_dict() or {}
            email = str(data.get("email") or "").strip()
            if email:
                emails.append(email)
        return full_name, emails

    def update_email_delivery_status(
        self,
        event_id: str,
        status: str,
        notified_count: int,
    ) -> None:
        """Records emergency email delivery audit state on `fallEvents/{eventId}`."""
        (
            self._db.collection("fallEvents")
            .document(event_id)
            .update(
                {
                    "emailDeliveryStatus": status,
                    "notifiedCount": notified_count,
                    "emailAttemptedAt": datetime.now(timezone.utc),
                }
            )
        )

    def _telemetry_worker(self) -> None:
        while True:
            self._telemetry_event.wait(timeout=0.5)
            self._telemetry_event.clear()

            with self._lock:
                tel_job = self._latest_telemetry_job
                self._latest_telemetry_job = None
                review_event_id = self._pending_review_check
                self._pending_review_check = None

            if tel_job is not None:
                device_id, doc = tel_job
                try:
                    (
                        self._db.collection("devices")
                        .document(device_id)
                        .collection("telemetry")
                        .document("latest")
                        .set(doc, merge=True)
                    )
                except Exception as exc:
                    print(
                        f"[FIRESTORE] telemetry write failed (will retry next tick): {exc}",
                        flush=True,
                    )

            if review_event_id is not None:
                try:
                    doc = self._db.collection("fallEvents").document(review_event_id).get()
                    if doc.exists and (doc.to_dict() or {}).get("status") == "reviewed":
                        with self._lock:
                            self._reviewed_cache.add(review_event_id)
                except Exception as exc:
                    print(
                        f"[FIRESTORE] review check failed for {review_event_id}: {exc}",
                        flush=True,
                    )

    def publish_telemetry(self, device_id: str, payload: Dict[str, Any]) -> None:
        doc = dict(payload)
        if "lastDataReceived" in doc and doc["lastDataReceived"] is not None:
            doc["lastDataReceived"] = _parse_utc_iso(doc["lastDataReceived"])
        with self._lock:
            self._latest_telemetry_job = (device_id, doc)
        self._telemetry_event.set()

    def _send_fcm_fall_push(self, event_id: str, payload: Dict[str, Any]) -> None:
        try:
            from firebase_admin import messaging

            device_id = str(payload.get("deviceId") or "device_001").strip() or "device_001"
            topic = f"fall_alerts_{device_id}"
            device_info = str(payload.get("deviceInfo") or "Wearable Node")
            msg = messaging.Message(
                topic=topic,
                notification=messaging.Notification(
                    title="Fall Detected!",
                    body=f"Emergency fall alert on {device_info}. Tap to review.",
                ),
                data={
                    "eventId": event_id,
                    "deviceId": device_id,
                    "triggerSource": str(payload.get("triggerSource") or "ai"),
                },
                android=messaging.AndroidConfig(
                    priority="high",
                    notification=messaging.AndroidNotification(
                        channel_id="fall_alerts_channel",
                        sound="default",
                        priority="max",
                        default_vibrate_timings=True,
                    ),
                ),
            )
            messaging.send(msg)
            print(f"[FCM] Sent fall push to topic {topic} ({event_id})", flush=True)
        except Exception as exc:
            print(f"[FCM] push failed for {event_id}: {exc}", flush=True)

    def is_event_reviewed(self, event_id: str) -> bool:
        with self._lock:
            if event_id in self._reviewed_cache:
                return True
            self._pending_review_check = event_id
        self._telemetry_event.set()
        return False

    def mark_event_reviewed(self, event_id: str, reviewed_by: str = "microswitch") -> None:
        with self._lock:
            self._reviewed_cache.add(event_id)
        threading.Thread(
            target=self._mark_event_reviewed_async,
            args=(event_id, reviewed_by),
            name=f"review-event-{event_id}",
            daemon=True,
        ).start()

    def _mark_event_reviewed_async(self, event_id: str, reviewed_by: str) -> None:
        doc_ref = self._db.collection("fallEvents").document(event_id)
        for attempt in range(6):
            try:
                doc_ref.update(
                    {
                        "status": "reviewed",
                        "reviewedAt": datetime.now(timezone.utc),
                        "reviewedBy": reviewed_by,
                    }
                )
                print(
                    f"[FIRESTORE] Marked {event_id} as reviewed ({reviewed_by}).",
                    flush=True,
                )
                return
            except Exception as exc:
                msg = str(exc).lower()
                if (
                    "notfound" in type(exc).__name__.lower()
                    or "not found" in msg
                    or "no document to update" in msg
                ) and attempt < 5:
                    time.sleep(0.5)
                    continue
                print(
                    f"[FIRESTORE] mark_event_reviewed failed for {event_id}: {exc}",
                    flush=True,
                )
                return

    def publish_fall_event(self, event_id: str, payload: Dict[str, Any]) -> None:
        threading.Thread(
            target=self._publish_fall_event_async,
            args=(event_id, dict(payload)),
            name=f"fall-event-{event_id}",
            daemon=True,
        ).start()

    def _publish_fall_event_async(
        self,
        event_id: str,
        payload: Dict[str, Any],
    ) -> None:
        doc = dict(payload)
        if "timestamp" in doc and doc["timestamp"] is not None:
            doc["timestamp"] = _parse_utc_iso(doc["timestamp"])
        with self._lock:
            already_reviewed = event_id in self._reviewed_cache
        if already_reviewed:
            doc["status"] = "reviewed"
            doc["reviewedAt"] = datetime.now(timezone.utc)
            doc["reviewedBy"] = "microswitch"
        # create() fails if event_id already exists, giving server-side duplicate protection.
        doc_ref = self._db.collection("fallEvents").document(event_id)
        try:
            doc_ref.create(doc)
        except Exception as exc:
            if (
                "AlreadyExists" in type(exc).__name__
                or "already exists" in str(exc).lower()
            ):
                return
            print(f"[FIRESTORE] fallEvent create failed for {event_id}: {exc}", flush=True)
            return

        if self.email_notifier is not None:
            threading.Thread(
                target=self._dispatch_email_async,
                args=(event_id, payload),
                name=f"fall-email-{event_id}",
                daemon=True,
            ).start()

        self._send_fcm_fall_push(event_id=event_id, payload=payload)

    def _dispatch_email_async(
        self,
        event_id: str,
        payload: Dict[str, Any],
    ) -> None:
        if self.email_notifier is None:
            return
        try:
            owner_uid = str(payload.get("ownerUid") or "").strip()
            if not owner_uid and payload.get("deviceId"):
                device_doc = (
                    self._db.collection("devices")
                    .document(str(payload["deviceId"]))
                    .get()
                )
                device_data = device_doc.to_dict() if device_doc.exists else None
                if isinstance(device_data, dict) and device_data.get("ownerUid"):
                    owner_uid = str(device_data["ownerUid"]).strip()

            user_name: Optional[str] = None
            recipients: List[str] = []
            if owner_uid:
                user_name, recipients = self.fetch_owner_profile_and_contacts(owner_uid)
            if not recipients and self.fallback_emails:
                recipients = list(self.fallback_emails)

            result = self.email_notifier.send_fall_alert(
                event_id=event_id,
                event_payload=payload,
                recipient_emails=recipients,
                user_name=user_name,
            )
            if not result.skipped_duplicate:
                self.update_email_delivery_status(
                    event_id=event_id,
                    status=result.status,
                    notified_count=result.notified_count,
                )
        except Exception as exc:
            print(f"[EMAIL] dispatch failed for {event_id}: {exc}", flush=True)
