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
        if (l == 'hi' && endpoint.isNotEmpty) {
          expect(find.text('स्प्राउट से पूछें'), findsOneWidget);
          expect(find.text('शिक्षक से पूछें'), findsOneWidget);
          await tap('एआई सामग्री की रिपोर्ट करें');
          expect(find.text('गोपनीयता की चिंता'), findsOneWidget);
          await tap('रद्द करें');
        }
        if (l == 'te' && endpoint.isNotEmpty) {
          for (final label in [
            'స్ప్రౌట్‌ని అడగండి',
            'ఈ పాఠం గురించి మీ ప్రశ్న రాయండి',
            'గురువును అడగండి',
            'ఏఐ కంటెంట్‌పై ఫిర్యాదు చేయండి',
          ]) {
            expect(find.text(label), findsWidgets);
          }
          await tap('ఏఐ కంటెంట్‌పై ఫిర్యాదు చేయండి');
          expect(find.text('గోప్యతకు సంబంధించిన సమస్య'), findsOneWidget);
          await tap('రద్దు చేయండి');
        }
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
        if (l == 'hi') {
          await tap(endpoint.isEmpty ? 'खोजें' : 'बनाएँ');
          if (endpoint.isNotEmpty) {
            expect(find.text('आप क्या सीखना चाहते हैं?'), findsOneWidget);
            expect(find.text('मेरा कोर्स बनाएँ • हिन्दी'), findsOneWidget);
            await tap('अपना लक्ष्य बोलें');
            expect(find.text('रिकॉर्डिंग शुरू करें'), findsOneWidget);
            await tap('रद्द करें');
          } else {
            expect(find.text('प्रोजेक्ट चुनें'), findsOneWidget);
          }
          await tap('बगीचा');
          expect(find.text('मेरे हुनर का बगीचा'), findsOneWidget);
          expect(find.text('पहला बीज बोएँ'), findsOneWidget);
          expect(find.text('गोपनीयता नीति'), findsOneWidget);
          await tap('गोपनीयता और स्थानीय डेटा');
          expect(find.text('सारी प्रगति मिटाएँ'), findsOneWidget);
          await tap('बंद करें');
          await tap('सीखें');
        }
        if (l == 'te') {
          await tap(endpoint.isEmpty ? 'అన్వేషించండి' : 'సృష్టించండి');
          if (endpoint.isNotEmpty) {
            expect(
              find.text('మీరు ఏం నేర్చుకోవాలనుకుంటున్నారు?'),
              findsOneWidget,
            );
            expect(find.text('కోర్సు రూపొందించండి • తెలుగు'), findsOneWidget);
            await tap('మీ లక్ష్యాన్ని చెప్పండి');
            expect(find.text('రికార్డింగ్ ప్రారంభించండి'), findsOneWidget);
            await tap('రద్దు చేయండి');
          } else {
            expect(find.text('ప్రాజెక్టును ఎంచుకోండి'), findsOneWidget);
          }
          await tap('తోట');
          expect(find.text('నా నైపుణ్యాల తోట'), findsOneWidget);
          expect(find.text('మొదటి విత్తనం నాటండి'), findsOneWidget);
          await tap('గోప్యత, పరికరంలోని డేటా');
          expect(find.text('పురోగతి అంతా తొలగించండి'), findsOneWidget);
          await tap('మూసివేయండి');
          await tap('నేర్చుకోండి');
        }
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
            await tap('Speak your goal');
            expect(find.text('Start recording'), findsOneWidget);
            await tap('Cancel');
            await t.enterText(
              find.byType(TextField).first,
              'నాకు ఫోటోగ్రఫీ నేర్చుకోవాలని ఉంది',
            );
            await t.pumpAndSettle();
            expect(find.text('Generate my course in తెలుగు'), findsOneWidget);
            await t.enterText(
              find.byType(TextField).first,
              'Phone photography',
            );
            await t.pumpAndSettle();
            await tap('Generate my course in English');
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
          if (endpoint.isNotEmpty) {
            await tap('Translate course');
            await tap(langs['te']!);
            expect(find.text('తెలుగు Find the light'), findsOneWidget);
            await open();
            expect(find.text('తెలుగు Find the light'), findsOneWidget);
            await tap('Translate course');
            await tap('English (original)');
            expect(find.text('Find the light'), findsOneWidget);
            await tap('See project');
            for (final n in notes) {
              expect(find.text(n), findsWidgets);
            }
          }
        },
        () => MockClient((request) async {
          final payload = jsonDecode(request.body);
          if (request.url.path == '/api/translate') {
            expect(payload.keys, unorderedEquals(['rows', 'from', 'to']));
            expect(payload['to'], 'te');
            return http.Response.bytes(
              utf8.encode(
                jsonEncode({
                  'value': [
                    for (final row in rows)
                      ['తెలుగు ${row[0]}', ...row.skip(1)],
                  ],
                }),
              ),
              200,
            );
          }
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
