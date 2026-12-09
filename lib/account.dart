import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccountPage extends StatefulWidget {
  final SharedPreferences prefs;
  final ValueChanged<String> onLogin;
  const AccountPage(this.prefs, this.onLogin, {super.key});
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  String name = '', password = '', message = '';
  bool register = false, busy = false;
  Future<void> submit() async {
    final id = name.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(id) || password.length < 8) {
      setState(() => message =
          'Use a 3–24 character username (letters, digits or _) and a password of 8 or more characters.');
      return;
    }
    setState(() {
      busy = true;
      message = '';
    });
    try {
      final key = 'account/$id';
      final record = widget.prefs.getString(key);
      if (register && record != null) {
        throw const FormatException('That username is taken.');
      }
      if (!register && record == null) {
        throw const FormatException('Check your username and password.');
      }
      final random = Random.secure();
      final salt = register
          ? List.generate(16, (_) => random.nextInt(256))
          : base64Decode(record!.split('.')[0]);
      final algorithm =
          Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 210000, bits: 256);
      final hash = await algorithm.deriveKeyFromPassword(
          password: password, nonce: salt);
      final encoded =
          '${base64Encode(salt)}.${base64Encode(await hash.extractBytes())}';
      if (register) {
        if (!await widget.prefs.setString(key, encoded)) {
          throw StateError('Save failed');
        }
      } else if (record != encoded) {
        throw const FormatException('Check your username and password.');
      }
      if (!await widget.prefs.setString('session', id)) {
        throw StateError('Save failed');
      }
      if (mounted) {
        widget.onLogin(id);
      }
    } on FormatException catch (e) {
      if (mounted) {
        setState(() => message = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
            () => message = 'Could not open your account. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: SafeArea(
          child: Center(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Stack(
                                    alignment: Alignment.bottomLeft,
                                    children: [
                                      Image.asset('assets/cover.jpg',
                                          height: 172,
                                          width: double.infinity,
                                          fit: BoxFit.cover),
                                      const Padding(
                                          padding: EdgeInsets.all(18),
                                          child: Text('Form Lab',
                                              style: TextStyle(
                                                  fontSize: 38,
                                                  fontWeight: FontWeight.w900,
                                                  color: Colors.white)))
                                    ])),
                            const SizedBox(height: 24),
                            Text(
                                register
                                    ? 'Create a local account'
                                    : 'Sign in to your training log',
                                style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 8),
                            const Text(
                                'Your saved lessons and progress stay on this device.'),
                            TextField(
                                enabled: !busy,
                                onChanged: (v) => name = v,
                                decoration: const InputDecoration(
                                    labelText: 'Username')),
                            TextField(
                                enabled: !busy,
                                onChanged: (v) => password = v,
                                obscureText: true,
                                decoration: const InputDecoration(
                                    labelText: 'Password')),
                            if (message.isNotEmpty)
                              Text(message,
                                  style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.error)),
                            const SizedBox(height: 20),
                            FilledButton(
                                onPressed: busy ? null : submit,
                                child: Text(busy
                                    ? 'Opening…'
                                    : register
                                        ? 'Create account'
                                        : 'Sign in')),
                            TextButton(
                                onPressed: busy
                                    ? null
                                    : () => setState(() {
                                          register = !register;
                                          message = '';
                                        }),
                                child: Text(register
                                    ? 'Already registered? Sign in'
                                    : 'New here? Create an account'))
                          ]))))));
}
