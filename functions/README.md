# Fall Detection Cloud Functions (`functions/`)

Automatically dispatches emergency email notifications to up to **3** registered emergency contacts whenever a new `Fall Detected` document is created in `fallEvents/{eventId}`.

## Prerequisites
- Node.js 20+ installed locally
- Firebase Blaze pay-as-you-go plan enabled (required by Firebase for outbound external SMTP/API calls from Cloud Functions)
  > *If Blaze is not enabled, use the zero-cost Python Gateway fallback instead (`gateway/README.md` `--enable-smtp-email`).*

## Setup & Deploy

1. Install dependencies & compile TypeScript:
   ```bash
   cd functions
   npm install
   npm run build
   ```
2. Set SMTP secrets securely in Firebase Secret Manager (from project root):
   ```bash
   npx -y firebase-tools@latest functions:secrets:set SMTP_HOST
   npx -y firebase-tools@latest functions:secrets:set SMTP_PORT
   npx -y firebase-tools@latest functions:secrets:set SMTP_USER
   npx -y firebase-tools@latest functions:secrets:set SMTP_PASS
   npx -y firebase-tools@latest functions:secrets:set SMTP_FROM
   ```
3. Deploy Firestore rules, indexes, and the Cloud Function:
   ```bash
   npx -y firebase-tools@latest deploy --only functions,firestore
   ```
