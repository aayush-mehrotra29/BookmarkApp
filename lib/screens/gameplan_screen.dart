import 'package:bookmark/components/gameplan_card.dart';
import 'package:bookmark/models/study_recommendation_model.dart';
import 'package:bookmark/services/study_planner_service.dart';
import 'package:flutter/material.dart';

class GameplanScreen extends StatefulWidget {
  const GameplanScreen({super.key});

  @override
  State<GameplanScreen> createState() => _GameplanScreenState();
}

class _GameplanScreenState extends State<GameplanScreen> {
  final StudyPlannerService _studyPlannerService = StudyPlannerService();
  late Future<StudyPlanResult> _studyPlanFuture;

  @override
  void initState() {
    super.initState();
    _studyPlanFuture = _studyPlannerService.loadStudyPlan();
  }

  void _refreshStudyPlan() {
    setState(() {
      _studyPlanFuture = _studyPlannerService.loadStudyPlan();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(48, 40, 48, 40),
        child: FutureBuilder<StudyPlanResult>(
          future: _studyPlanFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colorScheme.primary,
                ),
              );
            }

            final data = snapshot.data;
            if (data == null || !data.isConnected) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.outline.withAlpha(60)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gameplan',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      data?.errorMessage?.isNotEmpty == true
                          ? data!.errorMessage!
                          : 'Connect your Schoology calendar in Settings to view your gameplan.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface.withAlpha(130),
                      ),
                    ),
                  ],
                ),
              );
            }

            return GameplanCard(
              events: data.events,
              onRefresh: _refreshStudyPlan,
              title: 'Gameplan',
            );
          },
        ),
      ),
    );
  }
}
