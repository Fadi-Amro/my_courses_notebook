import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/notebook_store.dart';
import '../data/sample_notebook.dart';
import '../ui/common.dart';
import '../ui/theme.dart';

class AppMark extends StatelessWidget {
  const AppMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 35,
      height: 35,
      decoration: BoxDecoration(
        color: pine,
        borderRadius: BorderRadius.circular(11),
      ),
      child: const Icon(
        Icons.auto_stories_rounded,
        size: 23,
        color: Colors.white,
      ),
    );
  }
}

class ProfileIcon extends StatelessWidget {
  final String name;
  final bool large;
  const ProfileIcon({super.key, required this.name, this.large = false});

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s.characters.first.toUpperCase())
        .join();
    return CircleAvatar(
      radius: large ? 40 : 18,
      backgroundColor: const Color(0xFFEAE6D9),
      child: FittedBox(
        child: Text(
          initials,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: large ? 26 : 13,
            color: ink,
          ),
        ),
      ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = NotebookScope.of(context);
    final book = store.notebook;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: PageWidth(
          width: 510,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 38, 24, 32),
            children: [
              ProfileIcon(name: book.name, large: true),
              const SizedBox(height: 16),
              Text(book.name, style: titleStyle, textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text(
                book.email,
                style: metaStyle.copyWith(fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: covers.first.background,
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(store.isCloud ? 'Cloud notebook' : 'Local profile', style: sectionStyle),
                    const SizedBox(height: 8),
                    Text(store.isCloud
                        ? 'Your courses and entries are saved securely in Supabase. Sign in on another device to access your own notebook.'
                        : 'Your notebooks are saved only on this device. Anyone using it can open a profile with its email. Use sample data only.',
                    ),
                    if (!store.isCloud && book.email == demoEmail) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'These courses and dates are examples. Log out and create a profile to start with an empty notebook.',
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => saveChange(context, store.signOut),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Log out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final name = TextEditingController();
  final password = TextEditingController();
  bool creating = false, saving = false;

  @override
  void dispose() {
    email.dispose();
    name.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit({bool demo = false}) async {
    if (saving || (!demo && !form.currentState!.validate())) return;
    setState(() => saving = true);
    final store = NotebookScope.of(context);
    try {
      if (demo) {
        await store.signIn(demoEmail);
      } else if (creating) {
        await store.register(name.text, email.text, password.text);
      } else {
        await store.signIn(email.text, password.text);
      }
    } on AuthException catch (e) {
      if (mounted) message(context, e.message);
    } on FormatException catch (e) {
      if (mounted) message(context, e.message);
    } catch (_) {
      if (mounted) {
        message(context, 'Could not open your notebook. Check your connection and try again.');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cloud = NotebookScope.of(context).isCloud;
    return Scaffold(
      body: SafeArea(
        child: PageWidth(
          width: 480,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 58),
            children: [
              const Row(
                children: [
                  AppMark(),
                  SizedBox(width: 10),
                  Expanded(child: Text('Notebook', style: sectionStyle)),
                ],
              ),
              const SizedBox(height: 34),
              Text(
                creating ? (cloud ? 'Create an account' : 'Create a profile') : 'Welcome back',
                style: titleStyle,
              ),
              const SizedBox(height: 9),
              Text(
                cloud ? 'Sign in to access your private courses and notes.' : 'This local demo uses an email to select a notebook. No password or verification is needed.',
                style: metaStyle.copyWith(fontSize: 15),
              ),
              const SizedBox(height: 8),
              Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (creating) ...[
                      const FormLabel('Full name'),
                      TextFormField(
                        key: const ValueKey('profile-name'),
                        controller: name,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText: 'Your name',
                        ),
                        textInputAction: TextInputAction.next,
                        validator: (v) => nonBlank(v, 'a name'),
                      ),
                    ],
                    const FormLabel('Email'),
                    TextFormField(
                      key: const ValueKey('profile-email'),
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        hintText: 'student@example.com',
                      ),
                      autocorrect: false,
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (!RegExp(
                              r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                            ).hasMatch(text) ||
                            text.length > 240) {
                          return 'Enter a valid email address.';
                        }
                        return null;
                      },
                    ),
                    if (cloud) ...[
                      const FormLabel('Password'),
                      TextFormField(
                        key: const ValueKey('profile-password'),
                        controller: password,
                        obscureText: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: const InputDecoration(hintText: 'Your password'),
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Enter a password.';
                          if (creating && value.length < 8) return 'Use at least 8 characters.';
                          return null;
                        },
                      ),
                    ],
                    const SizedBox(height: 22),
                    SubmitButton(
                      text: creating ? (cloud ? 'Create account' : 'Create profile') : 'Log in',
                      saving: saving,
                      onPressed: submit,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: saving
                    ? null
                    : () {
                        form.currentState?.reset();
                        setState(() => creating = !creating);
                      },
                child: Text(
                  creating ? 'Back to login' : (cloud ? 'Create an account' : 'Create a local profile'),
                ),
              ),
              if (!cloud) ...[
                const SizedBox(height: 18),
                const Divider(),
                const SizedBox(height: 18),
                OutlinedButton(
                  onPressed: saving ? null : () => submit(demo: true),
                  child: const Text('Open demo notebook'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
