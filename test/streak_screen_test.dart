import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajda/analytics/streaks.dart';
import 'package:sajda/core/theme.dart';
import 'package:sajda/data/settings/app_settings.dart';
import 'package:sajda/features/streaks/streak_screen.dart';
import 'package:sajda/state/providers.dart';
import 'package:sajda/state/streaks.dart';

class _Settings extends SettingsController {
  @override
  AppSettings build() => AppSettings.defaults();
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('Streak screen fits a phone in ${brightness.name} mode', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 780);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final today = DateTime(2026, 12, 15);
      final items = calculateStreaks(
        [
          for (final prayer in ['fajr', 'dhuhr', 'asr', 'maghrib'])
            {'date': '2026-12-15', 'prayer': prayer, 'status': 'prayed'},
          for (final prayer in ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'])
            {'date': '2026-12-14', 'prayer': prayer, 'status': 'prayed'},
        ],
        [],
        '2026-12-15',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsProvider.overrideWith(_Settings.new),
            streakDateProvider.overrideWithValue(today),
            streaksProvider.overrideWith((_) async => items),
            tahajjudStreakProvider.overrideWith(
              (_) async =>
                  const WorshipStreak('tahajjud', 'Tahajjud', 0, 0, false),
            ),
          ],
          child: MaterialApp(
            theme: brightness == Brightness.dark
                ? AppTheme.dark()
                : AppTheme.light(),
            home: const StreakScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('4/5 Completed'), findsOneWidget);
      expect(find.text('Complete Isha to lock in today!'), findsOneWidget);
      final fajr = find.text('Fajr').last;
      await tester.ensureVisible(fajr);
      await tester.tap(fajr);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Go to reminder settings'));
      await tester.pumpAndSettle();
      expect(find.text('11:30 PM').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
