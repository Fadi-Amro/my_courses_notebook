import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/ai_assistant_service.dart';
import '../data/notebook_store.dart';
import '../models.dart';
import '../ui/common.dart';
import '../ui/theme.dart';

class AiNoteReviewScreen extends StatefulWidget {
  final NotebookEntry entry;
  final String action;

  const AiNoteReviewScreen({
    super.key,
    required this.entry,
    required this.action,
  });

  @override
  State<AiNoteReviewScreen> createState() => _AiNoteReviewScreenState();
}

class _AiNoteReviewScreenState extends State<AiNoteReviewScreen> {
  final _client = Supabase.instance.client;

  late final AiAssistantService _service;
  late final String? _ownerId;

  bool _approved = false;
  bool _loading = false;
  bool _saving = false;
  bool _saved = false;
  bool _saveBlocked = false;

  String? _suggestion;
  String? _error;

  bool get _busy => _loading || _saving;

  bool get _sameUser =>
      _ownerId != null && _client.auth.currentUser?.id == _ownerId;

  bool get _isSummary => widget.action == 'summarize';

  @override
  void initState() {
    super.initState();
    _service = AiAssistantService(_client);
    _ownerId = _client.auth.currentUser?.id;
  }

  Future<void> _generate() async {
    if (_busy || !_approved || !_sameUser || _saved) {
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _suggestion = null;
    });

    try {
      final result = await _service.ask(
        courseId: widget.entry.courseId,
        question: '',
        approvedNonSensitive: _approved,
        action: widget.action,
        entryId: widget.entry.id,
      );

      if (!mounted || !_sameUser) return;

      if (!result.found ||
          result.answer.trim().isEmpty ||
          result.sources.length != 1 ||
          result.sources.first.id != widget.entry.id) {
        throw const AiAssistantException(
          'The AI returned an invalid note suggestion.',
        );
      }

      setState(() {
        _suggestion = result.answer.trim();
      });
    } on AiAssistantException catch (error) {
      if (!mounted || !_sameUser) return;

      setState(() {
        _error = error.message;
      });
    } catch (_) {
      if (!mounted || !_sameUser) return;

      setState(() {
        _error = 'Could not generate a suggestion.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _save() async {
    final suggestion = _suggestion;

    if (_busy ||
        _saved ||
        _saveBlocked ||
        !_sameUser ||
        suggestion == null ||
        suggestion.trim().isEmpty) {
      return;
    }

    final store = NotebookScope.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Apply AI changes?'),
        content: const Text(
          'This will replace the original note content '
          'with the AI suggestion. Its title, date, '
          'bookmark and attachments will remain unchanged.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm save'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted || !_sameUser || _busy) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      // Update only the content of the authorized entry.
      // The original-content filter prevents overwriting
      // a note whose content has changed since it was opened.
      final updated = await _client
          .from('entries')
          .update({'content': suggestion})
          .eq('id', widget.entry.id)
          .eq('course_id', widget.entry.courseId)
          .eq('user_id', _ownerId!)
          .eq('content', widget.entry.content)
          .select('id');

      if (!mounted || !_sameUser) return;

      if (updated.length != 1) {
        setState(() {
          _saveBlocked = true;
          _error =
              'The original note has changed or is '
              'no longer available. Reopen it and try again.';
        });
        return;
      }

      setState(() {
        _saved = true;
      });

      try {
        await store.refresh();

        if (mounted && _sameUser && store.loadError != null) {
          setState(() {
            _error =
                'The changes were saved, but the notebook '
                'could not refresh. Reopen the notebook.';
          });
        }
      } catch (_) {
        if (mounted && _sameUser) {
          setState(() {
            _error =
                'The changes were saved, but the notebook '
                'could not refresh. Reopen the notebook.';
          });
        }
      }
    } catch (_) {
      if (!mounted || !_sameUser) return;

      setState(() {
        _saveBlocked = true;
        _error =
            'Could not confirm the save. Reopen the '
            'original note to check its content.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = NotebookScope.of(context);
    final currentEntry = store.current?.entry(widget.entry.id);

    if (!_sameUser || currentEntry == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('AI Note Review')),
        body: const Center(child: Text('Entry unavailable.')),
      );
    }

    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isSummary ? 'Summarize note' : 'Organize note'),
        ),
        body: SafeArea(
          child: PageWidth(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Icon(Icons.auto_awesome, size: 36, color: pine),

                const SizedBox(height: 16),

                Text(
                  widget.entry.title,
                  style: titleStyle.copyWith(fontSize: 25),
                ),

                const SizedBox(height: 20),

                _contentCard('Original note', widget.entry.content),

                if (_suggestion == null && !_saved) ...[
                  const SizedBox(height: 12),

                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _approved,
                    onChanged: _busy
                        ? null
                        : (value) {
                            setState(() {
                              _approved = value ?? false;
                            });
                          },
                    title: const Text(
                      'I confirm that this note contains '
                      'no sensitive, personal or '
                      'confidential information.',
                      style: TextStyle(fontSize: 13),
                    ),
                    subtitle: const Text(
                      'This note is sent to Google Gemini. '
                      'Use only non-sensitive sample content.',
                    ),
                  ),

                  FilledButton.icon(
                    onPressed: _busy || !_approved ? null : _generate,
                    icon: const Icon(Icons.auto_awesome),
                    label: Text(
                      _loading
                          ? 'Generating suggestion...'
                          : _isSummary
                          ? 'Generate summary'
                          : 'Organize note',
                    ),
                  ),
                ],

                if (_busy) ...[
                  const SizedBox(height: 20),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 12),
                  Text(
                    _saving
                        ? 'Saving approved changes...'
                        : 'Analyzing your notebook entry...',
                    textAlign: TextAlign.center,
                  ),
                ],

                if (_suggestion != null) ...[
                  const SizedBox(height: 24),

                  _contentCard(
                    _isSummary ? 'AI-generated summary' : 'AI-organized note',
                    _suggestion!,
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Source: ${widget.entry.title}',
                    style: const TextStyle(
                      color: pine,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 20),

                  if (!_saved && !_saveBlocked) ...[
                    const Text(
                      'Review the suggestion carefully '
                      'before replacing your original note.',
                    ),

                    const SizedBox(height: 12),

                    FilledButton.icon(
                      onPressed: _busy ? null : _save,
                      icon: const Icon(Icons.check),
                      label: const Text('Approve & save'),
                    ),

                    const SizedBox(height: 8),

                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () {
                              setState(() {
                                _suggestion = null;
                                _error = null;
                                _approved = false;
                              });
                            },
                      icon: const Icon(Icons.close),
                      label: const Text('Reject'),
                    ),
                  ],
                ],

                if (_saved) ...[
                  const SizedBox(height: 20),
                  const Icon(Icons.check_circle_outline, color: pine, size: 36),
                  const SizedBox(height: 8),
                  const Text(
                    'AI changes saved successfully.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: pine, fontWeight: FontWeight.bold),
                  ),
                ],

                if (_error != null) ...[
                  const SizedBox(height: 20),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],

                if (_saved || _saveBlocked) ...[
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: _busy ? null : () => Navigator.pop(context),
                    child: const Text('Back to note'),
                  ),
                ],

                const SizedBox(height: 24),

                const Text(
                  'AI can make mistakes. Always review '
                  'suggestions before saving.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _contentCard(String title, String content) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: pine,
              ),
            ),
            const SizedBox(height: 12),
            SelectableText(
              content,
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
