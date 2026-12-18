export interface FallSensorSnapshotData {
  sensorName?: string;
  x?: number;
  y?: number;
  z?: number;
}

export interface FallEmailTemplateInput {
  userName?: string | null;
  timestampIso: string;
  deviceInfo: string;
  sensorData?: FallSensorSnapshotData | null;
}

export interface BuiltEmailContent {
  subject: string;
  text: string;
  html: string;
}

function escapeHtml(raw: string): string {
  return raw
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

export function buildFallAlertEmailContent(
  input: FallEmailTemplateInput
): BuiltEmailContent {
  const displayUser = (input.userName ?? "").trim() || "Monitored User";
  const sensorLine = input.sensorData
    ? `ADXL345 Snapshot: X=${input.sensorData.x ?? "--"} m/s², Y=${
        input.sensorData.y ?? "--"
      } m/s², Z=${input.sensorData.z ?? "--"} m/s²`
    : "ADXL345 Snapshot: Unavailable at event time";

  const subject =
    "[FALL ALERT] Potential Fall Detected - Fall Detection System";

  const text = [
    "FALL DETECTED – SMART WEARABLE SAFETY SYSTEM",
    "============================================",
    `Monitored Person: ${displayUser}`,
    `Date & Time (UTC): ${input.timestampIso}`,
    `Device: ${input.deviceInfo}`,
    sensorLine,
    "",
    "Action Required: Please check on the user immediately and ensure they are safe.",
  ].join("\n");

  const safeUser = escapeHtml(displayUser);
  const safeTime = escapeHtml(input.timestampIso);
  const safeDevice = escapeHtml(input.deviceInfo);
  const safeSensor = escapeHtml(sensorLine);

  const html = `<!DOCTYPE html>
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
        A potential fall event was detected for <strong>${safeUser}</strong>.
        Please check on them immediately and ensure they are safe.
      </p>
      <table style="width:100%;border-collapse:collapse;font-size:14px;">
        <tr>
          <td style="padding:8px 0;color:#718096;width:150px;">Date &amp; Time (UTC)</td>
          <td style="padding:8px 0;font-weight:700;color:#142D4E;">${safeTime}</td>
        </tr>
        <tr>
          <td style="padding:8px 0;color:#718096;border-top:1px solid #E5EAF0;">Device</td>
          <td style="padding:8px 0;font-weight:600;border-top:1px solid #E5EAF0;">${safeDevice}</td>
        </tr>
        <tr>
          <td style="padding:8px 0;color:#718096;border-top:1px solid #E5EAF0;">Sensor Data</td>
          <td style="padding:8px 0;font-weight:600;border-top:1px solid #E5EAF0;">${safeSensor}</td>
        </tr>
      </table>
    </div>
  </div>
</body>
</html>`;

  return { subject, text, html };
}
