import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'data/notebook_store.dart';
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

  @override
  void initState() {
    super.initState();
    opening = openNotebook();
  }

  Future<NotebookStore> openNotebook() async {
    await Hive.initFlutter();
    final store = NotebookStore(await Hive.openBox<String>('course_notebooks'));
    await store.restore();
    return store;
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
                        const Text('Could not open your local notebook.'),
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
    final profile = NotebookScope.of(context).current;
    return MaterialApp(
      // Switching profiles also clears any open routes from the previous one.
      key: ValueKey(profile?.email),
      title: 'My Courses Notebook',
      debugShowCheckedModeBanner: false,
      theme: notebookTheme(),
      home: profile == null ? const LoginScreen() : const HomeScreen(),
    );
  }
}
