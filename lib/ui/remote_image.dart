import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/notebook_store.dart';

/// Downloads an authenticated private image only when its preview is visible.
/// The Future is cached rather than restarted on every build.
class RemoteImage extends StatefulWidget {
  final String path;
  final Widget Function(Uint8List bytes) builder;
  const RemoteImage({super.key, required this.path, required this.builder});

  @override
  State<RemoteImage> createState() => _RemoteImageState();
}

class _RemoteImageState extends State<RemoteImage> {
  late Future<Uint8List> request;
  NotebookStore? store;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = NotebookScope.of(context);
    if (store != next) {
      store = next;
      request = next.loadImage(widget.path);
    }
  }

  @override
  void didUpdateWidget(covariant RemoteImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) {
      request = store!.loadImage(widget.path);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: request,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const SizedBox(height: 90, child: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError || !snapshot.hasData) {
        return Column(
          children: [
            const Text('Could not load the attached image.'),
            TextButton(
              onPressed: () => setState(() => request = store!.loadImage(widget.path)),
              child: const Text('Retry image'),
            ),
          ],
        );
      }
      return widget.builder(snapshot.requireData);
    },
  );
}
