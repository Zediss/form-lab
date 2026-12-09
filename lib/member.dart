import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'lessons.dart';

String money(int amount) =>
    '${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')} IQD';

class Member {
  final SharedPreferences prefs;
  final String user;
  Member(this.prefs, this.user);
  String get profileKey => '$user/profile';
  Map<String, dynamic> get profile =>
      jsonDecode(prefs.getString(profileKey) ?? '{}');
  String get summary =>
      '${profile['gender']} · ${profile['height']} cm · ${profile['weight']} kg';
  String receipt(Lesson l) => '$user/receipt/${l.title}';
  bool owns(Lesson l) => prefs.containsKey(receipt(l));
  // The receipt is both proof of ownership and the amount spent.
  int get balance =>
      100000 -
      prefs
          .getKeys()
          .where((k) => k.startsWith('$user/receipt/'))
          .fold<int>(0, (sum, k) => sum + (prefs.getInt(k) ?? 0));
  int price(Lesson l) => const {
        'Shoulders': 12000,
        'Abs': 8000,
        'Lower body': 10000,
        'Upper body': 15000
      }[l.group]!;
  Future<bool> buy(Lesson l) async {
    if (owns(l)) return true;
    if (balance < price(l)) return false;
    return prefs.setInt(receipt(l), price(l));
  }

  List<String> get recent => prefs.getStringList('$user/recent') ?? [];
  Future<void> visit(Lesson l) async {
    await prefs.setStringList('$user/recent',
        [l.title, ...recent.where((t) => t != l.title)].take(6).toList());
  }
}

class ProfileForm extends StatefulWidget {
  final Member member;
  final VoidCallback done;
  const ProfileForm(this.member, this.done, {super.key});
  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  late final data = widget.member.profile;
  late String? gender = data['gender'];
  late String height = data['height']?.toString() ?? '',
      weight = data['weight']?.toString() ?? '';
  String error = '';
  bool busy = false;
  Future<void> save() async {
    final h = double.tryParse(height.trim()),
        w = double.tryParse(weight.trim());
    if (gender == null ||
        h == null ||
        w == null ||
        !h.isFinite ||
        !w.isFinite ||
        h <= 0 ||
        w <= 0 ||
        h > 300 ||
        w > 700) {
      setState(() => error =
          'Choose Male or Female and enter a valid height in cm and weight in kg.');
      return;
    }
    setState(() => busy = true);
    try {
      if (!await widget.member.prefs.setString(widget.member.profileKey,
          jsonEncode({'gender': gender, 'height': h, 'weight': w}))) {
        throw StateError('Save failed');
      }
      if (mounted) widget.done();
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Could not save your profile. Try again.';
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Your profile')),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(widget.member.user,
                        style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 8),
                    Text('Practice wallet · ${money(widget.member.balance)}'),
                    const SizedBox(height: 22),
                    const Text('Gender'),
                    Wrap(spacing: 8, children: [
                      for (final g in ['Male', 'Female'])
                        ChoiceChip(
                            label: Text(g),
                            selected: g == gender,
                            onSelected: (_) => setState(() => gender = g))
                    ]),
                    const SizedBox(height: 16),
                    TextFormField(
                        initialValue: height,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Height (cm)',
                            prefixIcon: Icon(Icons.height)),
                        onChanged: (v) => height = v),
                    const SizedBox(height: 12),
                    TextFormField(
                        initialValue: weight,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Weight (kg)',
                            prefixIcon: Icon(Icons.monitor_weight_outlined)),
                        onChanged: (v) => weight = v),
                    if (error.isNotEmpty)
                      Text(error,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error)),
                    const SizedBox(height: 18),
                    FilledButton(
                        onPressed: busy ? null : save,
                        child: const Text('Save and continue'))
                  ]))));
}
