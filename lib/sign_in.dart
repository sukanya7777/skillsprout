import 'policies.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'google_button.dart'
    if (dart.library.js_interop) 'package:google_sign_in_web/web_only.dart'
    as web;

const clientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
const endpoint = String.fromEnvironment('API');
String? _token;
Map<String, String> get authHeaders => {
  'Content-Type': 'application/json',
  if (_token != null) 'Authorization': 'Bearer $_token',
};

class SignInGate extends StatefulWidget {
  const SignInGate({super.key, required this.builder});
  final Widget Function(String, VoidCallback) builder;
  @override
  State<SignInGate> createState() => _GateState();
}

class _GateState extends State<SignInGate> {
  final google = GoogleSignIn.instance;
  StreamSubscription<GoogleSignInAuthenticationEvent>? events;
  Timer? expiry;
  String? user, error;
  bool ready = false, busy = false, accepted = false;
  @override
  void initState() {
    super.initState();
    init();
  }

  Future<void> init() async {
    if (clientId.isEmpty || endpoint.isEmpty) {
      error = 'Google sign-in is awaiting configuration.';
      return;
    }
    try {
      await google.initialize(
        clientId: kIsWeb ? clientId : null,
        serverClientId: kIsWeb ? null : clientId,
      );
      if (!mounted) return;
      events = google.authenticationEvents.listen((event) {
        if (event is GoogleSignInAuthenticationEventSignIn &&
            !busy &&
            user == null) {
          verify(event.user.authentication.idToken);
        }
      }, onError: (_) => fail());
      setState(() => ready = true);
    } catch (_) {
      fail();
    }
  }

  void fail() {
    if (mounted) {
      setState(() {
        busy = false;
        error = 'Could not sign in. Please try again.';
      });
    }
  }

  Future<void> verify(String? token) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (!accepted || token == null) throw Exception();
      final response = await http
          .post(
            Uri.parse('$endpoint/api/session'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: '{}',
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw Exception();
      final data = jsonDecode(response.body);
      final id = data['sub'] as String;
      final duration = DateTime.fromMillisecondsSinceEpoch(
        data['exp'] * 1000,
      ).difference(DateTime.now());
      if (id.isEmpty || duration.isNegative) throw Exception();
      if (!mounted) return;
      expiry = Timer(duration, logout);
      setState(() {
        user = id;
        _token = token;
        busy = false;
      });
    } catch (_) {
      fail();
    }
  }

  void logout() {
    expiry?.cancel();
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() {
      user = null;
      accepted = false;
      _token = null;
    });
    google.signOut().catchError((_) {});
  }

  @override
  void dispose() {
    expiry?.cancel();
    events?.cancel();
    _token = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (user != null) return widget.builder(user!, logout);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 54,
                  backgroundImage: AssetImage('assets/mithu.png'),
                ),
                const SizedBox(height: 16),
                Text(
                  'SkillSprout',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Sign in with Google to start learning.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                const Policies(),
                CheckboxListTile(
                  value: accepted,
                  onChanged: busy
                      ? null
                      : (v) => setState(() => accepted = v ?? false),
                  title: const Text(
                    'I am 18 or older and agree to the Terms and Conditions.',
                  ),
                ),
                if (!accepted)
                  const Text('Confirm above to continue.')
                else if (busy || (!ready && error == null))
                  const CircularProgressIndicator()
                else if (ready && kIsWeb)
                  web.renderButton()
                else if (ready)
                  FilledButton(
                    onPressed: () async {
                      try {
                        await google.authenticate();
                      } catch (_) {
                        fail();
                      }
                    },
                    child: const Text('Sign in with Google'),
                  ),
                if (error != null) Text(error!, textAlign: TextAlign.center),
                if (!ready &&
                    error != null &&
                    clientId.isNotEmpty &&
                    endpoint.isNotEmpty)
                  TextButton(onPressed: init, child: const Text('Retry')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
