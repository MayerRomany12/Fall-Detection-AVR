"""Trusted SMTP emergency email dispatcher capped at 3 recipients per alert."""

from __future__ import annotations

import html
import os
import smtplib
from dataclasses import dataclass
from email.message import EmailMessage
from typing import Any, Callable, Dict, List, Optional, Sequence

MAX_EMERGENCY_CONTACTS: int = 3


@dataclass(frozen=True)
class SmtpConfig:
    """SMTP connection settings loaded strictly from environment variables."""

    host: str
    port: int
    username: str
    password: str
    from_email: str
    use_tls: bool = True
    timeout_s: float = 15.0

    @classmethod
    def from_env(cls) -> Optional["SmtpConfig"]:
        host = os.getenv("SMTP_HOST", "").strip()
        user = os.getenv("SMTP_USER", "").strip()
        password = os.getenv("SMTP_PASSWORD", "").strip()
        from_email = os.getenv("SMTP_FROM_EMAIL", user).strip()
        port_raw = os.getenv("SMTP_PORT", "587").strip()
        use_tls_raw = os.getenv("SMTP_USE_TLS", "true").strip().lower()

        if not (host and user and password and from_email):
            return None

        return cls(
            host=host,
            port=int(port_raw),
            username=user,
            password=password,
            from_email=from_email,
            use_tls=use_tls_raw not in ("0", "false", "no"),
        )


@dataclass(frozen=True)
class EmailDeliveryResult:
    """Outcome summary returned after attempting fall alert email delivery."""

    status: str
    notified_count: int
    failed_recipients: List[str]
    skipped_duplicate: bool = False


def build_fall_alert_email(
    from_email: str,
    to_email: str,
    event_payload: Dict[str, Any],
    user_name: Optional[str] = None,
) -> EmailMessage:
    """Builds a clean text + HTML fall alert message with ADXL345 readings if available."""
    display_user = (user_name or "").strip() or "Monitored User"
    timestamp_str = str(event_payload.get("timestamp") or "Unknown time")
    device_info = str(
        event_payload.get("deviceInfo") or "Wearable Node • ATmega32 / ADXL345"
    )
    sensor_data = event_payload.get("sensorData")

    if isinstance(sensor_data, dict):
        sensor_line = (
            f"ADXL345 Snapshot: X={sensor_data.get('x')} m/s², "
            f"Y={sensor_data.get('y')} m/s², Z={sensor_data.get('z')} m/s²"
        )
    else:
        sensor_line = "ADXL345 Snapshot: Unavailable at event time"

    text_body = (
        "FALL DETECTED – SMART WEARABLE SAFETY SYSTEM\n"
        "============================================\n"
        f"Monitored Person: {display_user}\n"
        f"Date & Time (UTC): {timestamp_str}\n"
        f"Device: {device_info}\n"
        f"{sensor_line}\n\n"
        "Action Required: Please check on the user immediately and ensure they are safe.\n"
    )

    escaped_user = html.escape(display_user)
    escaped_time = html.escape(timestamp_str)
    escaped_device = html.escape(device_info)
    escaped_sensor = html.escape(sensor_line)

    html_body = f"""<!DOCTYPE html>
<html>
<body style="margin:0;padding:24px;background:#F4F7FA;font-family:Arial,sans-serif;color:#182B3D;">
  <div style="max-width:560px;margin:0 auto;background:#FFFFFF;border:1px solid #E5EAF0;border-radius:16px;overflow:hidden;">
    <div style="background:#E5484D;color:#FFFFFF;padding:20px 24px;">
      <div style="font-size:12px;letter-spacing:0.6px;text-transform:uppercase;opacity:0.9;">
        Fall Detection – Smart Wearable Safety System
      </div>
      <h1 style="margin:6px 0 0;font-size:22px;">Fall Detected – Immediate Attention Needed</h1>
    </div>
    <div style="padding:24px;">
      <p style="margin:0 0 16px;font-size:15px;line-height:1.5;">
        A potential fall event was detected for <strong>{escaped_user}</strong>.
        Please check on them immediately and ensure they are safe.
      </p>
      <table style="width:100%;border-collapse:collapse;font-size:14px;">
        <tr>
          <td style="padding:8px 0;color:#718096;width:150px;">Date &amp; Time (UTC)</td>
          <td style="padding:8px 0;font-weight:700;color:#142D4E;">{escaped_time}</td>
        </tr>
        <tr>
          <td style="padding:8px 0;color:#718096;border-top:1px solid #E5EAF0;">Device</td>
          <td style="padding:8px 0;font-weight:600;border-top:1px solid #E5EAF0;">{escaped_device}</td>
        </tr>
        <tr>
          <td style="padding:8px 0;color:#718096;border-top:1px solid #E5EAF0;">Sensor Data</td>
          <td style="padding:8px 0;font-weight:600;border-top:1px solid #E5EAF0;">{escaped_sensor}</td>
        </tr>
      </table>
    </div>
  </div>
</body>
</html>"""

    msg = EmailMessage()
    msg["Subject"] = "[FALL ALERT] Potential Fall Detected - Fall Detection System"
    msg["From"] = from_email
    msg["To"] = to_email
    msg.set_content(text_body)
    msg.add_alternative(html_body, subtype="html")
    return msg


class EmergencyEmailNotifier:
    """Sends fall alerts to at most 3 unique recipients with per-event deduplication."""

    def __init__(
        self,
        smtp_config: SmtpConfig,
        transport: Optional[Callable[[EmailMessage], None]] = None,
        max_recipients: int = MAX_EMERGENCY_CONTACTS,
    ) -> None:
        self.smtp_config = smtp_config
        self._transport = transport or self._send_via_smtp
        self.max_recipients = min(max(1, max_recipients), MAX_EMERGENCY_CONTACTS)
        self._dispatched_event_ids: set[str] = set()

    def _send_via_smtp(self, message: EmailMessage) -> None:
        with smtplib.SMTP(
            self.smtp_config.host,
            self.smtp_config.port,
            timeout=self.smtp_config.timeout_s,
        ) as server:
            if self.smtp_config.use_tls:
                server.starttls()
            server.login(self.smtp_config.username, self.smtp_config.password)
            server.send_message(message)

    def send_fall_alert(
        self,
        event_id: str,
        event_payload: Dict[str, Any],
        recipient_emails: Sequence[str],
        user_name: Optional[str] = None,
    ) -> EmailDeliveryResult:
        """Dispatches one email per unique valid recipient (up to max 3), avoiding retries."""
        if event_id in self._dispatched_event_ids:
            return EmailDeliveryResult(
                status="sent",
                notified_count=0,
                failed_recipients=[],
                skipped_duplicate=True,
            )

        unique_recipients: List[str] = []
        seen_lower: set[str] = set()
        for raw_email in recipient_emails:
            clean = raw_email.strip()
            lowered = clean.lower()
            if not clean or "@" not in clean or lowered in seen_lower:
                continue
            seen_lower.add(lowered)
            unique_recipients.append(clean)
            if len(unique_recipients) >= self.max_recipients:
                break

        if not unique_recipients:
            self._dispatched_event_ids.add(event_id)
            return EmailDeliveryResult(
                status="no_contacts",
                notified_count=0,
                failed_recipients=[],
            )

        sent_count = 0
        failed: List[str] = []
        for recipient in unique_recipients:
            message = build_fall_alert_email(
                from_email=self.smtp_config.from_email,
                to_email=recipient,
                event_payload=event_payload,
                user_name=user_name,
            )
            try:
                self._transport(message)
                sent_count += 1
            except Exception:
                failed.append(recipient)

        if sent_count > 0:
            self._dispatched_event_ids.add(event_id)

        if not failed:
            status = "sent"
        elif sent_count > 0:
            status = "partial_failed"
        else:
            status = "failed"

        return EmailDeliveryResult(
            status=status,
            notified_count=sent_count,
            failed_recipients=failed,
        )
