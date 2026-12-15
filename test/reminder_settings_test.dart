import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sajda/data/settings/app_settings.dart';

void main() {
  test('selected tone and vibration survive saving and unrelated changes', () {
    final settings = AppSettings.defaults().copyWith(
      soundMode: NotificationSoundMode.custom,
      reminderSoundUri: 'content://media/internal/audio/media/42',
      reminderVibration: false,
    );
    final restored = AppSettings.fromMap(
      Map<String, Object?>.from(jsonDecode(settings.toJson()) as Map),
    ).copyWith(streakRemindersEnabled: true);
    expect(restored.soundMode, NotificationSoundMode.custom);
    expect(restored.reminderSoundUri, settings.reminderSoundUri);
    expect(restored.reminderVibration, isFalse);
    expect(
      restored
          .copyWith(soundMode: NotificationSoundMode.silent)
          .copyWith(reminderVibration: true)
          .reminderVibration,
      isTrue,
    );
  });
  test('old preferences keep vibration and migrate unavailable voice mode', () {
    final restored = AppSettings.fromMap({'soundMode': 'voice'});
    expect(restored.soundMode, NotificationSoundMode.defaultSound);
    expect(restored.reminderVibration, isTrue);
  });
}
