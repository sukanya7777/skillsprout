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
  String ui(String en, String te, String hi) => lang == 1
      ? hi
      : lang == 2
      ? te
      : en;
  Future<void> speak() async {
    final audio = await showDialog<Uint8List>(
      context: context,
      builder: (_) => VoiceGoal(languageIndex: lang),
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
      toast(
        context,
        ui(
          'Check the transcript before generating your course.',
          'కోర్సు రూపొందించే ముందు మీ మాటలు సరిగ్గా రికార్డయ్యాయో చూడండి.',
          'कोर्स बनाने से पहले जाँच लें कि आपकी बात सही लिखी गई है।',
        ),
      );
    } catch (e) {
      if (mounted) {
        toast(
          context,
          e is MonthlyLimit
              ? ui(
                  'Monthly voice limit reached. Type your goal instead.',
                  'ఈ నెల వాయిస్ పరిమితి పూర్తయింది. మీ లక్ష్యాన్ని టైప్ చేయండి.',
                  'इस महीने की आवाज़ की सीमा पूरी हो गई है। अपना लक्ष्य टाइप करें।',
                )
              : ui(
                  'Could not transcribe. Try a shorter recording or type your goal.',
                  'మాటలను వచనంగా మార్చలేకపోయాం. తక్కువ సమయం మాట్లాడండి లేదా టైప్ చేయండి.',
                  'आवाज़ को टेक्स्ट में नहीं बदल सके। छोटी रिकॉर्डिंग करें या अपना लक्ष्य लिखें।',
                ),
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
      toast(
        context,
        ui(
          'Enter a topic to practise.',
          'మీరు నేర్చుకోవాలనుకున్న విషయం రాయండి.',
          'वह विषय लिखें जिसका आप अभ्यास करना चाहते हैं।',
        ),
      );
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
              ? ui(
                  'Monthly limit reached. Check Premium or try next month.',
                  'ఈ నెల పరిమితి పూర్తయింది. ప్రీమియం చూడండి లేదా వచ్చే నెలలో మళ్లీ ప్రయత్నించండి.',
                  'इस महीने की सीमा पूरी हो गई है। प्रीमियम देखें या अगले महीने फिर कोशिश करें।',
                )
              : e is FormatException
              ? ui(
                  'Choose a safe learning topic.',
                  'నేర్చుకోవడానికి అనువైన విషయం ఎంచుకోండి.',
                  'सीखने के लिए कोई सुरक्षित विषय चुनें।',
                )
              : e is ServiceFailure
              ? ui(
                  e.message,
                  "కోర్సు అభ్యర్థన విఫలమైంది (${e.status}).",
                  "कोर्स का अनुरोध विफल रहा (${e.status})।",
                )
              : e is TimeoutException
              ? ui(
                  'Course request timed out after 125 seconds.',
                  'కోర్సు కోసం 125 సెకన్లు వేచి చూశాం. మళ్లీ ప్రయత్నించండి.',
                  'कोर्स के लिए 125 सेकंड तक इंतज़ार किया। फिर कोशिश करें।',
                )
              : e is http.ClientException
              ? ui(
                  'Could not reach the course service.',
                  'కోర్సు సేవకు కనెక్ట్ కాలేకపోయాం.',
                  'कोर्स सेवा से संपर्क नहीं हो सका।',
                )
              : ui(
                  'Could not open or save this course.',
                  'ఈ కోర్సును తెరవడం లేదా సేవ్ చేయడం కుదరలేదు.',
                  'कोर्स खोल या सहेज नहीं सके।',
                ),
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
                      ? ui(
                          'PHOTOGRAPHY  /  JAIPUR',
                          'ఫొటోగ్రఫీ / జైపూర్',
                          'फ़ोटोग्राफ़ी / जयपुर',
                        )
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
    title(
      ui('Pick a project', 'ప్రాజెక్టును ఎంచుకోండి', 'प्रोजेक्ट चुनें'),
      32,
    ),
    gap(),
    body(
      ui(
        'Seven short challenges. One project you can keep. These courses work without a Sarvam connection.',
        'ఏడు చిన్న సవాళ్లతో ఒక ప్రాజెక్టు పూర్తి చేయండి. ఈ కోర్సులకు సర్వమ్ కనెక్షన్ అవసరం లేదు.',
        'सात छोटी चुनौतियाँ पूरी करके अपना प्रोजेक्ट बनाएँ। ये कोर्स सर्वम से जुड़े बिना भी चलते हैं।',
      ),
    ),
    gap(),
    box([
      label(
        ui(
          'PHOTOGRAPHY  /  JAIPUR',
          'ఫొటోగ్రఫీ / జైపూర్',
          'फ़ोटोग्राफ़ी / जयपुर',
        ),
      ),
      gap(),
      title(ui(studio, "ఫోన్‌తో ఫొటోగ్రఫీ", "फ़ोन से फ़ोटोग्राफ़ी"), 25),
      gap(),
      body(
        ui(
          'Turn a sunny window and a sheet of paper into a jewellery studio. Build a shot list for a local maker. • English',
          'కిటికీ వెలుతురు, కాగితం సహాయంతో నగల ఫొటోలు తీయండి. స్థానిక కళాకారుడి కోసం తీయాల్సిన ఫొటోల జాబితా తయారు చేయండి. • ఆంగ్లం',
          'खिड़की की रोशनी और कागज़ से गहनों की तस्वीरें लेने का स्टूडियो बनाएँ। स्थानीय कारीगर के लिए तस्वीरों की सूची तैयार करें। • अंग्रेज़ी',
        ),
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
          courses.any((c) => c.name == studio)
              ? ui('View course', 'కోర్సు చూడండి', 'कोर्स देखें')
              : ui(
                  'Add to Learn',
                  'నా పాఠాలకు జోడించండి',
                  'मेरे पाठों में जोड़ें',
                ),
        ),
      ),
    ], color: mint),
    gap(),
    box([
      title(starter.name, 24),
      gap(),
      body(
        ui(
          'Plan a lunch service for an office in Madhapur. • English, हिन्दी, తెలుగు',
          'మాదాపూర్‌లోని ఆఫీసుకు భోజన సేవను ప్లాన్ చేయండి. • ఆంగ్లం, హిందీ, తెలుగు',
          'माधापुर के एक दफ़्तर के लिए दोपहर के खाने की सेवा की योजना बनाएँ। • अंग्रेज़ी, हिन्दी, तेलुगु',
        ),
      ),
      gap(),
      OutlinedButton(
        onPressed: () => open(starter, notes.length % 7),
        child: Text(
          ui('Open challenge', 'సవాలు ప్రారంభించండి', 'चुनौती शुरू करें'),
        ),
      ),
    ]),
  ]);
  Widget createPage() => page([
    title(
      ui(
        'What will you grow?',
        'మీరు ఏం నేర్చుకోవాలనుకుంటున్నారు?',
        'आप क्या सीखना चाहते हैं?',
      ),
      32,
    ),
    gap(),
    body(
      ui(
        'Pick a goal. Sarvam will turn it into seven small lessons with a project you build along the way.',
        'మీ లక్ష్యాన్ని ఎంచుకోండి. సర్వమ్ దాన్ని ఏడు చిన్న పాఠాలుగా రూపొందిస్తుంది. ఒక్కో పాఠంతో మీ ప్రాజెక్టును పూర్తి చేయండి.',
        'अपना लक्ष्य चुनें। सर्वम इसे सात छोटे पाठों में बाँटेगा। हर पाठ के साथ आप अपना प्रोजेक्ट बनाते जाएँगे।',
      ),
    ),
    gap(),
    TextField(
      controller: goal,
      onChanged: (_) => setState(() {}),
      enabled: !busy && !transcribing,
      maxLength: 200,
      maxLines: 3,
      decoration: InputDecoration(
        hintText: ui(
          'I want to photograph my handmade jewellery with my phone…',
          'నేను తయారు చేసిన నగలను ఫోన్‌తో ఫొటో తీయడం నేర్చుకోవాలి…',
          'मुझे अपने बनाए गहनों की तस्वीरें फ़ोन से लेना सीखना है…',
        ),
      ),
    ),
    if (kIsWeb || android)
      OutlinedButton.icon(
        onPressed: busy || transcribing ? null : speak,
        icon: const Icon(Icons.mic_none),
        label: Text(
          transcribing
              ? ui(
                  'Transcribing…',
                  'మాటలను వచనంగా మారుస్తున్నాం…',
                  'आवाज़ को टेक्स्ट में बदल रहे हैं…',
                )
              : ui(
                  'Speak your goal',
                  'మీ లక్ష్యాన్ని చెప్పండి',
                  'अपना लक्ष्य बोलें',
                ),
        ),
      ),
    Wrap(
      spacing: 6,
      children: [
        for (final s in [
          ui('Make a kolam', 'ముగ్గు వేయడం', 'कोलम बनाना'),
          ui(
            'Price a kurta',
            'కుర్తాకు ధర నిర్ణయించడం',
            'कुर्ते की कीमत तय करना',
          ),
          ui(
            'Pitch my startup',
            'నా స్టార్టప్‌ను పరిచయం చేయడం',
            'अपना स्टार्टअप पेश करना',
          ),
        ])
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
      decoration: InputDecoration(
        labelText: ui('Lesson language', 'పాఠాల భాష', 'पाठों की भाषा'),
      ),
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
      decoration: InputDecoration(
        labelText: ui('Experience', 'అనుభవం', 'अनुभव'),
      ),
      items: [
        for (final s in ['Beginner', 'Intermediate', 'Advanced'])
          DropdownMenuItem(
            value: s,
            child: Text(
              ui(
                s,
                const {
                  'Beginner': 'ప్రారంభ స్థాయి',
                  'Intermediate': 'మధ్యస్థ స్థాయి',
                  'Advanced': 'ఉన్నత స్థాయి',
                }[s]!,
                const {
                  'Beginner': 'शुरुआती',
                  'Intermediate': 'मध्यम',
                  'Advanced': 'उन्नत',
                }[s]!,
              ),
            ),
          ),
      ],
      onChanged: busy ? null : (v) => level = v!,
    ),
    gap(),
    ...[
      body(
        ui(
          'Your topic and level go to Sarvam. Leave out personal information. AI lessons can contain mistakes.',
          'మీరు ఎంచుకున్న విషయం, అనుభవ స్థాయి సర్వమ్‌కు వెళ్తాయి. వ్యక్తిగత వివరాలు రాయొద్దు. ఏఐ పాఠాల్లో తప్పులు ఉండవచ్చు.',
          'आपका विषय और अनुभव का स्तर सर्वम को भेजा जाता है। निजी जानकारी न दें। एआई से बने पाठों में गलतियाँ हो सकती हैं।',
        ),
      ),
      gap(),
      FilledButton(
        onPressed: busy || transcribing ? null : create,
        child: Text(
          busy
              ? ui(
                  'Growing your course…',
                  'మీ కోర్సును రూపొందిస్తున్నాం…',
                  'आपका कोर्स बन रहा है…',
                )
              : ui(
                  'Generate my course in ${langs[language]}',
                  'కోర్సు రూపొందించండి • ${langs[language]}',
                  'मेरा कोर्स बनाएँ • ${langs[language]}',
                ),
        ),
      ),
      if (busy) const LinearProgressIndicator(),
    ],
  ]);
  Widget garden() => page([
    title(ui('My skill garden', 'నా నైపుణ్యాల తోట', 'मेरे हुनर का बगीचा'), 32),
    gap(),
    body(
      ui(
        'Every completed assignment grows your project. Your work stays on this device.',
        'మీరు పూర్తి చేసే ప్రతి పనితో మీ ప్రాజెక్టు ముందుకు సాగుతుంది. మీ పని ఈ పరికరంలోనే ఉంటుంది.',
        'हर पूरा किया हुआ काम आपके प्रोजेक्ट को आगे बढ़ाता है। आपका काम इसी डिवाइस पर रहता है।',
      ),
    ),
    gap(),
    if (!busy)
      Policies(
        languageIndex: lang,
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
            ui(
              'SkillSprout account deleted on this device. Server reports removed.',
              'ఈ పరికరంలో స్కిల్‌స్ప్రౌట్ ఖాతా తొలగించాం. సర్వర్‌లోని ఫిర్యాదులు తొలగించాం.',
              'इस डिवाइस से स्किलस्प्राउट खाता और सर्वर से रिपोर्ट हटा दी गई हैं।',
            ),
          );
          widget.logout();
        },
      )
    else
      Text(
        ui(
          'Account actions will be available after course creation.',
          'కోర్సు రూపొందించిన తర్వాత ఖాతా ఎంపికలు అందుబాటులో ఉంటాయి.',
          'कोर्स बनने के बाद खाते के विकल्प उपलब्ध होंगे।',
        ),
      ),
    TextButton.icon(
      icon: const Icon(Icons.privacy_tip_outlined),
      label: Text(
        ui(
          'Privacy & local data',
          'గోప్యత, పరికరంలోని డేటా',
          'गोपनीयता और स्थानीय डेटा',
        ),
      ),
      onPressed: () async {
        final erase = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              ui(
                'Privacy & local data',
                'గోప్యత, పరికరంలోని డేటా',
                'गोपनीयता और स्थानीय डेटा',
              ),
            ),
            content: SingleChildScrollView(
              child: Text(
                lang == 1
                    ? 'स्किलस्प्राउट आपके कोर्स, भाषा और जवाब इसी डिवाइस पर सहेजता है। प्रोजेक्ट कॉपी करने पर उसका टेक्स्ट क्लिपबोर्ड पर जाता है। गूगल से साइन इन करना ज़रूरी है। हर खाते की प्रगति अलग रहती है। ${endpoint.isEmpty ? "इस संस्करण में एआई सेवा नहीं है।" : "एआई के लिए पाठ, लक्ष्य, सवाल या मसौदे हमारे सर्वर और सर्वम को भेजे जाते हैं। निजी जानकारी न दें।"} सहायता के लिए गोपनीयता नीति देखें। मिटाने पर यहाँ सहेजा गया सारा काम हमेशा के लिए हट जाएगा।'
                    : lang == 2
                    ? 'మీ కోర్సులు, భాష, జవాబులు ఈ పరికరంలోనే ఉంటాయి. ప్రాజెక్టును కాపీ చేస్తే వచనం క్లిప్‌బోర్డ్‌లోకి వెళ్తుంది. గూగుల్‌తో సైన్ ఇన్ చేయాలి. ప్రతి ఖాతా పురోగతి వేరు. ${endpoint.isEmpty ? "ఈ వెర్షన్‌లో ఏఐ సేవ లేదు." : "ఏఐ సేవ కోసం పాఠాలు, లక్ష్యాలు, ప్రశ్నలు లేదా ముసాయిదాలు మా సర్వర్‌కు, సర్వమ్‌కు వెళ్తాయి. వ్యక్తిగత వివరాలు ఇవ్వొద్దు."} సహాయం కోసం గోప్యతా విధానం చూడండి. తొలగిస్తే ఇక్కడ సేవ్ చేసిన పని అంతా శాశ్వతంగా పోతుంది.'
                    : 'SkillSprout saves courses, language and answers on this device. Copy project puts text on your clipboard. Google sign-in is required. Local progress is separate for each Google account. ${endpoint.isEmpty ? 'This edition has no connected AI service.' : 'AI requests send lesson text, goals, questions or drafts to our server and Sarvam. Avoid personal details.'} See the Privacy Policy for support. Erasing deletes all saved work here permanently.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(ui('Close', 'మూసివేయండి', 'बंद करें')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  ui(
                    'Erase all progress',
                    'పురోగతి అంతా తొలగించండి',
                    'सारी प्रगति मिटाएँ',
                  ),
                ),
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
            Expanded(
              child: title(
                c.name == studio
                    ? ui(studio, "ఫోన్‌తో ఫొటోగ్రఫీ", "फ़ोन से फ़ोटोग्राफ़ी")
                    : c.name,
                21,
              ),
            ),
          ],
        ),
        gap(),
        label(
          '${c.notes.length} / 7   •   ${c.notes.isEmpty
              ? ui("SEED", "విత్తనం", 'बीज')
              : c.notes.length == 7
              ? ui("IN BLOOM", "వికసించింది", 'फूल खिल गए')
              : ui("GROWING", "పెరుగుతోంది", 'बढ़ रहा है')}',
        ),
        gap(),
        if (c.notes.isEmpty)
          FilledButton(
            onPressed: () => open(c, 0),
            child: Text(
              ui(
                'Plant your first seed',
                'మొదటి విత్తనం నాటండి',
                'पहला बीज बोएँ',
              ),
            ),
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
            label: Text(
              ui(
                'Copy project',
                'ప్రాజెక్టును కాపీ చేయండి',
                'प्रोजेक्ट कॉपी करें',
              ),
            ),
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
              if (mounted) {
                toast(
                  context,
                  ui(
                    'Project copied.',
                    'ప్రాజెక్టును కాపీ చేశాం.',
                    'प्रोजेक्ट कॉपी हो गया।',
                  ),
                );
              }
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
            TextButton(
              onPressed: widget.logout,
              child: Text(ui('Sign out', 'సైన్ అవుట్', 'साइन आउट करें')),
            ),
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
  String local(String english, String telugu, String hindi) => c.lang == "hi"
      ? hindi
      : c.lang == 'te'
      ? telugu
      : english;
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
      toast(
        context,
        local(
          'Write something first.',
          'ముందుగా ఏదైనా రాయండి.',
          'पहले कुछ लिखें।',
        ),
      );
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
              'इस महीने की सीमा पूरी हो गई है। प्रीमियम देखें या अगले महीने फिर कोशिश करें।',
            )
          : e is FormatException
          ? local(
              'Try a different, safe learning question.',
              'నేర్చుకోవడానికి అనువైన మరో ప్రశ్న అడగండి.',
              'सीखने से जुड़ा कोई दूसरा सुरक्षित सवाल पूछें।',
            )
          : local(
              'Could not connect. Your work is still here.',
              'కనెక్షన్ కుదరలేదు. మీరు రాసింది ఇక్కడే ఉంది.',
              'संपर्क नहीं हो सका। आपका काम यहीं है।',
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
          local(
            'Report AI content',
            'ఏఐ కంటెంట్‌పై ఫిర్యాదు చేయండి',
            'एआई सामग्री की रिपोर्ट करें',
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              local(
                'Select a reason to send this excerpt to SkillSprout for review. It may include personal details.\n\n$excerpt',
                'కింది భాగాన్ని సమీక్ష కోసం స్కిల్‌స్ప్రౌట్‌కు పంపడానికి కారణం ఎంచుకోండి. ఇందులో వ్యక్తిగత వివరాలు ఉండవచ్చు.\n\n$excerpt',
                'नीचे दिया गया अंश जाँच के लिए स्किलस्प्राउट को भेजने का कारण चुनें। इसमें निजी जानकारी हो सकती है।\n\n$excerpt',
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
                    : c.lang == 'hi'
                    ? const {
                        'Unsafe or offensive': 'असुरक्षित या आपत्तिजनक',
                        'Incorrect or misleading': 'गलत या भ्रामक',
                        'Privacy concern': 'गोपनीयता की चिंता',
                        'Other': 'अन्य',
                      }[label]!
                    : label,
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(local('Cancel', 'రద్దు చేయండి', 'रद्द करें')),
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
            'रिपोर्ट स्किलस्प्राउट को भेज दी गई है।',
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
            'रिपोर्ट नहीं भेज सके। फिर कोशिश करें।',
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
            'सहेज नहीं सके। फिर कोशिश करें।',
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
              'एआई सामग्री की रिपोर्ट करें',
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
            title(
              local('Ask Sprout', 'స్ప్రౌట్‌ని అడగండి', 'स्प्राउट से पूछें'),
              20,
            ),
            gap(),
            body(
              local(
                'Only what you submit for tutoring or feedback goes to Sarvam. Avoid personal details.',
                'సహాయం కోసం మీరు పంపే ప్రశ్న లేదా జవాబుతో పాటు సంబంధిత పాఠ్యాంశం మాత్రమే సర్వమ్‌కు వెళ్తుంది. వ్యక్తిగత వివరాలు రాయొద్దు.',
                'आपका सवाल या जवाब और उससे जुड़ा पाठ ही मदद या सुझाव के लिए सर्वम को भेजा जाता है। निजी जानकारी न दें।',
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
                  'इस पाठ के बारे में अपना सवाल लिखें',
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
              child: Text(
                local('Ask tutor', 'గురువును అడగండి', 'शिक्षक से पूछें'),
              ),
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
                              'पहले अपना जवाब लिखें।',
                            ),
                          );
                        }
                      },
                child: Text(
                  local(
                    'Review my draft',
                    'నా ముసాయిదాను సమీక్షించండి',
                    'मेरे मसौदे की समीक्षा करें',
                  ),
                ),
              ),
            if (busy) const LinearProgressIndicator(),
            if (result.isNotEmpty) body(result),
            TextButton.icon(
              onPressed: busy ? null : report,
              icon: const Icon(Icons.flag_outlined),
              label: Text(
                local(
                  'Report AI content',
                  'ఏఐ కంటెంట్‌పై ఫిర్యాదు చేయండి',
                  'एआई सामग्री की रिपोर्ट करें',
                ),
              ),
            ),
          ], color: mint),
        ],
      ]),
    ),
  );
}
