import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:record/record.dart';

class VoiceGoal extends StatefulWidget {
  final bool telugu;
  const VoiceGoal({super.key, this.telugu = false});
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

  String ui(String en, String te) => widget.telugu ? te : en;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      recording
          ? ui('Listening • $remaining s', 'వింటున్నాం • $remaining సె.')
          : ui('Speak your goal', 'మీ లక్ష్యాన్ని చెప్పండి'),
    ),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          ui(
            'Record up to 15 seconds. Transcribe sends the recording to SkillSprout and Sarvam for speech recognition. Leave out personal details. You can edit the text before creating a course.',
            '15 సెకన్ల వరకు రికార్డ్ చేయండి. వచనంగా మార్చడానికి రికార్డింగ్‌ను స్కిల్‌స్ప్రౌట్‌కు, సర్వమ్‌కు పంపుతాం. వ్యక్తిగత వివరాలు చెప్పొద్దు. కోర్సు రూపొందించే ముందు వచనాన్ని సవరించవచ్చు.',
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
                  ? ui('Stop recording', 'రికార్డింగ్ ఆపండి')
                  : bytes.isEmpty
                  ? ui('Start recording', 'రికార్డింగ్ ప్రారంభించండి')
                  : ui('Record again', 'మళ్లీ రికార్డ్ చేయండి'),
            ),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(ui('Cancel', 'రద్దు చేయండి')),
      ),
      if (!pending && !recording && bytes.isNotEmpty)
        FilledButton(
          onPressed: () => Navigator.pop(context, bytes.takeBytes()),
          child: Text(ui('Transcribe', 'వచనంగా మార్చండి')),
        ),
    ],
  );
}
