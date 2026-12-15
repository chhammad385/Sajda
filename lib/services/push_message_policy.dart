/// Missing recipient means a public Firebase Console announcement. Private
/// updates must name the currently signed-in user.
bool acceptsPush({
  required String? currentUid,
  required bool enabled,
  required Map<String, dynamic> data,
}) =>
    currentUid != null &&
    enabled &&
    (data['uid'] == null || data['uid'] == currentUid);
