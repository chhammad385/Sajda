const { initializeApp } = require('firebase-admin/app');
const { onDocumentWritten } = require('firebase-functions/v2/firestore');
const { notifyRecordChange } = require('./record_dispatcher');
initializeApp();
exports.notifyRecordChange = onDocumentWritten({
  document: 'users/{uid}/records/{recordId}', region: 'us-central1', retry: true,
}, notifyRecordChange);
