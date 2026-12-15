import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajda/core/theme.dart';
import 'package:sajda/features/auth/auth_screen.dart';

void main() {
  testWidgets('Render login and signup with launcher artwork', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    final font = FontLoader('Roboto')..addFont(Future.value(ByteData.sublistView(File('C:/Windows/Fonts/arial.ttf').readAsBytesSync())));
    await font.load();
    final fallback = FontLoader('Ahem')..addFont(Future.value(ByteData.sublistView(File('C:/Windows/Fonts/arial.ttf').readAsBytesSync())));
    await fallback.load();
    final defaultFont = FontLoader('Roboto')..addFont(Future.value(ByteData.sublistView(File('C:/Windows/Fonts/arialbd.ttf').readAsBytesSync())));
    await defaultFont.load();
    final icons = FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final base = AppTheme.light();
    final theme = base.copyWith(
      filledButtonTheme: FilledButtonThemeData(style: base.filledButtonTheme.style?.copyWith(textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: 'Roboto', fontSize: 15, fontWeight: FontWeight.w600)))),
      textButtonTheme: TextButtonThemeData(style: base.textButtonTheme.style?.copyWith(textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: 'Roboto', fontSize: 13, fontWeight: FontWeight.w600)))),
    );
    await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: theme.copyWith(textTheme: theme.textTheme.apply(fontFamily: 'Roboto'), primaryTextTheme: theme.primaryTextTheme.apply(fontFamily: 'Roboto')), home: const AuthScreen()));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screenshots/login.png'));
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Full name'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screenshots/signup.png'));
  });
}
