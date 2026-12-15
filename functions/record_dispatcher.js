const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');
const { shouldNotify, recipients } = require('./push_policy');

async function notifyRecordChange(event) {
  const before = event.data.before.data();
  const after = event.data.after.data();
  if (!shouldNotify(before, after)) return;
  const db = getFirestore();
  const receipt = db.collection('pushEvents').doc(event.id);
  const throttle = db.collection('users').doc(event.params.uid).collection('pushState').doc('updates');
  const claimed = await db.runTransaction(async tx => {
    const snapshot = await tx.get(receipt);
    if (snapshot.exists) return false;
    const previous = await tx.get(throttle);
    const now = Date.now();
    tx.create(receipt, { createdAt: FieldValue.serverTimestamp(), uid: event.params.uid,
      expiresAt: new Date(now + 7 * 86400000) });
    // Bulk imports and rapid edits produce one generic alert per 30 seconds.
    if (now - (previous.data()?.lastSentMs || 0) < 30000) return false;
    tx.set(throttle, { lastSentMs: now });
    return true;
  });
  if (!claimed) return;
  // Best-effort alerts: reserve before sending to avoid duplicate sends on event
  // redelivery. A crash after reservation can lose an alert; data sync is durable.
  const devices = await db.collection('users').doc(event.params.uid).collection('devices').get();
  const targets = recipients(devices.docs.map(doc => ({ id: doc.id, ...doc.data(), ref: doc.ref })), after.sourceDeviceId);
  for (let offset = 0; offset < targets.length; offset += 500) {
    const chunk = targets.slice(offset, offset + 500);
    const result = await getMessaging().sendEachForMulticast({
      tokens: chunk.map(device => device.token),
      notification: { title: 'Sajda updated', body: 'Your records changed on another device. Open Sajda to see the latest updates.' },
      data: { uid: event.params.uid, type: 'records_changed' },
      android: { priority: 'high', ttl: 3600000, collapseKey: 'sajda-records',
        notification: { channelId: 'sajda_cloud_updates', tag: 'sajda-records', visibility: 'private' } },
    });
    await Promise.all(result.responses.map(async (response, index) => {
      if (['messaging/registration-token-not-registered', 'messaging/invalid-registration-token'].includes(response.error?.code)) {
        const target = chunk[index];
        await db.runTransaction(async tx => {
          const current = await tx.get(target.ref);
          if (current.data()?.token === target.token) tx.delete(target.ref);
        });
      }
    }));
  }
}
module.exports = { notifyRecordChange };
