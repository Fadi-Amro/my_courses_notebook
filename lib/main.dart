import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/notebook_store.dart';
import 'data/supabase_notebook_store.dart';
import 'screens/home.dart';
import 'screens/profiles.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NotebookStartup());
}

class NotebookStartup extends StatefulWidget {
  const NotebookStartup({super.key});

  @override
  State<NotebookStartup> createState() => _NotebookStartupState();
}

class _NotebookStartupState extends State<NotebookStartup> {
  late Future<NotebookStore> opening;
  bool initialized = false;
  NotebookStore? store;

  @override
  void initState() {
    super.initState();
    opening = openNotebook();
  }

  Future<NotebookStore> openNotebook() async {
    const url = String.fromEnvironment('SUPABASE_URL');
    const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    if (url.isEmpty || !key.startsWith('sb_publishable_')) {
      throw const FormatException('Supply a project URL and publishable key.');
    }
    if (!initialized) {
      await Supabase.initialize(url: url, publishableKey: key);
      initialized = true;
    }
    final result = SupabaseNotebookStore(Supabase.instance.client);
    await result.restore();
    if (!mounted) {
      result.dispose();
      throw StateError('Startup was closed.');
    }
    store = result;
    return result;
  }

  @override
  void dispose() {
    store?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<NotebookStore>(
      future: opening,
      builder: (context, snapshot) {
        if (snapshot.hasData) return NotebookApp(store: snapshot.requireData);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: notebookTheme(),
          home: Scaffold(
            body: Center(
              child: snapshot.hasError
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('Could not start Supabase. Check the connection configuration and internet access.', textAlign: TextAlign.center),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: () =>
                              setState(() => opening = openNotebook()),
                          child: const Text('Try again'),
                        ),
                      ],
                    )
                  : const CircularProgressIndicator(),
            ),
          ),
        );
      },
    );
  }
}

class NotebookApp extends StatelessWidget {
  final NotebookStore store;
  const NotebookApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return NotebookScope(store: store, child: const _Application());
  }
}

class _Application extends StatelessWidget {
  const _Application();

  @override
  Widget build(BuildContext context) {
    final store = NotebookScope.of(context);
    final profile = store.current;
    return MaterialApp(
      // Switching profiles also clears any open routes from the previous one.
      key: ValueKey(profile?.email),
      title: 'My Courses Notebook',
      debugShowCheckedModeBanner: false,
      theme: notebookTheme(),
      home: store.loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : store.loadError != null
              ? const _NotebookLoadError()
              : profile == null ? const LoginScreen() : const HomeScreen(),
    );
  }
}

class _NotebookLoadError extends StatelessWidget {
  const _NotebookLoadError();

  @override
  Widget build(BuildContext context) {
    final store = NotebookScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(store.loadError ?? 'Could not load notebook.', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(onPressed: store.refresh, child: const Text('Try again')),
                TextButton(
                  onPressed: () async {
                    try {
                      await store.signOut();
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not sign out. Try again.')));
                      }
                    }
                  },
                  child: const Text('Log out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
