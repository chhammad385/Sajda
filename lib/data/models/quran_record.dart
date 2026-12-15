/// Quran recitation record for a single date. Absence of a record means
/// "unrecorded" for that day.
class QuranRecord {
  final String date; // YYYY-MM-DD (primary key)
  final bool completed;
  final int? pages; // optional
  final int? minutes; // optional
  final String? note;
  final DateTime updatedAt;

  QuranRecord({
    required this.date,
    required this.completed,
    this.pages,
    this.minutes,
    this.note,
    required this.updatedAt,
  });

  QuranRecord copyWith({
    bool? completed,
    int? pages,
    bool clearPages = false,
    int? minutes,
    bool clearMinutes = false,
    String? note,
    bool clearNote = false,
  }) {
    return QuranRecord(
      date: date,
      completed: completed ?? this.completed,
      pages: clearPages ? null : (pages ?? this.pages),
      minutes: clearMinutes ? null : (minutes ?? this.minutes),
      note: clearNote ? null : (note ?? this.note),
      updatedAt: DateTime.now(),
    );
  }

  Map<String, Object?> toMap() => {
        'date': date,
        'completed': completed ? 1 : 0,
        'pages': pages,
        'minutes': minutes,
        'note': note,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory QuranRecord.fromMap(Map<String, Object?> m) => QuranRecord(
        date: m['date'] as String,
        completed: (m['completed'] as int? ?? 0) == 1,
        pages: m['pages'] as int?,
        minutes: m['minutes'] as int?,
        note: m['note'] as String?,
        updatedAt:
            DateTime.fromMillisecondsSinceEpoch(m['updated_at'] as int? ?? 0),
      );
}
