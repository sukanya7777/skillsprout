import 'dart:async';
import 'voice_goal.dart';
import 'premium.dart';
import 'policies.dart';
import 'dart:convert';
import 'sign_in.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const green = Color(0xff124c39),
    ink = Color(0xff192f28),
    mango = Color(0xffffcc59),
    paper = Color(0xfffaf8ef),
    mint = Color(0xffdff2d9);

const channel = MethodChannel('sprout/voice');
const langs = {
  'en': 'English',
  'hi': 'हिन्दी',
  'te': 'తెలుగు',
  'ta': 'தமிழ்',
  'bn': 'বাংলা',
  'gu': 'ગુજરાતી',
  'kn': 'ಕನ್ನಡ',
  'ml': 'മലയാളം',
  'mr': 'मराठी',
  'pa': 'ਪੰਜਾਬੀ',
  'od': 'ଓଡ଼ିଆ',
  'as': 'অসমীয়া',
  'brx': 'Bodo',
  'doi': 'Dogri',
  'ks': 'Kashmiri',
  'kok': 'Konkani',
  'mai': 'Maithili',
  'mni': 'Manipuri',
  'ne': 'Nepali',
  'sa': 'Sanskrit',
  'sat': 'Santali',
  'sd': 'Sindhi',
  'ur': 'اردو',
};
bool get android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
Future<void> accountRequest(String path, Map<String, String> payload) async {
  final response = await http
      .post(
        Uri.parse('$endpoint/api/$path'),
        headers: authHeaders,
        body: jsonEncode(payload),
      )
      .timeout(const Duration(seconds: 20));
  if (response.statusCode != 200 ||
      jsonDecode(response.body)[path == 'report' ? 'received' : 'deleted'] !=
          true) {
    throw Exception();
  }
}

class ServiceFailure implements Exception {
  final int status;
  const ServiceFailure(this.status);
  String get message => switch (status) {
    401 => 'Session expired (401). Sign in again.',
    403 => 'Access denied (403). Check the app address.',
    429 => 'Service limit reached (429). Try later.',
    502 => 'Course processing failed (502). Try later.',
    504 => 'Server timed out (504). Try later.',
    _ => 'Course request failed ($status). Try later.',
  };
}

Future<dynamic> ask(String mode, String text, String lang) =>
    requestValue(mode, {'text': text, 'lang': lang});
Future<dynamic> requestValue(String mode, Map<String, dynamic> payload) async {
  final r = await http
      .post(
        Uri.parse('$endpoint/api/$mode'),
        headers: authHeaders,
        body: jsonEncode(payload),
      )
      .timeout(const Duration(seconds: 125));
  if (r.statusCode == 402) throw MonthlyLimit();
  if (r.statusCode == 422) throw const FormatException('Safety check');
  if (r.statusCode != 200) throw ServiceFailure(r.statusCode);
  return jsonDecode(utf8.decode(r.bodyBytes))['value'];
}

void main() => runApp(const Sprout());

class Sprout extends StatelessWidget {
  const Sprout({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'SkillSprout',
    theme: ThemeData(
      scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(
        seedColor: green,
        primary: green,
        surface: paper,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: paper,
        foregroundColor: green,
        scrolledUnderElevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    home: SignInGate(
      builder: (id, logout) =>
          Home(key: ValueKey(id), account: id, logout: logout),
    ),
  );
}

Widget title(String s, [double size = 26]) => Text(
  s,
  style: TextStyle(
    fontSize: size,
    fontWeight: FontWeight.w800,
    letterSpacing: -.6,
    height: 1.15,
    color: ink,
  ),
);
Widget label(String s) => Text(
  s,
  style: const TextStyle(
    color: green,
    fontSize: 12,
    letterSpacing: 1.35,
    fontWeight: FontWeight.w800,
  ),
);
Widget body(String s) =>
    Text(s, style: const TextStyle(fontSize: 16, height: 1.45, color: ink));
Widget gap([double s = 16]) => SizedBox(height: s);
Widget box(List<Widget> children, {Color color = Colors.white}) => Container(
  padding: const EdgeInsets.all(20),
  decoration: BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(24),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: children,
  ),
);
Widget page(List<Widget> children) => Align(
  alignment: Alignment.topCenter,
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 680),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 44),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  ),
);
void toast(BuildContext c, String s) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(s)));

class Course {
  final String name, source;
  final List original;
  final Map<String, dynamic> notes;
  final versions = <String, List>{};
  late String lang = source;
  List get rows => versions[lang] ?? original;
  Course(this.name, this.source, this.original, this.notes);
  factory Course.read(Map data) {
    final course = Course(
      data['name'],
      data['lang'],
      data['rows'],
      data['notes'],
    );
    course.versions.addAll(Map<String, List>.from(data['versions'] ?? {}));
    if (course.versions.containsKey(data['active'])) {
      course.lang = data['active'];
    }
    return course;
  }
  Map<String, dynamic> toJson() => {
    'name': name,
    'lang': source,
    'rows': original,
    'notes': notes,
    'versions': versions,
    'active': lang,
  };
}

const mayuraLanguages = [
  'en',
  'hi',
  'te',
  'ta',
  'bn',
  'gu',
  'kn',
  'ml',
  'mr',
  'pa',
  'od',
];

class Home extends StatefulWidget {
  const Home({super.key, required this.account, required this.logout});
  final String account;
  final VoidCallback logout;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  late SharedPreferences prefs;
  String scoped(String name) => 'skillsprout.${widget.account}.$name';
  late List rows;
  final notes = <String, dynamic>{};
  final courses = <Course>[];
  final goal = TextEditingController();
  int tab = 0, lang = 0;
  String? chosenLanguage;
  String level = 'Beginner';
  String get language =>
      chosenLanguage ??
      (RegExp(r'[ఀ-౿]').hasMatch(goal.text)
          ? 'te'
          : langs.keys.elementAt(lang));
  bool ready = false, busy = false;
  String tr(String s) => s.split('|')[lang];
  Course get starter => Course(
    tr('Hyderabad Tiffin Co.|हैदराबाद टिफ़िन|హైదరాబాద్ టిఫిన్'),
    langs.keys.elementAt(lang),
    rows
        .map(
          (r) => [
            for (final x in r)
              if (x is String && x.contains('|')) tr(x) else x,
          ],
        )
        .toList(),
    notes,
  );
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    rows = jsonDecode(await rootBundle.loadString('assets/tiffin.json'));
    prefs = await SharedPreferences.getInstance();
    lang = prefs.getInt(scoped('lang')) ?? 0;
    notes.addAll(jsonDecode(prefs.getString(scoped('plan')) ?? '{}'));
    for (final data in jsonDecode(prefs.getString(scoped('custom')) ?? '[]')) {
      courses.add(Course.read(data));
    }
    if (mounted) setState(() => ready = true);
  }

  Future<void> save() async {
    await prefs.setString(scoped('plan'), jsonEncode(notes));
    await prefs.setString(scoped('custom'), jsonEncode(courses));
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    goal.dispose();
    super.dispose();
  }

  Course? translating;
  bool transcribing = false;
  Future<void> speak() async {
    final audio = await showDialog<Uint8List>(
      context: context,
      builder: (_) => const VoiceGoal(),
    );
    if (audio == null || !mounted) return;
    setState(() => transcribing = true);
    try {
      final text = await requestValue('transcribe', {
        'audio': base64Encode(audio),
      });
      if (!mounted) return;
      if (text is! String || text.trim().isEmpty || text.length > 200) {
        throw Exception();
      }
      setState(() => goal.text = text);
      toast(context, 'Check the transcript before generating your course.');
    } catch (e) {
      if (mounted) {
        toast(
          context,
          e is MonthlyLimit
              ? 'Monthly voice limit reached. Type your goal instead.'
              : 'Could not transcribe. Try a shorter recording or type your goal.',
        );
      }
    } finally {
      if (mounted) setState(() => transcribing = false);
    }
  }

  Future<void> switchCourse(Course c, String target) async {
    if (translating != null || target == c.lang) return;
    setState(() => translating = c);
    try {
      if (target != c.source && !c.versions.containsKey(target)) {
        final result = await requestValue('translate', {
          'rows': c.original,
          'from': c.source,
          'to': target,
        });
        if (!mounted || !courses.contains(c)) return;
        if (result is! List || result.length != 7) throw Exception();
        for (int i = 0; i < 7; i++) {
          final row = result[i];
          if (row is! List || row.length != 9 || row[6] != c.original[i][6]) {
            throw Exception();
          }
          for (int j = 0; j < 9; j++) {
            if (j != 6 && (row[j] is! String || row[j].trim().isEmpty)) {
              throw Exception();
            }
          }
        }
        c.versions[target] = result;
      }
      c.lang = target;
      await save();
    } catch (e) {
      if (mounted) {
        toast(
          context,
          e is MonthlyLimit
              ? 'Monthly translation limit reached.'
              : 'Translation unavailable. Your original lessons are still here.',
        );
      }
    } finally {
      if (mounted) setState(() => translating = null);
    }
  }

  Future<void> create() async {
    if (goal.text.trim().isEmpty) {
      toast(context, 'Enter a topic to practise.');
      return;
    }
    setState(() => busy = true);
    try {
      final topic = goal.text.trim();
      final selected = language;
      final lessons = await ask(
        'course',
        'Level: $level. Goal: $topic',
        selected,
      );
      if (lessons is! List || lessons.length != 7) throw Exception();
      if (!mounted) return;
      courses.insert(0, Course(topic, selected, lessons, {}));
      await save();
      if (mounted) {
        setState(() {
          goal.clear();
          tab = 0;
        });
      }
    } catch (e) {
      if (mounted) {
        toast(
          context,
          e is MonthlyLimit
              ? 'Monthly limit reached. Check Premium or try next month.'
              : e is FormatException
              ? 'Choose a safe learning topic.'
              : e is ServiceFailure
              ? e.message
              : e is TimeoutException
              ? 'Course request timed out after 125 seconds.'
              : e is http.ClientException
              ? 'Could not reach the course service.'
              : 'Could not open or save this course.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> open(Course c, int i) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Lesson(course: c, index: i, save: save),
      ),
    );
    if (mounted) setState(() {});
  }

  Widget path(Course c) {
    final n = c.notes.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        box([
          Row(
            children: [
              Expanded(
                child: label(
                  c.notes == notes
                      ? tr(
                          'BUSINESS  /  HYDERABAD|व्यवसाय  /  हैदराबाद|వ్యాపారం  /  హైదరాబాద్',
                        )
                      : c.name == studio
                      ? 'PHOTOGRAPHY  /  JAIPUR'
                      : 'AI COURSE  /  ${langs[c.lang]}',
                ),
              ),
              const Icon(Icons.auto_awesome, color: green),
            ],
          ),
          gap(),
          Row(
            children: [
              Expanded(child: title(c.name, 29)),
              const SizedBox(width: 8),
              if (c.notes == notes) const Cart(),
            ],
          ),
          gap(),
          Text(
            '$n / 7  ${tr("lessons complete|पाठ पूरे|పాఠాలు పూర్తి")}',
            style: const TextStyle(fontWeight: FontWeight.bold, color: ink),
          ),
          gap(8),
          LinearProgressIndicator(
            value: n / 7,
            minHeight: 8,
            borderRadius: BorderRadius.circular(9),
            backgroundColor: Colors.white60,
          ),
          gap(),
          FilledButton.icon(
            onPressed: () => n == 7 ? setState(() => tab = 2) : open(c, n),
            icon: Icon(n == 7 ? Icons.park : Icons.play_arrow_rounded),
            label: Text(
              n == 7
                  ? tr('See project|प्रोजेक्ट देखें|ప్రాజెక్ట్ చూడండి')
                  : n == 0
                  ? tr('Start lesson 1|पहला पाठ शुरू करें|మొదటి పాఠం మొదలు')
                  : tr('Continue learning|आगे बढ़ें|కొనసాగించండి'),
            ),
          ),
          if (endpoint.isNotEmpty &&
              c.notes != notes &&
              mayuraLanguages.contains(c.source)) ...[
            if (translating == c) ...[
              gap(),
              const LinearProgressIndicator(),
              const Text('Translating seven lessons…'),
            ] else
              PopupMenuButton<String>(
                enabled: translating == null,
                tooltip: 'Translate course',
                onSelected: (target) => switchCourse(c, target),
                itemBuilder: (_) => [
                  const PopupMenuItem<String>(
                    enabled: false,
                    height: 64,
                    child: Text(
                      'Sarvam translates lessons only. Your notes stay in their original language.',
                    ),
                  ),
                  for (final code in mayuraLanguages)
                    if (code != c.lang &&
                        (c.source == 'en' || code == 'en' || code == c.source))
                      PopupMenuItem(
                        value: code,
                        child: Text(
                          '${langs[code]}${code == c.source
                              ? " (original)"
                              : c.versions.containsKey(code)
                              ? " (saved)"
                              : ""}',
                        ),
                      ),
                ],
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.translate, size: 20),
                      SizedBox(width: 8),
                      Text('Translate course'),
                    ],
                  ),
                ),
              ),
          ],
        ], color: c.notes == notes ? mango : const Color(0xffdcd1ff)),
        gap(22),
        title(tr('Your roadmap|आपकी राह|మీ పాఠాలు'), 21),
        gap(12),
        for (int i = 0; i < 7; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Material(
              color: i == n ? mint : Colors.white,
              borderRadius: BorderRadius.circular(18),
              child: ListTile(
                minVerticalPadding: 12,
                leading: CircleAvatar(
                  backgroundColor: i <= n ? green : paper,
                  foregroundColor: i <= n ? Colors.white : green,
                  child: i < n ? const Icon(Icons.check) : Text('${i + 1}'),
                ),
                title: Text(
                  c.rows[i][0],
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing: Icon(
                  i <= n ? Icons.chevron_right : Icons.lock_outline,
                  size: 20,
                ),
                onTap: i <= n ? () => open(c, i) : null,
              ),
            ),
          ),
        gap(),
      ],
    );
  }

  static const studio = 'Phone photography';
  Widget library() => page([
    title('Pick a project', 32),
    gap(),
    body(
      'Seven short challenges. One project you can keep. These courses work without a Sarvam connection.',
    ),
    gap(),
    box([
      label('PHOTOGRAPHY  /  JAIPUR'),
      gap(),
      title(studio, 25),
      gap(),
      body(
        'Turn a sunny window and a sheet of paper into a jewellery studio. Build a shot list for a local maker. • English',
      ),
      gap(),
      FilledButton(
        onPressed: busy
            ? null
            : () async {
                setState(() => busy = true);
                try {
                  if (!courses.any((c) => c.name == studio)) {
                    final data = jsonDecode(
                      await rootBundle.loadString('assets/studio.json'),
                    );
                    courses.insert(0, Course(studio, 'en', data, {}));
                    await save();
                  }
                  if (mounted) setState(() => tab = 0);
                } finally {
                  if (mounted) setState(() => busy = false);
                }
              },
        child: Text(
          courses.any((c) => c.name == studio) ? 'View course' : 'Add to Learn',
        ),
      ),
    ], color: mint),
    gap(),
    box([
      title(starter.name, 24),
      gap(),
      body(
        'Plan a lunch service for an office in Madhapur. • English, हिन्दी, తెలుగు',
      ),
      gap(),
      OutlinedButton(
        onPressed: () => open(starter, notes.length % 7),
        child: const Text('Open challenge'),
      ),
    ]),
  ]);
  Widget createPage() => page([
    title('What will you grow?', 32),
    gap(),
    body(
      'Pick a goal. Sarvam will turn it into seven small lessons with a project you build along the way.',
    ),
    gap(),
    TextField(
      controller: goal,
      onChanged: (_) => setState(() {}),
      enabled: !busy && !transcribing,
      maxLength: 200,
      maxLines: 3,
      decoration: const InputDecoration(
        hintText: 'I want to photograph my handmade jewellery with my phone…',
      ),
    ),
    if (kIsWeb || android)
      OutlinedButton.icon(
        onPressed: busy || transcribing ? null : speak,
        icon: const Icon(Icons.mic_none),
        label: Text(transcribing ? 'Transcribing…' : 'Speak your goal'),
      ),
    Wrap(
      spacing: 6,
      children: [
        for (final s in ['Make a kolam', 'Price a kurta', 'Pitch my startup'])
          ActionChip(
            label: Text(s),
            onPressed: busy || transcribing
                ? null
                : () => setState(() => goal.text = s),
          ),
      ],
    ),
    gap(),
    DropdownButtonFormField<String>(
      key: ValueKey('lesson-language-$language'),
      initialValue: language,
      decoration: const InputDecoration(labelText: 'Lesson language'),
      items: [
        for (final e in langs.entries)
          DropdownMenuItem(value: e.key, child: Text(e.value)),
      ],
      onChanged: busy || transcribing
          ? null
          : (v) => setState(() => chosenLanguage = v),
    ),
    gap(),
    DropdownButtonFormField<String>(
      initialValue: level,
      decoration: const InputDecoration(labelText: 'Experience'),
      items: [
        for (final s in ['Beginner', 'Intermediate', 'Advanced'])
          DropdownMenuItem(value: s, child: Text(s)),
      ],
      onChanged: busy ? null : (v) => level = v!,
    ),
    gap(),
    ...[
      body(
        'Your topic and level go to Sarvam. Leave out personal information. AI lessons can contain mistakes.',
      ),
      gap(),
      FilledButton(
        onPressed: busy || transcribing ? null : create,
        child: Text(
          busy
              ? 'Growing your course…'
              : 'Generate my course in ${langs[language]}',
        ),
      ),
      if (busy) const LinearProgressIndicator(),
    ],
  ]);
  Widget garden() => page([
    title('My skill garden', 32),
    gap(),
    body(
      'Every completed assignment grows your project. Your work stays on this device.',
    ),
    gap(),
    if (!busy)
      Policies(
        delete: () async {
          await clearAccount(
            prefs,
            widget.account,
            () => accountRequest('delete-account', {}),
          );
          if (!mounted) return;
          if (android) await channel.invokeMethod('stop').catchError((_) {});
          if (!mounted) return;
          toast(
            context,
            'SkillSprout account deleted on this device. Server reports removed.',
          );
          widget.logout();
        },
      )
    else
      const Text('Account actions will be available after course creation.'),
    TextButton.icon(
      icon: const Icon(Icons.privacy_tip_outlined),
      label: const Text('Privacy & local data'),
      onPressed: () async {
        final erase = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Privacy & local data'),
            content: SingleChildScrollView(
              child: Text(
                'SkillSprout saves courses, language and answers on this device. Copy project puts text on your clipboard. Google sign-in is required. Local progress is separate for each Google account. ${endpoint.isEmpty ? 'This edition has no connected AI service.' : 'AI requests send lesson text, goals, questions or drafts to our server and Sarvam. Avoid personal details.'} See the Privacy Policy for support. Erasing deletes all saved work here permanently.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Close'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Erase all progress'),
              ),
            ],
          ),
        );
        if (erase == true && mounted) {
          courses.clear();
          notes.clear();
          goal.clear();
          lang = 0;
          await prefs.remove(scoped('lang'));
          await save();
          if (mounted) setState(() => tab = 0);
        }
      },
    ),
    for (final c in [starter, ...courses]) ...[
      box([
        Row(
          children: [
            Icon(
              c.notes.length == 7 ? Icons.park : Icons.spa,
              size: 40,
              color: green,
            ),
            const SizedBox(width: 12),
            Expanded(child: title(c.name, 21)),
          ],
        ),
        gap(),
        label(
          '${c.notes.length} / 7   •   ${c.notes.isEmpty
              ? "SEED"
              : c.notes.length == 7
              ? "IN BLOOM"
              : "GROWING"}',
        ),
        gap(),
        if (c.notes.isEmpty)
          FilledButton(
            onPressed: () => open(c, 0),
            child: const Text('Plant your first seed'),
          ),
        for (int i = 0; i < c.notes.length; i++) ...[
          title(c.rows[i][0], 17),
          gap(4),
          body(c.notes['$i']),
          gap(),
        ],
        if (c.notes.isNotEmpty)
          OutlinedButton.icon(
            icon: const Icon(Icons.copy),
            label: const Text('Copy project'),
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(
                  text: [
                    c.name,
                    for (int i = 0; i < c.notes.length; i++)
                      '${c.rows[i][0]}\n${c.notes["$i"]}',
                  ].join('\n\n'),
                ),
              );
              if (mounted) toast(context, 'Project copied.');
            },
          ),
      ], color: mint),
      gap(),
    ],
  ]);
  @override
  Widget build(BuildContext context) {
    if (!ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 19,
                backgroundImage: AssetImage("assets/mithu.png"),
              ),
              SizedBox(width: 6),
              Text(
                'SkillSprout',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (android)
            IconButton(
              tooltip: 'Premium',
              icon: const Icon(Icons.workspace_premium_rounded),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PremiumPage()),
              ),
            ),
          if (tab == 2)
            TextButton(onPressed: widget.logout, child: const Text("Sign out")),
          if (tab == 0)
            DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: lang,
                items: [
                  for (int i = 0; i < 3; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text(langs.values.elementAt(i)),
                    ),
                ],
                onChanged: (v) {
                  setState(() => lang = v!);
                  prefs.setInt(scoped('lang'), lang);
                },
              ),
            ),
          const SizedBox(width: 14),
        ],
      ),
      body: SafeArea(
        child: tab == 1
            ? (endpoint.isEmpty ? library() : createPage())
            : tab == 2
            ? garden()
            : page([
                title(
                  tr('Namaste, learner!|नमस्ते, चलिए सीखें!|నమస్కారం!'),
                  30,
                ),
                gap(6),
                body(
                  tr(
                    'Build a skill, one small win at a time.|हर दिन थोड़ा सीखें, कुछ नया बनाएँ।|ఒక్కో అడుగుతో కొత్త నైపుణ్యం నేర్చుకోండి.',
                  ),
                ),
                gap(20),
                for (final c in courses) path(c),
                path(starter),
              ]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        indicatorColor: mint,
        backgroundColor: Colors.white,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.menu_book_rounded),
            label: tr('Learn|सीखें|నేర్చుకోండి'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.add_circle_outline),
            label: endpoint.isEmpty
                ? tr('Explore|खोजें|అన్వేషించండి')
                : tr('Create|बनाएँ|సృష్టించండి'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.yard_outlined),
            label: tr('Garden|बगीचा|తోట'),
          ),
        ],
      ),
    );
  }
}

class Cart extends StatelessWidget {
  const Cart({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 96,
    height: 94,
    child: Stack(
      alignment: Alignment.topCenter,
      children: [
        Positioned(
          top: 19,
          child: Container(
            width: 77,
            height: 57,
            decoration: BoxDecoration(
              color: paper,
              border: Border.all(color: ink, width: 3),
            ),
            child: const Icon(
              Icons.ramen_dining_rounded,
              color: green,
              size: 37,
            ),
          ),
        ),
        for (int i = 0; i < 2; i++)
          Positioned(
            top: 70,
            left: 14.0 + i * 48,
            child: const CircleAvatar(
              radius: 10,
              backgroundColor: ink,
              child: CircleAvatar(radius: 4, backgroundColor: paper),
            ),
          ),
        Row(
          children: [
            for (int i = 0; i < 6; i++)
              Container(
                width: 16,
                height: 26,
                decoration: BoxDecoration(
                  color: i.isEven ? const Color(0xffd54b26) : paper,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(9),
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

class Lesson extends StatefulWidget {
  final Course course;
  final int index;
  final Future<void> Function() save;
  const Lesson({
    super.key,
    required this.course,
    required this.index,
    required this.save,
  });
  @override
  State<Lesson> createState() => _LessonState();
}

class _LessonState extends State<Lesson> {
  late Course c = widget.course;
  late int i = widget.index;
  late List row = c.rows[i];
  late final note = TextEditingController(text: c.notes['$i'] ?? '');
  late int? choice = c.notes.containsKey('$i') ? row[6] : null;
  final question = TextEditingController();
  String result = '';
  bool busy = false;
  double qty = 20, price = 90;
  String local(String english, String telugu) =>
      c.lang == 'te' ? telugu : english;
  String t(String s) =>
      s.split('|')[c.lang == 'hi'
          ? 1
          : c.lang == 'te'
          ? 2
          : 0];
  @override
  void dispose() {
    question.dispose();
    note.dispose();
    if (android && endpoint.isNotEmpty) channel.invokeMethod('stop');
    super.dispose();
  }

  Future<void> model(String action, String input) async {
    if (input.trim().isEmpty) {
      toast(context, local('Write something first.', 'ముందుగా ఏదైనా రాయండి.'));
      return;
    }
    setState(() {
      busy = true;
      result = '';
    });
    try {
      final reply = await ask(action, input, c.lang);
      if (!mounted) return;
      if (action == 'listen') {
        await channel.invokeMethod('listen', base64Decode(reply));
      } else {
        result = reply;
      }
    } catch (e) {
      result = e is MonthlyLimit
          ? local(
              'Monthly limit reached. Check Premium or try next month.',
              'ఈ నెల పరిమితి పూర్తయింది. ప్రీమియం చూడండి లేదా వచ్చే నెలలో మళ్లీ ప్రయత్నించండి.',
            )
          : e is FormatException
          ? local(
              'Try a different, safe learning question.',
              'నేర్చుకోవడానికి అనువైన మరో ప్రశ్న అడగండి.',
            )
          : local(
              'Could not connect. Your work is still here.',
              'కనెక్షన్ కుదరలేదు. మీరు రాసింది ఇక్కడే ఉంది.',
            );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> report() async {
    final text = [result, ...row.whereType<String>()].join('\n');
    final excerpt = text.length > 2000 ? text.substring(0, 2000) : text;
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(
          local('Report AI content', 'ఏఐ కంటెంట్‌పై ఫిర్యాదు చేయండి'),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              local(
                'Select a reason to send this excerpt to SkillSprout for review. It may include personal details.\n\n$excerpt',
                'కింది భాగాన్ని సమీక్ష కోసం స్కిల్‌స్ప్రౌట్‌కు పంపడానికి కారణం ఎంచుకోండి. ఇందులో వ్యక్తిగత వివరాలు ఉండవచ్చు.\n\n$excerpt',
              ),
            ),
          ),
          for (final label in [
            'Unsafe or offensive',
            'Incorrect or misleading',
            'Privacy concern',
            'Other',
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, label),
              child: Text(
                c.lang == 'te'
                    ? const {
                        'Unsafe or offensive':
                            'హానికరమైన లేదా అభ్యంతరకరమైన విషయం',
                        'Incorrect or misleading':
                            'తప్పు లేదా తప్పుదారి పట్టించే సమాచారం',
                        'Privacy concern': 'గోప్యతకు సంబంధించిన సమస్య',
                        'Other': 'ఇతర కారణం',
                      }[label]!
                    : label,
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(local('Cancel', 'రద్దు చేయండి')),
          ),
        ],
      ),
    );
    if (reason == null || !mounted) return;
    setState(() => busy = true);
    try {
      await accountRequest('report', {'reason': reason, 'excerpt': excerpt});
      if (mounted) {
        toast(
          context,
          local(
            'Report sent to SkillSprout.',
            'మీ ఫిర్యాదు స్కిల్‌స్ప్రౌట్‌కు పంపాం.',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        toast(
          context,
          local(
            'Could not send your report. Please retry.',
            'ఫిర్యాదు పంపలేకపోయాం. మళ్లీ ప్రయత్నించండి.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> complete() async {
    if (note.text.trim().isEmpty) {
      toast(
        context,
        t('Write your answer first.|पहले जवाब लिखें।|ముందుగా మీ జవాబు రాయండి.'),
      );
      return;
    }
    setState(() => busy = true);
    c.notes['$i'] = note.text.trim();
    try {
      await widget.save();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        toast(
          context,
          local(
            'Could not save. Try again.',
            'సేవ్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి.',
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(c.name),
      actions: [
        if (endpoint.isNotEmpty)
          IconButton(
            tooltip: local(
              'Report AI content',
              'ఏఐ కంటెంట్‌పై ఫిర్యాదు చేయండి',
            ),
            onPressed: busy ? null : report,
            icon: const Icon(Icons.flag_outlined),
          ),
        Text('${i + 1} / 7    '),
      ],
    ),
    body: SafeArea(
      child: page([
        LinearProgressIndicator(
          value: (i + 1) / 7,
          color: green,
          backgroundColor: mint,
          minHeight: 6,
        ),
        gap(24),
        title(row[0], 31),
        gap(),
        body(row[1]),
        gap(),
        if (endpoint.isNotEmpty &&
            android &&
            langs.keys.take(11).contains(c.lang))
          TextButton.icon(
            icon: const Icon(Icons.volume_up),
            onPressed: busy
                ? null
                : () => model('listen', '${row[1]} ${row[2]}'),
            label: Text(t('Listen|सुनें|వినండి')),
          ),
        box([
          label(t('YOUR TURN|आपकी बारी|మీ వంతు')),
          gap(10),
          title(row[2], 20),
          gap(),
          for (int a = 0; a < 3; a++)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Material(
                color: choice != a
                    ? Colors.white
                    : choice == row[6]
                    ? mint
                    : const Color(0xffffd9c6),
                borderRadius: BorderRadius.circular(15),
                child: ListTile(
                  leading: Text(
                    String.fromCharCode(65 + a),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: green,
                    ),
                  ),
                  title: Text(row[3 + a]),
                  trailing: choice == a
                      ? Icon(a == row[6] ? Icons.check_circle : Icons.refresh)
                      : null,
                  onTap: choice == row[6]
                      ? null
                      : () => setState(() => choice = a),
                ),
              ),
            ),
          if (choice != null)
            body(
              choice == row[6]
                  ? row[7]
                  : t(
                      'Try another option.|फिर कोशिश करें।|మళ్ళీ ప్రయత్నించండి.',
                    ),
            ),
        ], color: const Color(0xffffe8ac)),
        gap(),
        if (i == 6 && c.rows[6][4] == '₹400') ...[
          box([
            title(t('Run the counter|अपनी दुकान चलाएँ|మీ దుకాణం నడపండి'), 21),
            gap(),
            body('${t("Boxes|डिब्बे|బాక్సులు")}: ${qty.round()}'),
            Slider(
              min: 1,
              max: 40,
              divisions: 39,
              value: qty,
              onChanged: (v) => setState(() => qty = v),
            ),
            body('${t("Price|कीमत|ధర")}: ₹${price.round()}'),
            Slider(
              min: 50,
              max: 150,
              divisions: 20,
              value: price,
              onChanged: (v) => setState(() => price = v),
            ),
            title(
              '${t("Result|नतीजा|ఫలితం")}: ₹${(qty * (price - 60) - 200).round()}',
              22,
            ),
            body('${qty.round()} × (₹${price.round()} − ₹60) − ₹200'),
          ], color: mint),
          gap(),
        ],
        if (choice == row[6]) ...[
          title(
            t(
              'Add to your project|प्रोजेक्ट में जोड़ें|మీ ప్రాజెక్ట్‌కు జోడించండి',
            ),
            22,
          ),
          gap(10),
          body(row[8]),
          gap(10),
          TextField(
            controller: note,
            maxLength: 600,
            minLines: 3,
            maxLines: 6,
            decoration: InputDecoration(
              hintText: t('Your idea…|आपका विचार…|మీ ఆలోచన…'),
            ),
          ),
          FilledButton(
            onPressed: busy ? null : complete,
            child: Text(t('Save & finish|सेव करें|సేవ్ చేయండి')),
          ),
          gap(),
        ],
        if (endpoint.isNotEmpty) ...[
          box([
            title(local('Ask Sprout', 'స్ప్రౌట్‌ని అడగండి'), 20),
            gap(),
            body(
              local(
                'Only what you submit for tutoring or feedback goes to Sarvam. Avoid personal details.',
                'సహాయం కోసం మీరు పంపే ప్రశ్న లేదా జవాబుతో పాటు సంబంధిత పాఠ్యాంశం మాత్రమే సర్వమ్‌కు వెళ్తుంది. వ్యక్తిగత వివరాలు రాయొద్దు.',
              ),
            ),
            gap(),
            TextField(
              controller: question,
              maxLength: 350,
              decoration: InputDecoration(
                hintText: local(
                  'Ask about this lesson',
                  'ఈ పాఠం గురించి మీ ప్రశ్న రాయండి',
                ),
              ),
            ),
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () => model(
                      'tutor',
                      '${row[0]}: ${row[1]}\n${question.text}',
                    ),
              child: Text(local('Ask tutor', 'గురువును అడగండి')),
            ),
            if (note.text.isNotEmpty || choice == row[6])
              TextButton(
                onPressed: busy
                    ? null
                    : () {
                        if (note.text.trim().isNotEmpty) {
                          model('feedback', '${row[8]}\n${note.text}');
                        } else {
                          toast(
                            context,
                            local(
                              'Add your answer first.',
                              'ముందుగా మీ జవాబు రాయండి.',
                            ),
                          );
                        }
                      },
                child: Text(
                  local('Review my draft', 'నా ముసాయిదాను సమీక్షించండి'),
                ),
              ),
            if (busy) const LinearProgressIndicator(),
            if (result.isNotEmpty) body(result),
            TextButton.icon(
              onPressed: busy ? null : report,
              icon: const Icon(Icons.flag_outlined),
              label: Text(
                local('Report AI content', 'ఏఐ కంటెంట్‌పై ఫిర్యాదు చేయండి'),
              ),
            ),
          ], color: mint),
        ],
      ]),
    ),
  );
}
