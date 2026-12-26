import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillsprout/policies.dart';

void main() {
  test(
    'deletion isolates accounts and keeps local data on service failure',
    () async {
      SharedPreferences.setMockInitialValues({
        'skillsprout.a.plan': 'one',
        'skillsprout.a.lang': 2,
        'skillsprout.a.custom': '[]',
        'skillsprout.ab.plan': 'other',
      });
      final prefs = await SharedPreferences.getInstance();
      await expectLater(
        clearAccount(prefs, 'a', () async => throw Exception()),
        throwsException,
      );
      expect(prefs.getString('skillsprout.a.plan'), 'one');
      await clearAccount(prefs, 'a', () async {});
      expect(prefs.getKeys(), {'skillsprout.ab.plan'});
    },
  );
  testWidgets('deletion requires explicit confirmation', (t) async {
    int calls = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Policies(
            delete: () async {
              calls++;
            },
          ),
        ),
      ),
    );
    Future<void> tap(String label) async {
      final button = find.text(label);
      await t.ensureVisible(button);
      await t.pumpAndSettle();
      await t.tap(button);
      await t.pumpAndSettle();
    }

    await tap('Delete account');
    expect(
      find.text('Operated by Cherugondi Technologies Private Limited'),
      findsOneWidget,
    );
    expect(find.text('teamintuition77@gmail.com'), findsOneWidget);
    await tap('Delete my SkillSprout account');
    await tap('Cancel');
    expect(calls, 0);
    await tap('Delete my SkillSprout account');
    await tap('Delete permanently');
    expect(calls, 1);
  });
}
