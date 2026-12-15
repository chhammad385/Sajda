# Semester project: Firebase features in Sajda

The university portal is the assignment's example scenario. Sajda keeps its own
use case: prayer, Quran, Tahajjud and goal tracking. No student/teacher screens
or academic data have been added.

## Module 1: Firestore CRUD and real-time data

Records live at `users/{uid}/records/{recordId}`. Creating/editing records through
the existing screens writes SQLite first. Transactional triggers queue durable
uploads; Firestore snapshot listeners apply remote changes and invalidate the
Riverpod screen providers. Deletion writes a tombstone so offline devices learn
about it. The cloud record repository owns Firestore reads and batch writes.
Account-owner rules protect records and device registrations. Existing records
without the new optional `sourceDeviceId` remain supported.

The current conflict policy is last server-accepted record write wins, not a
field-by-field merge. See SYNC.md for account migration and offline guarantees.

## Module 2: Firebase Cloud Messaging

Settings → Reminders → Sajda messages lets users opt in on each device.
The service requests permission, registers the FCM token under
`users/{uid}/devices/{installationId}`, handles token rotation, foreground
display, background/terminated notification taps and token deletion at logout.
Logout reports a failure if an active token cannot be invalidated; retry with
internet rather than leaving a signed-out subscription active.

Firebase Console can send public announcements on Spark without a backend.
The optional local sender sends generic push alerts to the same account's OTHER devices
when a prayer/Quran/Tahajjud/goal record is created, edited or deleted. The source
device is excluded. No notes, counts or worship details are sent in the payload.
Android shows background notifications; foreground messages use the existing
local notification service. Taps open the authenticated dashboard. Firestore,
not the notification payload, remains the authoritative source for records.

Duplicate events are reserved by event ID. Bursts are limited to one generic alert
per account per 30 seconds. These alerts are best effort: a server crash after
reservation or an FCM transient failure may lose an alert. It cannot lose the
underlying saved record. Invalid tokens are removed only if still current.
For a large production installation, use a durable task queue for delivery retries.

Prayer-time/streak alerts remain scheduled locally and work offline; they are
separate from FCM cloud alerts. FCM requires internet, permission and a sender
(Firebase Console or the optional running trusted process).
Android force-stop, battery restrictions and Do Not Disturb can affect delivery.

## Module 3: Layered architecture

Existing folder names are retained to avoid disrupting working features:

| Assignment layer | Sajda implementation |
| --- | --- |
| Models | `lib/data/models/`, `lib/data/settings/` |
| Views | `lib/features/` |
| Controllers/business logic | `lib/state/`, `lib/analytics/` |
| Services | `lib/services/` (sync, push lifecycle, reminders) |
| Repositories/data access | `lib/data/repositories/`, `lib/data/db/` |
| Utilities | `lib/core/` |

Riverpod supplies state and dependencies. Screens call actions/services rather
than writing Firestore documents. CloudRecordsRepository and
PushDevicesRepository encapsulate cloud data operations. Server credentials are
never bundled in Flutter; firebase-admin runs only in a trusted server/computer.

## Spark setup and live testing

On 2026-12-11, after correcting the Firebase CLI account, the Firestore rules
compiled and deployed successfully to `sajda-275a6`. Static analysis also passed.
Cloud Functions was not deployed and is NOT required by the default Spark setup.
The main firebase.json deploys only Firestore rules. The optional paid-plan
configuration is isolated in firebase.blaze.json; do not use it on Spark.
No billing plan was changed. Device registration and record synchronization rules
are deployed. FCM is available on Spark; automatic database-triggered sends need
a separate trusted process because Firestore alone does not send FCM messages.
The client retains a compatibility retry without `sourceDeviceId` for older
rules; account ownership restrictions remain enforced in either case.

1. Keep the Firebase project on Spark.
2. Sign in and enable Sajda messages on a device.
3. In Firebase Console → Messaging, create a notification campaign with a title
   and body, targeting the Sajda Android app. No custom data is needed for public
   announcements. For a test device, use its token from the owner's devices
   collection. Do not send private account information as a public campaign.
4. Test foreground, background, locked-phone display and tapping to dashboard.
5. For automatic record-change alerts, run the optional local sender below.
6. Create, edit and delete each record type on device A; verify device B refreshes
   while open and receives a generic notification while backgrounded/locked.
7. Tap the notification and confirm the dashboard opens. Verify a different
   account receives nothing. Sign out and confirm that device stops receiving.
8. Disable internet, edit records, restart, reconnect and verify pending changes
   upload and corresponding cloud data refreshes. Check permission denial and
   token registration retry, and confirm a batch import does not flood alerts.

### Optional automatic sender for a semester demonstration

`functions/spark_worker.js` runs on your own trusted computer using the Admin SDK.
It does not deploy to Firebase or require Blaze. Install dependencies using
`npm ci --prefix functions` (Node 22). Configure Application Default Credentials
for an account/service account with Firestore access and FCM send permission.
If using a service-account JSON, keep it OUTSIDE the project and set
`GOOGLE_APPLICATION_CREDENTIALS` to its absolute path in the process environment.
Never put that file in Flutter assets, Git, screenshots or a mobile app.

Run `node functions/spark_worker.js FIREBASE_USER_UID` for the demonstration
account. The UID is available in Firebase Authentication → Users.
The worker listens to that account's record changes and sends to its other
registered devices. Start it before editing records. Initial snapshots are
skipped to avoid notifying for old data. It does not catch up on changes made
while stopped. Your computer and process must stay running with internet;
24/7 automation requires an always-running trusted host. Firebase CLI login alone
does not configure Admin SDK credentials, and the worker has not been started.

Firestore reads/writes, device registrations and sender receipts use Spark quotas.
The sender watches only the selected demo account. Old `pushEvents` receipts can
be removed manually after the demo; the free configuration does not enable TTL.

The client intentionally uses the supported legacy token methods for compatibility
with Admin SDK `sendEachForMulticast`. Firebase Messaging 17 marks these deprecated
in favor of FID registration. Migrate client and server targeting together;
do not substitute a Firebase Installation ID for an FCM registration token.

No APK build is needed for static analysis, Dart tests or server policy tests.
Physical-device FCM delivery and deployed security-rule checks are separate
integration checks and must not be inferred from unit-test success.

References: https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages
and https://firebase.google.com/docs/functions/firestore-events
