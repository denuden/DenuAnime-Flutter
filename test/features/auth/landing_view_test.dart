import 'package:denuanime/features/auth/presentation/views/landing_view.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('PLAY-7 the start page recommends an age and fits small phones', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 569);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(theme: darkMode, home: const LandingView()),
    );

    final notice = find.textContaining('Recommended for ages 18 and over');
    await tester.ensureVisible(notice);
    await tester.pumpAndSettle();
    expect(notice, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
