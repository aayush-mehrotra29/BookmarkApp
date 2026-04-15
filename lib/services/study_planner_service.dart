import 'dart:convert';

import 'package:bookmark/models/calendar_event_model.dart';
import 'package:bookmark/models/study_recommendation_model.dart';
import 'package:bookmark/services/calendar_service.dart';
import 'package:firebase_ai/firebase_ai.dart';

class StudyPlannerService {
  final CalendarService _calendarService;
  GenerativeModel? _model;

  StudyPlannerService({
    CalendarService? calendarService,
    GenerativeModel? model,
  }) : _calendarService = calendarService ?? CalendarService(),
       _model = model;

  GenerativeModel get _aiModel {
    return _model ??= FirebaseAI.googleAI().generativeModel(
      model: 'gemini-2.5-flash',
    );
  }

  Future<StudyPlanResult> loadStudyPlan() async {
    try {
      final url = await _calendarService.getSavedUrl();
      if (url == null || url.isEmpty) {
        return const StudyPlanResult(isConnected: false);
      }

      final events = await _calendarService.fetchEvents(url);
      return StudyPlanResult(isConnected: true, events: events);
    } catch (e) {
      return StudyPlanResult(isConnected: false, errorMessage: e.toString());
    }
  }

  Future<List<StudyRecommendation>> buildRecommendations(
    List<CalendarEvent> events,
  ) async {
    final heuristicRecommendations = _buildHeuristicRecommendations(events);
    if (heuristicRecommendations.isEmpty) {
      return const [];
    }

    try {
      final refined = await _refineWithAi(heuristicRecommendations);
      if (refined.isNotEmpty) {
        return refined;
      }
    } catch (_) {
      // Fallback to heuristics if the model is unavailable or returns bad JSON.
    }

    return heuristicRecommendations;
  }

  List<StudyRecommendation> _buildHeuristicRecommendations(
    List<CalendarEvent> events,
  ) {
    final now = DateTime.now();
    final recommendations = <StudyRecommendation>[];

    for (final event in events) {
      final normalizedStart = DateTime(
        event.dtStart.year,
        event.dtStart.month,
        event.dtStart.day,
      );
      final today = DateTime(now.year, now.month, now.day);
      final daysUntil = normalizedStart.difference(today).inDays;

      if (daysUntil < 0 || daysUntil > 10) {
        continue;
      }

      final type = _classifyEvent(event);
      final recommendation = switch (type) {
        StudyRecommendationKind.examPrep => _buildExamRecommendation(
          event,
          daysUntil,
        ),
        StudyRecommendationKind.projectWork => _buildProjectRecommendation(
          event,
          daysUntil,
        ),
        StudyRecommendationKind.assignmentPrep =>
          _buildAssignmentRecommendation(event, daysUntil),
        StudyRecommendationKind.review => _buildReviewRecommendation(
          event,
          daysUntil,
        ),
      };

      if (recommendation != null) {
        recommendations.add(recommendation);
      }
    }

    recommendations.sort((a, b) => a.priority.compareTo(b.priority));
    return recommendations.take(5).toList();
  }

  StudyRecommendationKind _classifyEvent(CalendarEvent event) {
    final text = '${event.summary} ${event.description}'.toLowerCase();

    if (RegExp(
      r'\b(test|exam|quiz|midterm|final|assessment)\b',
    ).hasMatch(text)) {
      return StudyRecommendationKind.examPrep;
    }

    if (RegExp(
      r'\b(project|presentation|paper|essay|report|lab)\b',
    ).hasMatch(text)) {
      return StudyRecommendationKind.projectWork;
    }

    if (RegExp(
      r'\b(homework|assignment|worksheet|discussion|submission|due)\b',
    ).hasMatch(text)) {
      return StudyRecommendationKind.assignmentPrep;
    }

    return StudyRecommendationKind.review;
  }

  StudyRecommendation? _buildExamRecommendation(
    CalendarEvent event,
    int daysUntil,
  ) {
    if (daysUntil > 5) return null;

    final urgency = daysUntil <= 1
        ? StudyRecommendationUrgency.urgent
        : daysUntil <= 3
        ? StudyRecommendationUrgency.soon
        : StudyRecommendationUrgency.upcoming;
    final focusAreas = _extractFocusAreas(event);

    return StudyRecommendation(
      event: event,
      urgency: urgency,
      kind: StudyRecommendationKind.examPrep,
      priority: daysUntil,
      headline: daysUntil <= 0
          ? 'Review for ${event.summary} today'
          : daysUntil == 1
          ? 'Begin studying for ${event.summary} tonight'
          : 'Start studying for ${event.summary}',
      body: daysUntil <= 1
          ? 'Block 45 to 60 minutes for active recall and practice problems before the test window.'
          : 'Use the next $daysUntil days to review notes, quiz yourself, and close weak spots before the test.',
      focusAreas: focusAreas,
    );
  }

  StudyRecommendation? _buildProjectRecommendation(
    CalendarEvent event,
    int daysUntil,
  ) {
    if (daysUntil > 7) return null;

    final urgency = daysUntil <= 2
        ? StudyRecommendationUrgency.urgent
        : daysUntil <= 4
        ? StudyRecommendationUrgency.soon
        : StudyRecommendationUrgency.upcoming;

    return StudyRecommendation(
      event: event,
      urgency: urgency,
      kind: StudyRecommendationKind.projectWork,
      priority: daysUntil + 3,
      headline: daysUntil <= 1
          ? 'Push ${event.summary} forward now'
          : 'Make progress on ${event.summary}',
      body: daysUntil <= 2
          ? 'Finish the hardest section first so the deadline does not turn into last-minute cleanup.'
          : 'Set one milestone today: outline the work, collect sources, or complete the first draft section.',
      focusAreas: _extractFocusAreas(event),
    );
  }

  StudyRecommendation? _buildAssignmentRecommendation(
    CalendarEvent event,
    int daysUntil,
  ) {
    if (daysUntil > 3) return null;

    return StudyRecommendation(
      event: event,
      urgency: daysUntil <= 1
          ? StudyRecommendationUrgency.urgent
          : StudyRecommendationUrgency.soon,
      kind: StudyRecommendationKind.assignmentPrep,
      priority: daysUntil + 5,
      headline: daysUntil <= 0
          ? 'Wrap up ${event.summary} today'
          : 'Start ${event.summary} before it stacks up',
      body:
          'Clear this assignment early so it does not compete with your heavier study blocks later this week.',
      focusAreas: _extractFocusAreas(event),
    );
  }

  StudyRecommendation? _buildReviewRecommendation(
    CalendarEvent event,
    int daysUntil,
  ) {
    if (daysUntil > 2) return null;

    return StudyRecommendation(
      event: event,
      urgency: daysUntil == 0
          ? StudyRecommendationUrgency.urgent
          : StudyRecommendationUrgency.soon,
      kind: StudyRecommendationKind.review,
      priority: daysUntil + 7,
      headline: 'Prep for ${event.summary}',
      body:
          'Spend 20 to 30 minutes reviewing the related material so this event is easier to handle when it arrives.',
      focusAreas: _extractFocusAreas(event),
    );
  }

  List<String> _extractFocusAreas(CalendarEvent event) {
    final source = '${event.summary}. ${event.description}'
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
    final matches = RegExp(
      r'\b(chapter\s+\d+|unit\s+\d+|lesson\s+\d+|module\s+\d+|essay|vocabulary|equations?|concepts?|terms?|review guide|practice problems?)\b',
      caseSensitive: false,
    ).allMatches(source);

    final focusAreas = <String>[];
    for (final match in matches) {
      final value = match.group(0);
      if (value != null) {
        final normalized = _toSentenceCase(value);
        if (!focusAreas.contains(normalized)) {
          focusAreas.add(normalized);
        }
      }
    }

    if (focusAreas.isNotEmpty) {
      return focusAreas.take(3).toList();
    }

    final cleanedTitle = event.summary
        .replaceAll(
          RegExp(
            r'\b(test|exam|quiz|project|assignment|homework)\b',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'[-:()]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (cleanedTitle.isNotEmpty && cleanedTitle.length > 4) {
      return [cleanedTitle];
    }

    return const [];
  }

  Future<List<StudyRecommendation>> _refineWithAi(
    List<StudyRecommendation> recommendations,
  ) async {
    final payload = recommendations
        .map(
          (item) => {
            'uid': item.event.uid,
            'title': item.event.summary,
            'description': item.event.description,
            'date': item.event.dtStart.toIso8601String(),
            'headline': item.headline,
            'body': item.body,
            'focusAreas': item.focusAreas,
          },
        )
        .toList();

    final prompt =
        '''
You are helping a student decide what to study next based on upcoming calendar items.

Rewrite the recommendations so they are concise, practical, and specific.
Keep the advice realistic for a high school or college student.
Do not invent course details that are not implied by the title or description.

Return ONLY valid JSON in this shape:
{"recommendations":[{"uid":"event id","headline":"short title","body":"1-2 sentence study advice","focusAreas":["optional","focus"]}]}

Recommendations:
${jsonEncode(payload)}
''';

    final response = await _aiModel.generateContent([Content.text(prompt)]);
    final text = response.text;
    if (text == null || text.isEmpty) {
      return const [];
    }

    final decoded =
        jsonDecode(_cleanJsonResponse(text)) as Map<String, dynamic>;
    final items = (decoded['recommendations'] as List<dynamic>? ?? const []);
    final byUid = {for (final item in recommendations) item.event.uid: item};
    final refined = <StudyRecommendation>[];

    for (final item in items) {
      if (item is! Map<String, dynamic>) continue;
      final uid = item['uid'] as String?;
      if (uid == null) continue;
      final base = byUid[uid];
      if (base == null) continue;

      refined.add(
        StudyRecommendation(
          event: base.event,
          urgency: base.urgency,
          kind: base.kind,
          priority: base.priority,
          generatedByAi: true,
          headline: (item['headline'] as String?)?.trim().isNotEmpty == true
              ? (item['headline'] as String).trim()
              : base.headline,
          body: (item['body'] as String?)?.trim().isNotEmpty == true
              ? (item['body'] as String).trim()
              : base.body,
          focusAreas: _aiFocusAreas(item, base),
        ),
      );
    }

    if (refined.isEmpty) {
      return const [];
    }

    refined.sort((a, b) => a.priority.compareTo(b.priority));
    return refined;
  }

  String _toSentenceCase(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1).toLowerCase();
  }

  List<String> _aiFocusAreas(
    Map<String, dynamic> item,
    StudyRecommendation base,
  ) {
    final values = ((item['focusAreas'] as List<dynamic>?) ?? const [])
        .whereType<String>()
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .take(3)
        .toList();
    return values.isEmpty ? base.focusAreas : values;
  }

  String _cleanJsonResponse(String value) {
    return value.replaceAll('```json', '').replaceAll('```', '').trim();
  }
}
