import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:skillsprout/sign_in.dart' show endpoint;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillsprout/main.dart';

void main() {
  testWidgets(
    'Change lesson languages, retry, save seven notes and export a persistent project',
    (t) async {
      t.view.physicalSize = const Size(430, 856);
      t.view.devicePixelRatio = 1;
      SharedPreferences.setMockInitialValues({});
      Future<void> open() async {
        await t.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: Home(account: 'preview', logout: () {}),
          ),
        );
        await t.pumpAndSettle();
      }

      await open();
      Future<void> tap(String label) async {
        final f = langs.values.contains(label)
            ? find.text(label).last
            : find.text(label).first;
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      for (final l in ['hi', 'te', 'en']) {
        await t.tap(find.byType(DropdownButton<int>));
        await t.pumpAndSettle();
        await tap(langs[l]!);

        await tap(
          {
            'hi': 'पहला पाठ शुरू करें',
            'te': 'మొదటి పాఠం మొదలు',
            'en': 'Start lesson 1',
          }[l]!,
        );
        expect(
          find.text(
            {
              'hi': 'पहला ग्राहक चुनें',
              'te': 'మొదటి కస్టమర్‌ని ఎంచుకోండి',
              'en': 'Pick your first customer',
            }[l]!,
          ),
          findsOneWidget,
        );
        await t.pageBack();
        await t.pumpAndSettle();
      }

      final rows = jsonDecode(
        await rootBundle.loadString('assets/studio.json'),
      );
      await http.runWithClient(
        () async {
          if (endpoint.isEmpty) {
            await tap('Explore');
            await tap('Add to Learn');
          } else {
            await tap('Create');
            await t.enterText(
              find.byType(TextField).first,
              'Phone photography',
            );
            await tap('Generate my course');
            expect(find.text('Find the light'), findsWidgets);
          }
          const notes = [
            'Window on the left. Diffuse the light with a sheer curtain.',
            'Curve ivory paper up the wall for a seamless backdrop.',
            'Turn the phone 30° to move its reflection off the gold.',
            'Rest phone on books. Tap the engraving. Use a timer.',
            'Place a ruler across the inner rim. Show centimetres.',
            'Cool the white balance until the gold matches daylight.',
            'Cover, engraving, size. Caption: Handcrafted Jaipur bangles in soft window light.',
          ];
          String copy = '';
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, (call) async {
                if (call.method == 'Clipboard.setData') {
                  copy = call.arguments['text'];
                }
                return null;
              });
          for (int i = 0; i < 7; i++) {
            await tap(i == 0 ? 'Start lesson 1' : 'Continue learning');
            final row = rows[i];
            if (i == 0) {
              await tap(row[3]);
              expect(find.text("Try another option."), findsOneWidget);
            }
            await tap(row[3 + (row[6] as int)]);

            await t.enterText(find.byType(TextField).first, notes[i]);
            if (endpoint.isNotEmpty && i == 0) {
              await t.enterText(find.byType(TextField).last, 'Why a curtain?');
              await tap('Ask tutor');
              expect(find.text('It diffuses light.'), findsOneWidget);
              await tap('Review my draft');
              expect(find.text('Good lighting choice.'), findsOneWidget);
            }
            await t.ensureVisible(find.text('Save & finish'));
            await tap('Save & finish');
          }

          await tap('See project');
          await t.ensureVisible(find.text('Copy project').first);
          await tap('Copy project');
          for (final n in notes) {
            expect(copy, contains(n));
          }
          await open();
          expect(find.text('See project'), findsWidgets);
        },
        () => MockClient((request) async {
          final payload = jsonDecode(request.body);
          expect(payload['lang'], 'en');
          final value = switch (request.url.path) {
            '/api/course' => rows,
            '/api/tutor' => 'It diffuses light.',
            '/api/feedback' => 'Good lighting choice.',
            _ => throw StateError('Unexpected request'),
          };
          return http.Response.bytes(
            utf8.encode(jsonEncode({'value': value})),
            200,
          );
        }),
      );
    },
  );
}
