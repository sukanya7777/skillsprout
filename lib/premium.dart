import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'sign_in.dart';
import 'policies.dart';

const _key = String.fromEnvironment('REVENUECAT_GOOGLE_API_KEY');

class MonthlyLimit implements Exception {}

bool matchesPlan(String id, bool annual) =>
    id == 'skillsprout_premium:${annual ? 'yearly' : 'monthly'}';

class PremiumPage extends StatefulWidget {
  const PremiumPage({super.key});
  @override
  State<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends State<PremiumPage> {
  final session = authHeaders['Authorization'];
  bool temporary = false, busy = false, active = false, annual = true;
  Package? year, month;
  String? id, message;
  Map? limits;
  @override
  void initState() {
    super.initState();
    run(load);
  }

  void guard() {
    if (!mounted ||
        session == null ||
        authHeaders['Authorization'] != session) {
      throw StateError('Sign in again');
    }
  }

  Future<Map> status() async {
    guard();
    final res = await http
        .post(
          Uri.parse('$endpoint/api/premium'),
          headers: authHeaders,
          body: '{}',
        )
        .timeout(const Duration(seconds: 14));
    guard();
    if (res.statusCode != 200) throw StateError('Unavailable');
    final data = jsonDecode(res.body) as Map;
    if ((data['id'] as String).isEmpty || (id != null && id != data['id'])) {
      throw StateError('Account changed');
    }
    return data;
  }

  Future<void> load() async {
    final data = await status();
    id = data['id'];
    limits = data['limits'];
    active = data['active'] == true;
    temporary = data['temporary'] == true;
    if (temporary) return;
    if (_key.isEmpty) return;
    if (!await Purchases.isConfigured) {
      await Purchases.configure(PurchasesConfiguration(_key)..appUserID = id);
    } else if (await Purchases.appUserID != id) {
      await Purchases.logIn(id!);
    }
    guard();
    if (active) return;
    final offer = (await Purchases.getOfferings()).current;
    if (offer?.identifier != 'default') throw StateError('No offer');
    final m = offer?.monthly, y = offer?.annual;
    if (m == null ||
        y == null ||
        !matchesPlan(m.storeProduct.identifier, false) ||
        !matchesPlan(y.storeProduct.identifier, true)) {
      throw StateError('Plans unavailable');
    }
    month = m;
    year = y;
  }

  Future<void> run(Future<void> Function() fn) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await fn();
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      message = code == PurchasesErrorCode.purchaseCancelledError
          ? 'Purchase cancelled.'
          : code == PurchasesErrorCode.paymentPendingError
          ? 'Payment pending. Check Google Play before trying again.'
          : 'Check your Google Play account and try restoring purchases.';
    } catch (_) {
      message =
          'Premium is unavailable right now. If you already paid, restore your purchase before trying again.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> checkout(bool restore) async {
    if (id == null ||
        !await Purchases.isConfigured ||
        await Purchases.appUserID != id) {
      throw StateError('Wrong account');
    }
    guard();
    final info = restore
        ? await Purchases.restorePurchases()
        : (await Purchases.purchase(
            PurchaseParams.package(annual ? year! : month!),
          )).customerInfo;
    if (!info.entitlements.active.containsKey('premium')) {
      message = restore
          ? 'No active Premium subscription found.'
          : 'Waiting for Google Play confirmation.';
      return;
    }
    final data = await status();
    active = data['active'] == true;
    message = active
        ? 'Premium is active. Return to your lesson to continue.'
        : 'Purchase received. Restore again shortly to sync access.';
  }

  @override
  Widget build(BuildContext context) {
    final selected = annual ? year : month;
    final cap = limits?['premium'];
    return Scaffold(
      appBar: AppBar(title: const Text('SkillSprout Premium')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: const Color(0xff124c39),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.spa_rounded,
                        color: Color(0xffffcc59),
                        size: 38,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        active ? 'Premium is active' : 'More room to learn',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        cap == null
                            ? 'All lesson languages stay free.'
                            : 'Each month • ${cap["course"]} courses, ${cap["tutor"]} tutor replies, ${cap["listen"]} narrations and ${cap["feedback"]} feedback requests.${cap["transcribe"] == null ? "" : " Also includes ${cap['transcribe']} voice goals and ${cap['translate']} course translations."} All lesson languages stay free.',
                        style: const TextStyle(
                          color: Colors.white,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (busy) const LinearProgressIndicator(),
                if (message != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(message!, semanticsLabel: message),
                  ),
                if (!active && selected != null) ...[
                  for (final yearly in [true, false])
                    Card(
                      color: annual == yearly
                          ? const Color(0xffdff2d9)
                          : Colors.white,
                      child: ListTile(
                        onTap: busy
                            ? null
                            : () => setState(() => annual = yearly),
                        selected: annual == yearly,
                        leading: Icon(
                          annual == yearly
                              ? Icons.check_circle
                              : Icons.circle_outlined,
                        ),
                        title: Text(yearly ? 'Yearly' : 'Monthly'),
                        trailing: Text(
                          (yearly ? year! : month!).storeProduct.priceString,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: busy ? null : () => run(() => checkout(false)),
                    child: Text(
                      'Subscribe • ${selected.storeProduct.priceString} / ${annual ? "year" : "month"}',
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Google Play charges the full amount and renews automatically each billing period until you cancel. Manage or cancel in Google Play.',
                  ),
                ] else if (!active && !busy)
                  OutlinedButton(
                    onPressed: () => run(load),
                    child: const Text('Retry'),
                  ),
                if (id != null && !temporary)
                  TextButton(
                    onPressed: busy ? null : () => run(() => checkout(true)),
                    child: const Text('Restore purchases'),
                  ),
                if (!temporary)
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => run(() async {
                            if (!await launchUrl(
                              Uri.https(
                                'play.google.com',
                                '/store/account/subscriptions',
                              ),
                              mode: LaunchMode.externalApplication,
                            )) {
                              throw StateError('Unavailable');
                            }
                          }),
                    child: const Text('Manage in Google Play'),
                  ),
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    for (final item in {
                      'terms': 'Terms',
                      'privacy': 'Privacy',
                    }.entries)
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                PolicyPage(slug: item.key, title: item.value),
                          ),
                        ),
                        child: Text(item.value),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
