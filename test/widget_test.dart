import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillsprout/main.dart';

void main() {
  testWidgets('learn, retry, save a project and reload', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(const Sprout());
    await t.pumpAndSettle();
    Future<void> tap(String s) async {
      final f = find.text(s);
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap('Start lesson 1');
    await tap('Tourists across Hyderabad');
    expect(find.text('Try another option.'), findsOneWidget);
    await tap('Staff at the office next door');
    await t.enterText(
      find.byType(TextField).first,
      'Madhapur office staff at noon',
    );
    await tap('Save & finish');
    expect(find.text('Continue learning'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpWidget(const Sprout());
    await t.pumpAndSettle();
    await tap('Garden');
    expect(find.text('Madhapur office staff at noon'), findsOneWidget);
  });
}
