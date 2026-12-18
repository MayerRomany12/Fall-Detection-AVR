import { initializeApp } from "firebase-admin/app";
import { FieldValue, getFirestore, Timestamp } from "firebase-admin/firestore";
import { logger } from "firebase-functions/v2";
import { onDocumentCreated } from "firebase-functions/v2/firestore";
import { defineSecret } from "firebase-functions/params";
import nodemailer from "nodemailer";

import {
  buildFallAlertEmailContent,
  FallSensorSnapshotData,
} from "./email_template";

initializeApp();
const db = getFirestore();

const MAX_EMERGENCY_CONTACTS = 3;

// Stored securely in Firebase Secret Manager (never shipped in Flutter client code).
const smtpHost = defineSecret("SMTP_HOST");
const smtpPort = defineSecret("SMTP_PORT");
const smtpUser = defineSecret("SMTP_USER");
const smtpPass = defineSecret("SMTP_PASS");
const smtpFrom = defineSecret("SMTP_FROM");

function resolveTimestampIso(raw: unknown): string {
  if (raw instanceof Timestamp) {
    return raw.toDate().toISOString();
  }
  if (typeof raw === "string" && raw.trim().length > 0) {
    return raw.trim();
  }
  return new Date().toISOString();
}

export const onFallEventCreated = onDocumentCreated(
  {
    document: "fallEvents/{eventId}",
    secrets: [smtpHost, smtpPort, smtpUser, smtpPass, smtpFrom],
    retry: false,
  },
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) {
      return;
    }

    const eventRef = snapshot.ref;
    const eventId = event.params.eventId;

    // Transactional idempotency guard: ensure only one execution dispatches emails.
    const acquired = await db.runTransaction(async (tx) => {
      const fresh = await tx.get(eventRef);
      if (!fresh.exists) {
        return false;
      }
      const data = fresh.data() ?? {};
      if (data.eventType !== "Fall Detected") {
        return false;
      }
      const status = String(data.emailDeliveryStatus ?? "pending");
      if (status === "sending" || status === "sent" || status === "no_contacts") {
        return false;
      }
      tx.update(eventRef, {
        emailDeliveryStatus: "sending",
        emailAttemptedAt: FieldValue.serverTimestamp(),
      });
      return true;
    });

    if (!acquired) {
      logger.info("Skipping fall email dispatch (already processed or non-fall).", {
        eventId,
      });
      return;
    }

    const eventData = snapshot.data();
    let ownerUid =
      typeof eventData.ownerUid === "string" ? eventData.ownerUid.trim() : "";

    if (!ownerUid && typeof eventData.deviceId === "string") {
      const deviceDoc = await db
        .collection("devices")
        .doc(eventData.deviceId.trim())
        .get();
      const deviceOwner = deviceDoc.data()?.ownerUid;
      if (typeof deviceOwner === "string") {
        ownerUid = deviceOwner.trim();
      }
    }

    if (!ownerUid) {
      await eventRef.update({
        emailDeliveryStatus: "no_contacts",
        notifiedCount: 0,
      });
      return;
    }

    const [userDoc, contactsSnap] = await Promise.all([
      db.collection("users").doc(ownerUid).get(),
      db
        .collection("users")
        .doc(ownerUid)
        .collection("contacts")
        .limit(MAX_EMERGENCY_CONTACTS)
        .get(),
    ]);

    const seenEmails = new Set<string>();
    const recipients: string[] = [];
    for (const contactDoc of contactsSnap.docs) {
      const rawEmail = contactDoc.data().email;
      if (typeof rawEmail !== "string") {
        continue;
      }
      const clean = rawEmail.trim();
      const lower = clean.toLowerCase();
      if (!clean || !clean.includes("@") || seenEmails.has(lower)) {
        continue;
      }
      seenEmails.add(lower);
      recipients.push(clean);
      if (recipients.length >= MAX_EMERGENCY_CONTACTS) {
        break;
      }
    }

    if (recipients.length === 0) {
      await eventRef.update({
        emailDeliveryStatus: "no_contacts",
        notifiedCount: 0,
      });
      return;
    }

    const userName =
      typeof userDoc.data()?.fullName === "string"
        ? userDoc.data()?.fullName
        : null;
    const deviceInfo =
      typeof eventData.deviceInfo === "string" && eventData.deviceInfo.trim()
        ? eventData.deviceInfo.trim()
        : "Wearable Node • ATmega32 / ADXL345";
    const sensorData =
      eventData.sensorData && typeof eventData.sensorData === "object"
        ? (eventData.sensorData as FallSensorSnapshotData)
        : null;

    const emailContent = buildFallAlertEmailContent({
      userName,
      timestampIso: resolveTimestampIso(eventData.timestamp),
      deviceInfo,
      sensorData,
    });

    const portNumber = Number.parseInt(smtpPort.value() || "587", 10);
    const transporter = nodemailer.createTransport({
      host: smtpHost.value(),
      port: Number.isFinite(portNumber) ? portNumber : 587,
      secure: portNumber === 465,
      auth: {
        user: smtpUser.value(),
        pass: smtpPass.value(),
      },
    });

    let sentCount = 0;
    let failCount = 0;

    for (const recipient of recipients) {
      try {
        await transporter.sendMail({
          from: smtpFrom.value() || smtpUser.value(),
          to: recipient,
          subject: emailContent.subject,
          text: emailContent.text,
          html: emailContent.html,
        });
        sentCount += 1;
      } catch (err) {
        failCount += 1;
        logger.error("Failed to send fall alert email to recipient.", {
          eventId,
          recipient,
          error: String(err),
        });
      }
    }

    const finalStatus =
      failCount === 0
        ? "sent"
        : sentCount > 0
          ? "partial_failed"
          : "failed";

    await eventRef.update({
      emailDeliveryStatus: finalStatus,
      notifiedCount: sentCount,
      emailAttemptedAt: FieldValue.serverTimestamp(),
    });
  }
);
