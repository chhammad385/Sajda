/// Tahajjud (night prayer) record for a single date. Absence of a record means
/// "unrecorded". Tahajjud is tracked separately and never folded into the five
/// obligatory prayers' completion percentage.
class TahajjudRecord {
  final String date; // YYYY-MM-DD (primary key)
  final bool completed;
  final int? minutes; // optional
  final String? note;
  final DateTime updatedAt;

  TahajjudRecord({
    required this.date,
    required this.completed,
    this.minutes,
    this.note,
    required this.updatedAt,
  });

  TahajjudRecord copyWith({
    bool? completed,
    int? minutes,
    bool clearMinutes = false,
    String? note,
    bool clearNote = false,
  }) {
    return TahajjudRecord(
      date: date,
      completed: completed ?? this.completed,
      minutes: clearMinutes ? null : (minutes ?? this.minutes),
      note: clearNote ? null : (note ?? this.note),
      updatedAt: DateTime.now(),
    );
  }

  Map<String, Object?> toMap() => {
        'date': date,
        'completed': completed ? 1 : 0,
        'minutes': minutes,
        'note': note,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory TahajjudRecord.fromMap(Map<String, Object?> m) => TahajjudRecord(
        date: m['date'] as String,
        completed: (m['completed'] as int? ?? 0) == 1,
        minutes: m['minutes'] as int?,
        note: m['note'] as String?,
        updatedAt:
            DateTime.fromMillisecondsSinceEpoch(m['updated_at'] as int? ?? 0),
      );
}
