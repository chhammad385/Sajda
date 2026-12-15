/// App-wide constants and string identifiers.
class AppInfo {
  static const String appName = 'Sajda';
  static const String appTagline = 'My Daily Worship Tracker';
  static const int dbVersion = 1;
  static const String dbFileName = 'sajda.db';
}

/// The five obligatory (fard) prayers, in daily order.
enum PrayerName { fajr, dhuhr, asr, maghrib, isha }

extension PrayerNameX on PrayerName {
  String get key => name;

  String get label {
    switch (this) {
      case PrayerName.fajr:
        return 'Fajr';
      case PrayerName.dhuhr:
        return 'Dhuhr';
      case PrayerName.asr:
        return 'Asr';
      case PrayerName.maghrib:
        return 'Maghrib';
      case PrayerName.isha:
        return 'Isha';
    }
  }

  static PrayerName fromKey(String key) =>
      PrayerName.values.firstWhere((p) => p.name == key);
}

/// A prayer the user has explicitly recorded is either prayed or not prayed.
/// The absence of a record means "unrecorded" — this enum never stores that
/// state, because unrecorded is represented by the lack of a database row.
enum PrayerStatus { prayed, notPrayed }

extension PrayerStatusX on PrayerStatus {
  String get key => this == PrayerStatus.prayed ? 'prayed' : 'not_prayed';
  String get label => this == PrayerStatus.prayed ? 'Prayed' : 'Not prayed';
  static PrayerStatus fromKey(String key) =>
      key == 'prayed' ? PrayerStatus.prayed : PrayerStatus.notPrayed;
}

/// How an obligatory prayer was performed. Optional — only meaningful when the
/// prayer was marked as prayed.
enum PrayerMethod { jamaat, individual }

extension PrayerMethodX on PrayerMethod {
  String get key => this == PrayerMethod.jamaat ? 'jamaat' : 'individual';
  String get label =>
      this == PrayerMethod.jamaat ? 'With congregation' : 'Individually';
  String get shortLabel =>
      this == PrayerMethod.jamaat ? 'Jamaat' : 'Individual';
  static PrayerMethod? fromKey(String? key) {
    if (key == 'jamaat') return PrayerMethod.jamaat;
    if (key == 'individual') return PrayerMethod.individual;
    return null;
  }
}

/// Optional extra detail: whether a prayer was offered on time or late.
/// This is NEVER inferred from when the record was entered into the app — the
/// user must explicitly choose it.
enum Timeliness { onTime, late }

extension TimelinessX on Timeliness {
  String get key => this == Timeliness.onTime ? 'on_time' : 'late';
  String get label => this == Timeliness.onTime ? 'On time' : 'Late';
  static Timeliness? fromKey(String? key) {
    if (key == 'on_time') return Timeliness.onTime;
    if (key == 'late') return Timeliness.late;
    return null;
  }
}
