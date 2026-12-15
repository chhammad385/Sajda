/// The kind of habit a goal targets.
enum GoalType { quranDays, tahajjudDays, jamaatPrayers, recordedDays }

extension GoalTypeX on GoalType {
  String get key => name;
  String get label {
    switch (this) {
      case GoalType.quranDays:
        return 'Quran recitation days';
      case GoalType.tahajjudDays:
        return 'Tahajjud nights';
      case GoalType.jamaatPrayers:
        return 'Congregation prayers';
      case GoalType.recordedDays:
        return 'Days with records';
    }
  }

  static GoalType fromKey(String key) =>
      GoalType.values.firstWhere((g) => g.name == key);
}

enum GoalPeriod { week, month }

extension GoalPeriodX on GoalPeriod {
  String get key => name;
  String get label => this == GoalPeriod.week ? 'This week' : 'This month';
  static GoalPeriod fromKey(String key) =>
      GoalPeriod.values.firstWhere((g) => g.name == key);
}

/// A personal, self-set goal. Goals are gentle targets, never enforced and
/// never used for guilt-based messaging.
class Goal {
  final int? id;
  final GoalType type;
  final int target;
  final GoalPeriod period;
  final bool active;
  final DateTime createdAt;

  Goal({
    this.id,
    required this.type,
    required this.target,
    required this.period,
    this.active = true,
    required this.createdAt,
  });

  Goal copyWith({int? target, GoalPeriod? period, bool? active}) => Goal(
        id: id,
        type: type,
        target: target ?? this.target,
        period: period ?? this.period,
        active: active ?? this.active,
        createdAt: createdAt,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'type': type.key,
        'target': target,
        'period': period.key,
        'active': active ? 1 : 0,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory Goal.fromMap(Map<String, Object?> m) => Goal(
        id: m['id'] as int?,
        type: GoalTypeX.fromKey(m['type'] as String),
        target: m['target'] as int,
        period: GoalPeriodX.fromKey(m['period'] as String),
        active: (m['active'] as int? ?? 1) == 1,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int? ?? 0),
      );
}
