import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:record/record.dart';

class VoiceGoal extends StatefulWidget {
  final int languageIndex;
  const VoiceGoal({super.key, this.languageIndex = 0});
  @override
  State<VoiceGoal> createState() => _VoiceGoalState();
}

class _VoiceGoalState extends State<VoiceGoal> with WidgetsBindingObserver {
  AudioRecorder? mic;
  StreamSubscription<Uint8List>? subscription;
  Timer? timer;
  final bytes = BytesBuilder();
  bool recording = false, pending = false, failed = false;
  int remaining = 15;
  String? message;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && recording) stop();
  }

  Future<void> start() async {
    setState(() {
      pending = true;
      message = null;
    });
    try {
      final recorder = mic ??= AudioRecorder();
      if (!await recorder.hasPermission()) throw StateError('Permission');
      if (!mounted) return;
      bytes.clear();
      failed = false;
      final stream = await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
      if (!mounted) return;
      setState(() {
        recording = true;
        pending = false;
        remaining = 15;
      });
      subscription = stream.listen(
        (chunk) {
          if (!recording) return;
          final available = 480000 - bytes.length;
          bytes.add(
            chunk.length <= available ? chunk : chunk.sublist(0, available),
          );
          if (bytes.length >= 480000) stop();
        },
        onError: (Object e) {
          failed = true;
          stop();
        },
        onDone: () {
          if (recording) stop();
        },
      );
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => remaining--);
        if (remaining <= 0) stop();
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          pending = false;
          message = ui(
            'Check microphone access or type your goal instead.',
            'మైక్ అనుమతి చూడండి లేదా మీ లక్ష్యాన్ని టైప్ చేయండి.',
            'माइक्रोफ़ोन की अनुमति जाँचें या अपना लक्ष्य टाइप करें।',
          );
        });
      }
    }
  }

  Future<void> stop() async {
    if (!recording || !mounted) return;
    timer?.cancel();
    setState(() {
      recording = false;
      pending = true;
    });
    try {
      await mic?.stop();
    } catch (_) {
      failed = true;
    }
    await subscription?.cancel();
    if (!mounted) return;
    setState(() {
      pending = false;
      if (failed || bytes.length < 8000) {
        bytes.clear();
        message = ui(
          'Recording too short or interrupted. Try again.',
          'రికార్డింగ్ చాలా చిన్నది లేదా మధ్యలో ఆగిపోయింది. మళ్లీ ప్రయత్నించండి.',
          'रिकॉर्डिंग बहुत छोटी थी या बीच में रुक गई। फिर कोशिश करें।',
        );
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    recording = false;
    timer?.cancel();
    subscription?.cancel();
    mic?.dispose();
    bytes.clear();
    super.dispose();
  }

  String ui(String en, String te, String hi) => widget.languageIndex == 1
      ? hi
      : widget.languageIndex == 2
      ? te
      : en;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      recording
          ? ui(
              'Listening • $remaining s',
              'వింటున్నాం • $remaining సె.',
              'सुन रहे हैं • $remaining सेकंड',
            )
          : ui(
              'Speak your goal',
              'మీ లక్ష్యాన్ని చెప్పండి',
              'अपना लक्ष्य बोलें',
            ),
    ),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          ui(
            'Record up to 15 seconds. Transcribe sends the recording to SkillSprout and Sarvam for speech recognition. Leave out personal details. You can edit the text before creating a course.',
            '15 సెకన్ల వరకు రికార్డ్ చేయండి. వచనంగా మార్చడానికి రికార్డింగ్‌ను స్కిల్‌స్ప్రౌట్‌కు, సర్వమ్‌కు పంపుతాం. వ్యక్తిగత వివరాలు చెప్పొద్దు. కోర్సు రూపొందించే ముందు వచనాన్ని సవరించవచ్చు.',
            '15 सेकंड तक रिकॉर्ड करें। आवाज़ को टेक्स्ट में बदलने के लिए रिकॉर्डिंग स्किलस्प्राउट और सर्वम को भेजी जाएगी। निजी जानकारी न दें। कोर्स बनाने से पहले आप टेक्स्ट बदल सकते हैं।',
          ),
        ),
        if (message != null) Text(message!),
        const SizedBox(height: 16),
        if (pending)
          const LinearProgressIndicator()
        else
          FilledButton.icon(
            onPressed: recording ? stop : start,
            icon: Icon(recording ? Icons.stop : Icons.mic),
            label: Text(
              recording
                  ? ui(
                      'Stop recording',
                      'రికార్డింగ్ ఆపండి',
                      'रिकॉर्डिंग रोकें',
                    )
                  : bytes.isEmpty
                  ? ui(
                      'Start recording',
                      'రికార్డింగ్ ప్రారంభించండి',
                      'रिकॉर्डिंग शुरू करें',
                    )
                  : ui(
                      'Record again',
                      'మళ్లీ రికార్డ్ చేయండి',
                      'फिर रिकॉर्ड करें',
                    ),
            ),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(ui('Cancel', 'రద్దు చేయండి', 'रद्द करें')),
      ),
      if (!pending && !recording && bytes.isNotEmpty)
        FilledButton(
          onPressed: () => Navigator.pop(context, bytes.takeBytes()),
          child: Text(ui('Transcribe', 'వచనంగా మార్చండి', 'टेक्स्ट में बदलें')),
        ),
    ],
  );
}
