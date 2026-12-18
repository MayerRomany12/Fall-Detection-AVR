"""Links a physical ATmega32A wearable device ID to a Firebase Auth user UID."""

from __future__ import annotations

import argparse
from typing import Any, Dict, Optional


def build_device_document(
    device_id: str,
    owner_uid: str,
    device_info: str = "Wearable Node • ATmega32 + ADXL345 (UART Gateway)",
) -> Dict[str, Any]:
    """Builds the canonical `devices/{deviceId}` payload matching protocol_and_schema.md."""
    clean_device = device_id.strip()
    clean_uid = owner_uid.strip()
    if not clean_device:
        raise ValueError("device_id cannot be empty.")
    if not clean_uid:
        raise ValueError("owner_uid cannot be empty.")

    return {
        "deviceId": clean_device,
        "ownerUid": clean_uid,
        "sensorName": "ADXL345",
        "deviceInfo": device_info.strip()
        or "Wearable Node • ATmega32 + ADXL345 (UART Gateway)",
    }


def provision_device(
    owner_uid: str,
    device_id: str = "device_001",
    device_info: str = "Wearable Node • ATmega32 + ADXL345 (UART Gateway)",
    credentials_path: Optional[str] = None,
) -> Dict[str, Any]:
    """Writes `devices/{deviceId}` and sets `users/{uid}.linkedDeviceId` via Admin SDK."""
    import firebase_admin
    from firebase_admin import credentials, firestore

    payload = build_device_document(
        device_id=device_id,
        owner_uid=owner_uid,
        device_info=device_info,
    )

    if not firebase_admin._apps:
        if credentials_path:
            firebase_admin.initialize_app(credentials.Certificate(credentials_path))
        else:
            firebase_admin.initialize_app()

    db = firestore.client()
    db.collection("devices").document(payload["deviceId"]).set(payload, merge=True)
    db.collection("users").document(payload["ownerUid"]).set(
        {"linkedDeviceId": payload["deviceId"]}, merge=True
    )
    return payload


def _build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Provision & link an ATmega32 wearable deviceId to a Firebase Auth UID"
    )
    parser.add_argument(
        "--uid",
        required=True,
        help="Firebase Auth UID copied from Firebase Console -> Authentication",
    )
    parser.add_argument(
        "--device-id",
        default="device_001",
        help="Hardware device identifier (default: device_001)",
    )
    parser.add_argument(
        "--device-info",
        default="Wearable Node • ATmega32 + ADXL345 (UART Gateway)",
        help="Device label shown in Alert Details",
    )
    parser.add_argument(
        "--credentials",
        default=None,
        help="Path to Firebase Admin service account JSON (defaults to GOOGLE_APPLICATION_CREDENTIALS)",
    )
    return parser


def main() -> int:
    args = _build_parser().parse_args()
    result = provision_device(
        owner_uid=args.uid,
        device_id=args.device_id,
        device_info=args.device_info,
        credentials_path=args.credentials,
    )
    print(
        f"Provisioned device '{result['deviceId']}' -> ownerUid='{result['ownerUid']}' cleanly."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
