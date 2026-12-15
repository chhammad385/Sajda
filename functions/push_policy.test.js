const { test } = require('node:test');
const assert = require('node:assert/strict');
const { shouldNotify, recipients } = require('./push_policy');
const record = { kind: 'prayer_records', sourceDeviceId: 'phone-a', revision: 'a', deleted: false };
test('creates, edits and deletions notify; echoes and legacy uploads do not', () => {
  assert.equal(shouldNotify(null, record), true);
  assert.equal(shouldNotify(record, { ...record, revision: 'b' }), true);
  assert.equal(shouldNotify(record, { ...record, revision: 'b', deleted: true }), true);
  assert.equal(shouldNotify(record, record), false);
  assert.equal(shouldNotify(null, { ...record, deleted: true }), false);
  assert.equal(shouldNotify(null, { ...record, sourceDeviceId: undefined }), false);
  assert.equal(shouldNotify(record, null), false);
});
test('excludes originating device and duplicate tokens', () => {
  assert.deepEqual(recipients([
    { id: 'phone-a', token: 'a' }, { id: 'phone-b', token: 'b' },
    { id: 'phone-c', token: 'b' }, { id: 'phone-d' },
  ], 'phone-a'), [{ id: 'phone-b', token: 'b' }]);
});
