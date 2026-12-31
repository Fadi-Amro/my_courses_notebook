import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

class AiSource {
  final String id;
  final String title;

  const AiSource({required this.id, required this.title});

  factory AiSource.fromJson(Map<String, dynamic> json) {
    return AiSource(id: json['id'] as String, title: json['title'] as String);
  }
}

class AiAnswer {
  final bool found;
  final String answer;
  final List<AiSource> sources;

  const AiAnswer({
    required this.found,
    required this.answer,
    required this.sources,
  });

  factory AiAnswer.fromJson(Map<String, dynamic> json) {
    return AiAnswer(
      found: json['found'] as bool,
      answer: json['answer'] as String,
      sources: (json['sources'] as List)
          .map(
            (source) =>
                AiSource.fromJson(Map<String, dynamic>.from(source as Map)),
          )
          .toList(),
    );
  }
}

class AiAssistantException implements Exception {
  final String message;

  const AiAssistantException(this.message);

  @override
  String toString() => message;
}

class AiAssistantService {
  final SupabaseClient _client;

  AiAssistantService(this._client);

  Future<AiAnswer> ask({
    required String courseId,
    required String question,
    required bool approvedNonSensitive,
    String action = 'ask',
    String? entryId,
  }) async {
    final text = question.trim();

    if (action != 'ask' && action != 'summarize' && action != 'organize') {
      throw const AiAssistantException('Unsupported AI operation.');
    }

    if (action == 'ask' && (text.isEmpty || text.length > 500)) {
      throw const AiAssistantException(
        'Enter a question between 1 and 500 characters.',
      );
    }

    if (action != 'ask' && (entryId == null || entryId.isEmpty)) {
      throw const AiAssistantException('Select a valid notebook entry.');
    }

    if (!approvedNonSensitive) {
      throw const AiAssistantException(
        'Please confirm that the AI input is non-sensitive.',
      );
    }

    final userId = _client.auth.currentUser?.id;

    if (userId == null) {
      throw const AiAssistantException(
        'Please sign in to use the AI assistant.',
      );
    }

    try {
      final response = await _client.functions
          .invoke(
            'notebook-assistant',

            body: {
              'action': action,
              'course_id': courseId,
              if (action == 'ask') 'question': text,
              if (action != 'ask') 'entry_id': entryId,
              'approved_non_sensitive': true,
            },
          )
          .timeout(const Duration(seconds: 100));

      if (_client.auth.currentUser?.id != userId) {
        throw const AiAssistantException(
          'Your session has changed. Please sign in again.',
        );
      }

      final data = response.data;

      if (data is! Map || data['success'] != true) {
        throw const AiAssistantException(
          'The assistant returned an invalid response.',
        );
      }

      return AiAnswer.fromJson(Map<String, dynamic>.from(data));
    } on AiAssistantException {
      rethrow;
    } on TimeoutException {
      throw const AiAssistantException(
        'The AI assistant took too long to respond. '
        'Please try again.',
      );
    } on FunctionException catch (error) {
      switch (error.status) {
        case 400:
          throw const AiAssistantException(
            'The question or request could not be processed.',
          );
        case 401:
          throw const AiAssistantException(
            'Your session has expired. Please sign in again.',
          );
        case 403:
          throw const AiAssistantException(
            'AI access is restricted to authorized, '
            'approved sample notes during free-tier testing.',
          );
        case 404:
          throw const AiAssistantException(
            'Course not found or access denied.',
          );
        case 429:
          throw const AiAssistantException(
            'The AI request limit has been reached. '
            'Please try again later.',
          );
        case 504:
          throw const AiAssistantException(
            'The AI service took too long to respond.',
          );
        default:
          throw const AiAssistantException(
            'The AI assistant is temporarily unavailable. '
            'Please try again.',
          );
      }
    } catch (_) {
      throw const AiAssistantException(
        'Could not complete the AI request. '
        'Check your connection and try again.',
      );
    }
  }
}
