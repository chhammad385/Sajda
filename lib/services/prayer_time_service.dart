import 'package:adhan_dart/adhan_dart.dart' as adhan;
import 'package:timezone/timezone.dart' as tz;

import '../core/constants.dart';
import '../core/date_key.dart';
import '../data/settings/app_settings.dart';

/// Calculated prayer times for a single day in a specific timezone. All times
/// are [tz.TZDateTime] in the location's zone so countdowns and scheduling are
/// correct even when the chosen location differs from the device zone.
class DailyPrayerTimes {
  final String dateKey;
  final tz.TZDateTime fajr;
  final tz.TZDateTime sunrise;
  final tz.TZDateTime dhuhr;
  final tz.TZDateTime asr;
  final tz.TZDateTime maghrib;
  final tz.TZDateTime isha;
  final tz.TZDateTime nextFajr; // next day's Fajr (Isha end boundary)
  final tz.TZDateTime lastThirdOfNight; // for Tahajjud guidance

  const DailyPrayerTimes({
    required this.dateKey,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.nextFajr,
    required this.lastThirdOfNight,
  });

  tz.TZDateTime startOf(PrayerName p) {
    switch (p) {
      case PrayerName.fajr:
        return fajr;
      case PrayerName.dhuhr:
        return dhuhr;
      case PrayerName.asr:
        return asr;
      case PrayerName.maghrib:
        return maghrib;
      case PrayerName.isha:
        return isha;
    }
  }

  /// The reliable end boundary for each prayer per the selected calculation
  /// rules. Fajr ends at sunrise; Isha ends at the next day's Fajr.
  tz.TZDateTime endOf(PrayerName p) {
    switch (p) {
      case PrayerName.fajr:
        return sunrise;
      case PrayerName.dhuhr:
        return asr;
      case PrayerName.asr:
        return maghrib;
      case PrayerName.maghrib:
        return isha;
      case PrayerName.isha:
        return nextFajr;
    }
  }

  Map<PrayerName, tz.TZDateTime> get byPrayer => {
        for (final p in PrayerName.values) p: startOf(p),
      };
}

/// The next prayer and the moment it starts, used for the home countdown.
class NextPrayerInfo {
  final PrayerName prayer;
  final tz.TZDateTime time;
  final bool isTomorrow;
  const NextPrayerInfo(this.prayer, this.time, this.isTomorrow);
}

/// The prayer currently in progress, its start, and its end (= next prayer
/// start). Used as the focus of the home hero card.
class CurrentPrayerInfo {
  final PrayerName prayer;
  final tz.TZDateTime start;
  final tz.TZDateTime end;
  const CurrentPrayerInfo(this.prayer, this.start, this.end);
}

class PrayerTimeService {
  final Map<String, DailyPrayerTimes> _cache = {};
  String _cacheSignature = '';

  /// Clears the in-memory cache (call when calculation settings change).
  void invalidate() => _cache.clear();

  tz.Location _location(String tzId) {
    try {
      return tz.getLocation(tzId);
    } catch (_) {
      return tz.getLocation('UTC');
    }
  }

  /// Returns prayer times for [dateKey] using [settings], computing locally and
  /// caching the result. Works fully offline.
  DailyPrayerTimes forDate(String dateKey, AppSettings settings) {
    final sig = _signatureOf(settings);
    if (sig != _cacheSignature) {
      _cache.clear();
      _cacheSignature = sig;
    }
    final cached = _cache[dateKey];
    if (cached != null) return cached;

    final result = compute(
      dateKey: dateKey,
      latitude: settings.latitude,
      longitude: settings.longitude,
      timezoneId: settings.timezone,
      methodKey: settings.calculationMethodKey,
      madhabKey: settings.madhabKey,
      highLatitudeRuleKey: settings.highLatitudeRuleKey,
      adjustments: settings.adjustments,
    );
    _cache[dateKey] = result;
    return result;
  }

  NextPrayerInfo nextPrayer(AppSettings settings, {tz.TZDateTime? now}) {
    final loc = _location(settings.timezone);
    final n = now ?? tz.TZDateTime.now(loc);
    final today = forDate(DateKey.of(n), settings);
    for (final p in PrayerName.values) {
      final t = today.startOf(p);
      if (t.isAfter(n)) return NextPrayerInfo(p, t, false);
    }
    // After Isha -> tomorrow's Fajr.
    final tomorrow =
        forDate(DateKey.of(n.add(const Duration(days: 1))), settings);
    return NextPrayerInfo(PrayerName.fajr, tomorrow.fajr, true);
  }

  /// The prayer currently in progress — active from its own start until the
  /// next prayer begins. [end] is when it gives way to the next prayer (its
  /// practical end), which equals the next prayer's start time.
  CurrentPrayerInfo currentPrayer(AppSettings settings, {tz.TZDateTime? now}) {
    final loc = _location(settings.timezone);
    final n = now ?? tz.TZDateTime.now(loc);
    final today = forDate(DateKey.of(n), settings);
    final next = nextPrayer(settings, now: n);

    // Latest prayer whose start is at or before now.
    PrayerName? curName;
    tz.TZDateTime? curStart;
    for (final p in PrayerName.values) {
      final s = today.startOf(p);
      if (!s.isAfter(n)) {
        curName = p;
        curStart = s;
      }
    }

    if (curName != null && curStart != null) {
      // Current prayer ends when the next one starts.
      return CurrentPrayerInfo(curName, curStart, next.time);
    }

    // Before today's Fajr: Isha (from yesterday) is still current.
    final yesterday =
        forDate(DateKey.of(n.subtract(const Duration(days: 1))), settings);
    return CurrentPrayerInfo(PrayerName.isha, yesterday.isha, today.fajr);
  }

  String _signatureOf(AppSettings s) =>
      '${s.latitude},${s.longitude},${s.timezone},${s.calculationMethodKey},'
      '${s.madhabKey},${s.highLatitudeRuleKey},'
      '${PrayerName.values.map((p) => s.adjustments[p] ?? 0).join("|")}';

  // ---- Pure computation (testable without any device dependency) ----

  /// Pure function: computes prayer times for the given civil date and
  /// parameters. Requires timezone data to be initialized (see bootstrap).
  static DailyPrayerTimes compute({
    required String dateKey,
    required double latitude,
    required double longitude,
    required String timezoneId,
    required String methodKey,
    required String madhabKey,
    required String highLatitudeRuleKey,
    required Map<PrayerName, int> adjustments,
  }) {
    final loc = _safeLocation(timezoneId);
    final civil = DateKey.parse(dateKey);
    final coords = adhan.Coordinates(latitude, longitude);
    final params = buildParameters(
      methodKey: methodKey,
      madhabKey: madhabKey,
      highLatitudeRuleKey: highLatitudeRuleKey,
      adjustments: adjustments,
    );

    adhan.PrayerTimes pt(DateTime d) => adhan.PrayerTimes(
          coordinates: coords,
          // Only year/month/day are used by the library.
          date: DateTime.utc(d.year, d.month, d.day),
          calculationParameters: params,
        );

    final times = pt(civil);
    final tomorrow = pt(civil.add(const Duration(days: 1)));

    tz.TZDateTime conv(DateTime utc) => tz.TZDateTime.from(utc, loc);

    final fajr = conv(times.fajr);
    final maghrib = conv(times.maghrib);
    final nextFajr = conv(tomorrow.fajr);
    // Last third of the night: from maghrib to next Fajr, final third.
    final nightSeconds = nextFajr.difference(maghrib).inSeconds;
    final lastThird =
        maghrib.add(Duration(seconds: (nightSeconds * 2 / 3).round()));

    return DailyPrayerTimes(
      dateKey: dateKey,
      fajr: fajr,
      sunrise: conv(times.sunrise),
      dhuhr: conv(times.dhuhr),
      asr: conv(times.asr),
      maghrib: maghrib,
      isha: conv(times.isha),
      nextFajr: nextFajr,
      lastThirdOfNight: lastThird,
    );
  }

  static tz.Location _safeLocation(String id) {
    try {
      return tz.getLocation(id);
    } catch (_) {
      return tz.getLocation('UTC');
    }
  }

  /// Builds adhan [CalculationParameters] from stored keys, applying the
  /// madhab, high-latitude rule, and manual per-prayer minute adjustments.
  static adhan.CalculationParameters buildParameters({
    required String methodKey,
    required String madhabKey,
    required String highLatitudeRuleKey,
    required Map<PrayerName, int> adjustments,
  }) {
    final params = _methodParams(methodKey);
    params.madhab =
        madhabKey == 'hanafi' ? adhan.Madhab.hanafi : adhan.Madhab.shafi;
    params.highLatitudeRule = _highLat(highLatitudeRuleKey);
    params.adjustments = {
      adhan.Prayer.fajr: adjustments[PrayerName.fajr] ?? 0,
      adhan.Prayer.dhuhr: adjustments[PrayerName.dhuhr] ?? 0,
      adhan.Prayer.asr: adjustments[PrayerName.asr] ?? 0,
      adhan.Prayer.maghrib: adjustments[PrayerName.maghrib] ?? 0,
      adhan.Prayer.isha: adjustments[PrayerName.isha] ?? 0,
      adhan.Prayer.sunrise: 0,
    };
    return params;
  }

  static adhan.HighLatitudeRule _highLat(String key) {
    switch (key) {
      case 'seventhOfTheNight':
        return adhan.HighLatitudeRule.seventhOfTheNight;
      case 'twilightAngle':
        return adhan.HighLatitudeRule.twilightAngle;
      default:
        return adhan.HighLatitudeRule.middleOfTheNight;
    }
  }

  static adhan.CalculationParameters _methodParams(String key) {
    switch (key) {
      case 'karachi':
        return adhan.CalculationMethodParameters.karachi();
      case 'muslimWorldLeague':
        return adhan.CalculationMethodParameters.muslimWorldLeague();
      case 'egyptian':
        return adhan.CalculationMethodParameters.egyptian();
      case 'ummAlQura':
        return adhan.CalculationMethodParameters.ummAlQura();
      case 'dubai':
        return adhan.CalculationMethodParameters.dubai();
      case 'qatar':
        return adhan.CalculationMethodParameters.qatar();
      case 'kuwait':
        return adhan.CalculationMethodParameters.kuwait();
      case 'northAmerica':
        return adhan.CalculationMethodParameters.northAmerica();
      case 'singapore':
        return adhan.CalculationMethodParameters.singapore();
      case 'turkiye':
        return adhan.CalculationMethodParameters.turkiye();
      case 'tehran':
        return adhan.CalculationMethodParameters.tehran();
      case 'gulfRegion':
        return adhan.CalculationMethodParameters.gulfRegion();
      case 'indonesian':
        return adhan.CalculationMethodParameters.indonesian();
      default:
        return adhan.CalculationMethodParameters.karachi();
    }
  }
}

/// User-selectable calculation methods, with the Karachi method (common in
/// Pakistan) surfaced first. Keys match adhan CalculationMethod names.
const List<({String key, String label})> kSupportedMethods = [
  (key: 'karachi', label: 'University of Islamic Sciences, Karachi'),
  (key: 'muslimWorldLeague', label: 'Muslim World League'),
  (key: 'egyptian', label: 'Egyptian General Authority of Survey'),
  (key: 'ummAlQura', label: 'Umm al-Qura (Makkah)'),
  (key: 'dubai', label: 'Dubai'),
  (key: 'qatar', label: 'Qatar'),
  (key: 'kuwait', label: 'Kuwait'),
  (key: 'gulfRegion', label: 'Gulf Region'),
  (key: 'northAmerica', label: 'North America (ISNA)'),
  (key: 'turkiye', label: 'Turkiye (Diyanet)'),
  (key: 'singapore', label: 'Singapore'),
  (key: 'indonesian', label: 'Indonesia (KEMENAG)'),
  (key: 'tehran', label: 'Tehran'),
];

const List<({String key, String label})> kHighLatitudeRules = [
  (key: 'middleOfTheNight', label: 'Middle of the night'),
  (key: 'seventhOfTheNight', label: 'One-seventh of the night'),
  (key: 'twilightAngle', label: 'Twilight angle'),
];

String methodLabel(String key) =>
    kSupportedMethods.firstWhere((m) => m.key == key,
        orElse: () => (key: key, label: key)).label;
