# Live End-to-End Setup Runbook – Fall Detection Project

Follow these steps in order to connect **Flutter Mobile App + Firebase + Python Gateway + Gmail SMTP + ATmega32A**.

---

## 1. Create the Firebase Project (Firebase Console)
1. Go to [Firebase Console](https://console.firebase.google.com/) → **Add project** (e.g., `fall-detection-safety`).
2. **Enable Authentication:** Open **Build → Authentication → Get started → Sign-in method**, enable **Email/Password**, and Save.
3. **Create Firestore Database:** Open **Build → Firestore Database → Create database**, start in **Production mode**, pick your nearest region, and create.
4. **Publish Security Rules:** Inside Firestore → **Rules** tab, paste the full contents of `firestore.rules` from this repository and click **Publish**.

---

## 2. Connect the Android App (`com.safety.falldetection`)
1. In Firebase Console → **Project Overview → Add app → Android**:
   - **Android package name:** `com.safety.falldetection`
   - **App nickname:** `Fall Detection`
2. Download **`google-services.json`** and place it at:
   ```text
   android/app/google-services.json
   ```
   *(Gradle automatically applies `com.google.gms.google-services` once this file exists in `android/app/`.)*

---

## 3. Generate Firebase Admin Key (For Python Gateway)
1. In Firebase Console → **Project Settings (gear icon) → Service accounts** → **Generate new private key**.
2. Save the downloaded JSON file **outside** this repository (for example `C:\keys\fall-detection-admin.json`). **Never commit or move this key into `e:\term7\Fall_Detection_Project`.**
3. In PowerShell (before running gateway commands):
   ```powershell
   $env:GOOGLE_APPLICATION_CREDENTIALS = "C:\keys\fall-detection-admin.json"
   ```

---

## 4. Configure Free SMTP Email Alerts (Gmail App Password)
1. On a Google/Gmail account with 2-Step Verification enabled, open **Google Account → Security → App passwords**, generate a 16-character App Password for `Mail`.
2. In the same PowerShell terminal:
   ```powershell
   $env:SMTP_HOST = "smtp.gmail.com"
   $env:SMTP_PORT = "587"
   $env:SMTP_USER = "your-sender@gmail.com"
   $env:SMTP_PASSWORD = "your-16-char-app-password"
   $env:SMTP_FROM_EMAIL = "your-sender@gmail.com"
   $env:SMTP_USE_TLS = "true"
   ```

---

## 5. Create Your Account & Link `device_001`
1. Run the Flutter app on your Android device or emulator:
   ```powershell
   flutter run
   ```
2. Tap **Sign Up**, register your account, and add up to **3** emergency contacts (e.g., family emails) in **Contacts → Add Contact**.
3. Open Firebase Console → **Authentication → Users**, copy your **User UID**.
4. Link your account to `device_001`:
   ```powershell
   python gateway/provision_device.py --uid <YOUR_USER_UID> --device-id device_001
   ```

---

## 6. First Live End-to-End Test (Without Hardware Yet)
Replay a real SisFall fall recording at 1x real-time speed directly into Firebase + SMTP:
```powershell
python gateway/main.py --replay-sisfall fall_detection_ai/samples/F05_SA03_R01.txt --speed 1 --publisher firestore --device-id device_001 --owner-uid <YOUR_USER_UID> --enable-smtp-email
```
**Verify:**
- Home Dashboard updates `X, Y, Z` (`m/s²`) and the **Acceleration Over Time** chart live.
- At the impact peak, Home turns red (**Fall Detected**), the alert appears in **Alerts** and **History**, and all registered contacts (up to **3**) receive the email alert.
- Open **Alert Details** → tap **Mark as Reviewed** → status updates cleanly in Firestore.

---

## 7. Connect Real ATmega32A Hardware (`Eta32-MINI`)
1. Confirm `ADXL345_DATA_FORMAT_VALUE` is `0x0B` (`±16g`) and follow `Fall-Detection-AVR-main/FallDetection_APP_V4_Final/FallDetection_Firmware/DOCS/Bringup_Checklist.md` before flashing.
2. Plug in the `CH340` USB-TTL cable, check its COM port in Device Manager (e.g. `COM5`), and run:
   ```powershell
   python gateway/main.py --port COM5 --baud 9600 --publisher firestore --device-id device_001 --owner-uid <YOUR_USER_UID> --send-advisory --enable-smtp-email
   ```
