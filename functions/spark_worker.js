// Optional semester-demo sender. Runs on your own trusted computer, not Cloud
// Functions. Requires Application Default Credentials with Firestore/FCM access.
const { initializeApp, applicationDefault } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { createHash } = require('node:crypto');
const { notifyRecordChange } = require('./record_dispatcher');

const uid = process.argv[2];
if (!uid || uid.includes('/') || uid.length > 128) {
  console.error('Usage: node functions/spark_worker.js FIREBASE_USER_UID');
  process.exit(1);
}
initializeApp({ credential: applicationDefault(), projectId: 'sajda-275a6' });
let ready = false;
let previous = new Map();
let queue = Promise.resolve();
const unsubscribe = getFirestore().collection('users').doc(uid).collection('records')
  .onSnapshot(snapshot => {
    if (!ready) {
      previous = new Map(snapshot.docs.map(doc => [doc.id, doc.data()]));
      ready = true;
      console.log('Listening for NEW Sajda changes. Keep this process running.');
      return;
    }
    for (const change of snapshot.docChanges()) {
      const before = previous.get(change.doc.id);
      const after = change.type === 'removed' ? undefined : change.doc.data();
      if (after) previous.set(change.doc.id, after);
      else previous.delete(change.doc.id);
      const id = createHash('sha256').update(JSON.stringify([
        uid, change.doc.id, after?.revision,
      ])).digest('hex');
      queue = queue.then(() => notifyRecordChange({
        id, params: { uid, recordId: change.doc.id },
        data: { before: { data: () => before }, after: { data: () => after } },
      })).catch(error => console.error('Notification failed:', error.code || error.message));
    }
  }, error => {
    console.error('Listener stopped:', error.code || error.message);
    process.exitCode = 1;
  });
process.on('SIGINT', () => {
  unsubscribe();
  queue.finally(() => process.exit(0));
});
