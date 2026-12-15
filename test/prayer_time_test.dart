import 'package:flutter_test/flutter_test.dart';
import 'package:sajda/core/constants.dart';
import 'package:sajda/services/prayer_time_service.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  setUpAll(() => tzdata.initializeTimeZones());

  // Sahiwal, Pakistan coordinates (not hardcoded times - computed by engine).
  const lat = 30.6667;
  const lng = 73.1;
  const tzId = 'Asia/Karachi';
  const noAdjust = <PrayerName, int>{};

  group('PrayerTimeService.compute', () {
    test('produces prayers in correct chronological order', () {
      final t = PrayerTimeService.compute(
        dateKey: '2026-06-15',
        latitude: lat,
        longitude: lng,
        timezoneId: tzId,
        methodKey: 'karachi',
        madhabKey: 'hanafi',
        highLatitudeRuleKey: 'middleOfTheNight',
        adjustments: noAdjust,
      );
      expect(t.fajr.isBefore(t.sunrise), isTrue);
      expect(t.sunrise.isBefore(t.dhuhr), isTrue);
      expect(t.dhuhr.isBefore(t.asr), isTrue);
      expect(t.asr.isBefore(t.maghrib), isTrue);
      expect(t.maghrib.isBefore(t.isha), isTrue);
      expect(t.isha.isBefore(t.nextFajr), isTrue);
    });

    test('times are in the requested timezone', () {
      final t = PrayerTimeService.compute(
        dateKey: '2026-06-15',
        latitude: lat,
        longitude: lng,
        timezoneId: tzId,
        methodKey: 'karachi',
        madhabKey: 'hanafi',
        highLatitudeRuleKey: 'middleOfTheNight',
        adjustments: noAdjust,
      );
      expect(t.dhuhr.location.name, 'Asia/Karachi');
      // Dhuhr is around local midday for this longitude.
      expect(t.dhuhr.hour, inInclusiveRange(11, 13));
    });

    test('is deterministic for the same inputs (offline, repeatable)', () {
      final a = PrayerTimeService.compute(
        dateKey: '2026-01-10',
        latitude: lat,
        longitude: lng,
        timezoneId: tzId,
        methodKey: 'karachi',
        madhabKey: 'hanafi',
        highLatitudeRuleKey: 'middleOfTheNight',
        adjustments: noAdjust,
      );
      final b = PrayerTimeService.compute(
        dateKey: '2026-01-10',
        latitude: lat,
        longitude: lng,
        timezoneId: tzId,
        methodKey: 'karachi',
        madhabKey: 'hanafi',
        highLatitudeRuleKey: 'middleOfTheNight',
        adjustments: noAdjust,
      );
      expect(a.fajr, b.fajr);
      expect(a.isha, b.isha);
    });

    test('computes future and past dates without any network', () {
      final past = PrayerTimeService.compute(
        dateKey: '2020-01-01',
        latitude: lat,
        longitude: lng,
        timezoneId: tzId,
        methodKey: 'karachi',
        madhabKey: 'hanafi',
        highLatitudeRuleKey: 'middleOfTheNight',
        adjustments: noAdjust,
      );
      final future = PrayerTimeService.compute(
        dateKey: '2030-12-31',
        latitude: lat,
        longitude: lng,
        timezoneId: tzId,
        methodKey: 'karachi',
        madhabKey: 'hanafi',
        highLatitudeRuleKey: 'middleOfTheNight',
        adjustments: noAdjust,
      );
      expect(past.fajr.year, 2020);
      expect(future.fajr.year, anyOf(2030, 2031));
    });

    test('manual adjustment shifts the calculated time by the given minutes',
        () {
      final base = PrayerTimeService.compute(
        dateKey: '2026-06-15',
        latitude: lat,
        longitude: lng,
        timezoneId: tzId,
        methodKey: 'karachi',
        madhabKey: 'hanafi',
        highLatitudeRuleKey: 'middleOfTheNight',
        adjustments: const {},
      );
      final adjusted = PrayerTimeService.compute(
        dateKey: '2026-06-15',
        latitude: lat,
        longitude: lng,
        timezoneId: tzId,
        methodKey: 'karachi',
        madhabKey: 'hanafi',
        highLatitudeRuleKey: 'middleOfTheNight',
        adjustments: const {PrayerName.fajr: 5},
      );
      final diff = adjusted.fajr.difference(base.fajr).inMinutes;
      expect(diff, 5);
    });

    test('Hanafi Asr is later than Shafi Asr', () {
      final hanafi = PrayerTimeService.compute(
        dateKey: '2026-06-15',
        latitude: lat,
        longitude: lng,
        timezoneId: tzId,
        methodKey: 'karachi',
        madhabKey: 'hanafi',
        highLatitudeRuleKey: 'middleOfTheNight',
        adjustments: noAdjust,
      );
      final shafi = PrayerTimeService.compute(
        dateKey: '2026-06-15',
        latitude: lat,
        longitude: lng,
        timezoneId: tzId,
        methodKey: 'karachi',
        madhabKey: 'shafi',
        highLatitudeRuleKey: 'middleOfTheNight',
        adjustments: noAdjust,
      );
      expect(hanafi.asr.isAfter(shafi.asr), isTrue);
    });
  });
}
