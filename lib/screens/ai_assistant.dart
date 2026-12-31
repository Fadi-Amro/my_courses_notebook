import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/ai_assistant_service.dart';
import '../data/notebook_store.dart';
import '../ui/common.dart';
import '../ui/theme.dart';
import 'entry_details.dart';

class AiAssistantScreen extends StatefulWidget {
  final String courseId;

  const AiAssistantScreen({super.key, required this.courseId});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _controller = TextEditingController();

  final _client = Supabase.instance.client;

  late final AiAssistantService _service;
  late final String? _ownerId;

  bool _loading = false;
  bool _approved = false;

  String? _error;
  String? _submittedQuestion;
  AiAnswer? _answer;

  @override
  void initState() {
    super.initState();

    _service = AiAssistantService(_client);
    _ownerId = _client.auth.currentUser?.id;
  }

  bool get _sameUser =>
      _ownerId != null && _client.auth.currentUser?.id == _ownerId;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    if (_loading || !_sameUser) return;

    final question = _controller.text.trim();

    if (question.isEmpty || question.length > 500) {
      setState(() {
        _error = 'Enter a question between 1 and 500 characters.';
      });
      return;
    }

    if (!_approved) {
      setState(() {
        _error = 'Please confirm the privacy notice.';
      });
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = null;
      _answer = null;
      _submittedQuestion = question;
    });

    try {
      final result = await _service.ask(
        courseId: widget.courseId,
        question: question,
        approvedNonSensitive: _approved,
      );

      if (!mounted || !_sameUser) return;

      setState(() {
        _answer = result;
      });
    } on AiAssistantException catch (error) {
      if (!mounted || !_sameUser) return;

      setState(() {
        _error = error.message;
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void _openSource(AiSource source) {
    if (!_sameUser) return;

    final book = NotebookScope.of(context).current;
    final entry = book?.entry(source.id);

    if (entry == null || entry.courseId != widget.courseId) {
      message(context, 'This source is no longer available.');
      return;
    }

    openScreen(context, EntryDetails(entryId: entry.id));
  }

  @override
  Widget build(BuildContext context) {
    final store = NotebookScope.of(context);

    final course = store.current?.course(widget.courseId);

    if (!_sameUser || course == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notebook Assistant')),
        body: const Center(child: Text('Course unavailable.')),
      );
    }

    final answer = _answer;

    return Scaffold(
      appBar: AppBar(title: const Text('Notebook Assistant')),
      body: SafeArea(
        child: PageWidth(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: pine.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.auto_awesome, color: pine, size: 30),
                    const SizedBox(height: 12),
                    Text(course.name, style: titleStyle.copyWith(fontSize: 24)),
                    const SizedBox(height: 8),
                    const Text(
                      'Ask questions about the information '
                      'stored in this course notebook.',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              Text('Ask a question', style: titleStyle.copyWith(fontSize: 20)),

              const SizedBox(height: 12),

              TextField(
                controller: _controller,
                enabled: !_loading,
                maxLength: 500,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: 'Ask about your course notes...',
                  border: OutlineInputBorder(),
                ),
              ),

              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _approved,
                onChanged: _loading
                    ? null
                    : (value) {
                        setState(() {
                          _approved = value ?? false;
                        });
                      },
                title: const Text(
                  'I confirm that my question and course '
                  'notes contain no sensitive, personal '
                  'or confidential information.',
                  style: TextStyle(fontSize: 13),
                ),
                subtitle: const Text(
                  'Your question and course notes are sent to Google Gemini. '
                  'Use only non-sensitive sample content.',
                  style: TextStyle(fontSize: 12),
                ),
              ),

              const SizedBox(height: 10),

              FilledButton.icon(
                onPressed: _loading || !_approved ? null : _ask,
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome),
                label: Text(_loading ? 'Generating answer...' : 'Ask AI'),
              ),

              if (_loading) ...[
                const SizedBox(height: 20),
                const LinearProgressIndicator(),
                const SizedBox(height: 12),
                const Text(
                  'Analyzing your course notes...',
                  textAlign: TextAlign.center,
                ),
              ],

              if (_error != null) ...[
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red),
                        const SizedBox(height: 8),
                        Text(_error!),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: _loading || !_approved ? null : _ask,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              if (answer != null) ...[
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.auto_awesome, color: pine),
                            SizedBox(width: 8),
                            Text(
                              'AI Answer',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        if (_submittedQuestion != null)
                          Text(
                            _submittedQuestion!,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),

                        const SizedBox(height: 10),

                        SelectableText(
                          answer.answer,
                          style: const TextStyle(fontSize: 16, height: 1.5),
                        ),

                        if (answer.sources.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          const Divider(),
                          const SizedBox(height: 8),

                          const Text(
                            'Notebook sources',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),

                          for (final source in answer.sources)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.description_outlined,
                                color: pine,
                              ),
                              title: Text(source.title),
                              subtitle: const Text('Open original note'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => _openSource(source),
                            ),
                        ] else if (!answer.found) ...[
                          const SizedBox(height: 12),
                          const Text(
                            'No supporting notebook sources '
                            'were found.',
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 24),

              const Text(
                'AI can make mistakes. Verify answers '
                'using your original notebook entries.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
