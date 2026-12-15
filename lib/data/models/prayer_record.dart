import '../../core/constants.dart';

/// A single recorded obligatory prayer for a given date.
///
/// The existence of this object means the user explicitly recorded a status.
/// A prayer with no [PrayerRecord] for a date is "unrecorded" and must never be
/// treated as an explicitly missed prayer.
class PrayerRecord {
  final int? id;
  final String date; // YYYY-MM-DD
  final PrayerName prayer;
  final PrayerStatus status;
  final PrayerMethod? method; // only meaningful when status == prayed
  final Timeliness? timeliness; // optional, user-chosen only
  final String? note;
  final DateTime updatedAt;

  PrayerRecord({
    this.id,
    required this.date,
    required this.prayer,
    required this.status,
    this.method,
    this.timeliness,
    this.note,
    required this.updatedAt,
  });

  bool get isPrayed => status == PrayerStatus.prayed;
  bool get isJamaat => method == PrayerMethod.jamaat;
  bool get isIndividual => method == PrayerMethod.individual;

  PrayerRecord copyWith({
    PrayerStatus? status,
    PrayerMethod? method,
    bool clearMethod = false,
    Timeliness? timeliness,
    bool clearTimeliness = false,
    String? note,
    bool clearNote = false,
    DateTime? updatedAt,
  }) {
    return PrayerRecord(
      id: id,
      date: date,
      prayer: prayer,
      status: status ?? this.status,
      method: clearMethod ? null : (method ?? this.method),
      timeliness: clearTimeliness ? null : (timeliness ?? this.timeliness),
      note: clearNote ? null : (note ?? this.note),
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'date': date,
        'prayer': prayer.key,
        'status': status.key,
        'method': method?.key,
        'timeliness': timeliness?.key,
        'note': note,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory PrayerRecord.fromMap(Map<String, Object?> m) => PrayerRecord(
        id: m['id'] as int?,
        date: m['date'] as String,
        prayer: PrayerNameX.fromKey(m['prayer'] as String),
        status: PrayerStatusX.fromKey(m['status'] as String),
        method: PrayerMethodX.fromKey(m['method'] as String?),
        timeliness: TimelinessX.fromKey(m['timeliness'] as String?),
        note: m['note'] as String?,
        updatedAt:
            DateTime.fromMillisecondsSinceEpoch(m['updated_at'] as int? ?? 0),
      );
}
