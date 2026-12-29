import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> clearAccount(
  SharedPreferences prefs,
  String id,
  Future<void> Function() removeRemote,
) async {
  await removeRemote();
  await prefs.reload();
  for (final key
      in prefs
          .getKeys()
          .where((k) => k.startsWith('skillsprout.$id.'))
          .toList()) {
    if (!await prefs.remove(key)) throw Exception('Local deletion failed');
  }
}

class Policies extends StatelessWidget {
  final int languageIndex;
  const Policies({super.key, this.delete, this.languageIndex = 0});
  final Future<void> Function()? delete;
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    children: [
      for (final entry
          in (languageIndex == 1
                  ? const {
                      'privacy': 'गोपनीयता नीति',
                      'terms': 'नियम और शर्तें',
                      'delete-account': 'खाता हटाएँ',
                    }
                  : languageIndex == 2
                  ? const {
                      'privacy': 'గోప్యతా విధానం',
                      'terms': 'నిబంధనలు, షరతులు',
                      'delete-account': 'ఖాతా తొలగించండి',
                    }
                  : const {
                      'privacy': 'Privacy Policy',
                      'terms': 'Terms and Conditions',
                      'delete-account': 'Delete account',
                    })
              .entries)
        TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PolicyPage(
                slug: entry.key,
                title: entry.value,
                delete: delete,
              ),
            ),
          ),
          child: Text(entry.value),
        ),
    ],
  );
}

class PolicyPage extends StatefulWidget {
  const PolicyPage({
    required this.slug,
    required this.title,
    this.delete,
    super.key,
  });
  final String slug, title;
  final Future<void> Function()? delete;
  @override
  State<PolicyPage> createState() => _PolicyState();
}

class _PolicyState extends State<PolicyPage> {
  late final data = rootBundle
      .loadString('assets/legal.json')
      .then((s) => jsonDecode(s) as Map);
  bool deleting = false;
  Future<void> confirm() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete your SkillSprout account?'),
        content: const Text(
          'This permanently removes your work here and your reports on the server. Other devices and your Google account are unaffected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete permanently'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => deleting = true);
    try {
      await widget.delete!();
    } catch (_) {
      if (mounted) {
        setState(() => deleting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Deletion could not be completed. Retry or email support.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !deleting,
    child: Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: FutureBuilder<Map>(
          future: data,
          builder: (ctx, s) {
            if (s.hasError) {
              return const Center(child: Text('Please reopen this page.'));
            }
            if (!s.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final email = s.data!['email'] as String;
            final deletion = widget.slug == 'delete-account';
            return SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('SkillSprout  •  ${s.data!["updated"]}'),
                  Text('Operated by ${s.data!["operator"]}'),
                  for (final section
                      in s.data!['pages'][widget.slug]['sections']) ...[
                    const SizedBox(height: 22),
                    Text(
                      section[0],
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      section[1],
                      style: const TextStyle(height: 1.5, fontSize: 16),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SelectableText(email),
                  OutlinedButton(
                    onPressed: () async {
                      final uri = Uri(
                        scheme: 'mailto',
                        path: email,
                        query:
                            'subject=${Uri.encodeComponent(deletion ? 'Delete my SkillSprout account' : 'SkillSprout support')}',
                      );
                      try {
                        if (await launchUrl(uri)) return;
                      } catch (_) {}
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text('Email $email from your mail app.'),
                          ),
                        );
                      }
                    },
                    child: Text(
                      deletion ? 'Request deletion by email' : 'Email support',
                    ),
                  ),
                  if (deletion && widget.delete != null)
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.red.shade900,
                      ),
                      onPressed: deleting ? null : confirm,
                      child: Text(
                        deleting
                            ? 'Deleting…'
                            : 'Delete my SkillSprout account',
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}
