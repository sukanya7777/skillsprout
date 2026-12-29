import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillsprout/premium.dart';

void main() {
  test('Play packages match the correct period and exclude test products', () {
    expect(matchesPlan('skillsprout_premium:monthly', false), isTrue);
    expect(matchesPlan('skillsprout_premium:yearly', true), isTrue);
    expect(matchesPlan('skillsprout_premium:monthly', true), isFalse);
    expect(matchesPlan('yearly', true), isFalse);
  });
  testWidgets('no checkout when signed out or API unavailable', (t) async {
    await t.pumpWidget(const MaterialApp(home: PremiumPage()));
    await t.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expect(find.textContaining('Subscribe •'), findsNothing);
    expect(find.textContaining('Premium is unavailable'), findsOneWidget);
  });
}
