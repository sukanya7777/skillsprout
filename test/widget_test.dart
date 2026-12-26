import "package:flutter/services.dart";
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillsprout/main.dart';

void main() {
  testWidgets('unconfigured builds do not permit guest access', (t) async {
    await t.pumpWidget(const Sprout());
    expect(find.byType(Home), findsNothing);
    expect(
      find.text('Google sign-in is awaiting configuration.'),
      findsOneWidget,
    );
  });
  testWidgets('learn, retry, save a project and reload', (t) async {
    rootBundle.evict("assets/tiffin.json");
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        home: Home(account: 'test', logout: () {}),
      ),
    );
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
    await t.pumpWidget(
      MaterialApp(
        home: Home(account: 'test', logout: () {}),
      ),
    );
    await t.pumpAndSettle();
    await tap('Garden');
    expect(find.text('Madhapur office staff at noon'), findsOneWidget);
    await t.pumpWidget(
      MaterialApp(
        home: Home(
          key: const ValueKey('other'),
          account: 'other',
          logout: () {},
        ),
      ),
    );
    await t.pumpAndSettle();
    await tap('Garden');
    expect(find.text('Madhapur office staff at noon'), findsNothing);
  });

  testWidgets('explore, add, and erase a photography course', (t) async {
    rootBundle.evict("assets/tiffin.json");
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(
      MaterialApp(
        home: Home(account: 'test', logout: () {}),
      ),
    );
    await t.pumpAndSettle();
    for (final label in [
      'Explore',
      'Add to Learn',
      'Garden',
      'Privacy & local data',
      'Erase all progress',
    ]) {
      final target = find.text(label);
      await t.ensureVisible(target);
      await t.pumpAndSettle();
      await t.tap(target);
      await t.pumpAndSettle();
      if (label == 'Add to Learn') {
        expect(find.text('Phone photography'), findsOneWidget);
      }
    }
    expect(find.text('Phone photography'), findsNothing);
    expect(
      (await SharedPreferences.getInstance()).getString(
        'skillsprout.test.custom',
      ),
      '[]',
    );
  });
}
