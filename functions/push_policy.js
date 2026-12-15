const kinds = new Set(['prayer_records', 'quran_records', 'tahajjud_records', 'goals']);
function shouldNotify(before, after) {
  return !!after && kinds.has(after.kind) && typeof after.sourceDeviceId === 'string' &&
    after.sourceDeviceId.length > 0 &&
    (!before || before.revision !== after.revision) &&
    !(after.deleted && (!before || before.deleted));
}
function recipients(devices, sourceDeviceId) {
  const seen = new Set();
  return devices.filter(device => {
    if (device.id === sourceDeviceId || !device.token || seen.has(device.token)) return false;
    seen.add(device.token);
    return true;
  });
}
module.exports = { shouldNotify, recipients };
