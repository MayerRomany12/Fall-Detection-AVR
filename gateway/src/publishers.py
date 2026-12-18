"""Output publishers for telemetry snapshots, fall events, and optional SMTP dispatch."""

from __future__ import annotations

import json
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


class InMemoryPublisher(BasePublisher):
    """Captures published payloads in memory for unit and integration tests."""

    def __init__(self) -> None:
        self.telemetry_history: List[Tuple[str, Dict[str, Any]]] = []
        self.fall_events: List[Tuple[str, Dict[str, Any]]] = []

    def publish_telemetry(self, device_id: str, payload: Dict[str, Any]) -> None:
        self.telemetry_history.append((device_id, dict(payload)))

    def publish_fall_event(self, event_id: str, payload: Dict[str, Any]) -> None:
        self.fall_events.append((event_id, dict(payload)))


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

    def publish_telemetry(self, device_id: str, payload: Dict[str, Any]) -> None:
        doc = dict(payload)
        if "lastDataReceived" in doc and doc["lastDataReceived"] is not None:
            doc["lastDataReceived"] = _parse_utc_iso(doc["lastDataReceived"])
        (
            self._db.collection("devices")
            .document(device_id)
            .collection("telemetry")
            .document("latest")
            .set(doc, merge=True)
        )

    def publish_fall_event(self, event_id: str, payload: Dict[str, Any]) -> None:
        doc = dict(payload)
        if "timestamp" in doc and doc["timestamp"] is not None:
            doc["timestamp"] = _parse_utc_iso(doc["timestamp"])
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
            raise

        if self.email_notifier is None:
            return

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
