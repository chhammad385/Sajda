# Offline synchronization

Install updates over the existing app using the same package and signing key.
Do not uninstall or clear app storage before migration.

The first verified account to open the dashboard owns the existing sajda.db.
The ownership marker is persisted locally before migration. Other accounts use
separate SQLite files. Existing records are queued once in an atomic transaction.

Prayer, Quran, Tahajjud and goal records are synchronized under
users/{uid}/records. Device preferences, location and notification permissions
remain local. All local insert/update/delete operations, including backup import
and reset, enqueue durable changes using SQLite triggers. Deletes upload a
tombstone instead of removing a cloud document. Downloaded changes suppress the
triggers to avoid endless upload/download loops.

The app checks the durable queue every three seconds while running. Firestore
handles network reconnection; app restart resumes any unacknowledged changes.
No background execution is promised when Android stops or force-closes the app.
Settings shows pending, waiting, failure, or synced status.

For concurrent edits to the same record, the last write accepted by Firestore
wins. A local pending edit is retained until acknowledged. A server refresh after
upload reconciles remote changes. This is record-level, not field-level merging.

The original local data remains in place. It is not removed after upload.
Firestore rules allow only the authenticated owner to read/write their records.

Validation: test/offline_queue_test.dart checks legacy ownership, account
isolation, durable restart recovery, newer-edit preservation, deletion tombstones,
transaction rollback and suppression of remote-write echoes.
Live two-device and airplane-mode testing is still required before claiming
end-to-end verification on a physical phone.
