import 'package:bookmark/models/calendar_event_model.dart';

enum StudyRecommendationUrgency { urgent, soon, upcoming }

enum StudyRecommendationKind { examPrep, assignmentPrep, projectWork, review }

class StudyRecommendation {
  final CalendarEvent event;
  final StudyRecommendationUrgency urgency;
  final StudyRecommendationKind kind;
  final String headline;
  final String body;
  final List<String> focusAreas;
  final int priority;
  final bool generatedByAi;

  const StudyRecommendation({
    required this.event,
    required this.urgency,
    required this.kind,
    required this.headline,
    required this.body,
    this.focusAreas = const [],
    required this.priority,
    this.generatedByAi = false,
  });

  bool get isUrgent => urgency == StudyRecommendationUrgency.urgent;
}

class StudyPlanResult {
  final bool isConnected;
  final List<CalendarEvent> events;
  final List<StudyRecommendation> recommendations;
  final String? errorMessage;

  const StudyPlanResult({
    required this.isConnected,
    this.events = const [],
    this.recommendations = const [],
    this.errorMessage,
  });
}
