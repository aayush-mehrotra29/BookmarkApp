import 'package:bookmark/models/calendar_event_model.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

enum GameplanSortMode { priority, academy }

class GameplanCard extends StatefulWidget {
  final List<CalendarEvent> events;
  final VoidCallback? onRefresh;
  final String title;

  const GameplanCard({
    super.key,
    required this.events,
    this.onRefresh,
    this.title = "Today's Gameplan",
  });

  @override
  State<GameplanCard> createState() => _GameplanCardState();
}

class _GameplanCardState extends State<GameplanCard> {
  GameplanSortMode _sortMode = GameplanSortMode.priority;
  String _academyFilter = 'All courses';
  final Set<String> _checkedTaskIds = <String>{};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final academies = _academyOptions(widget.events);
    final sections = _buildSections(widget.events);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? colorScheme.surface : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outline.withAlpha(60)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (widget.onRefresh != null)
                IconButton(
                  onPressed: widget.onRefresh,
                  tooltip: 'Refresh',
                  visualDensity: VisualDensity.compact,
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedRefresh,
                    size: 18,
                    color: colorScheme.onSurface.withAlpha(140),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              PopupMenuButton<GameplanSortMode>(
                initialValue: _sortMode,
                onSelected: (mode) => setState(() => _sortMode = mode),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: colorScheme.outline.withAlpha(90),
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _sortMode == GameplanSortMode.priority
                        ? 'Sort: Priority'
                        : 'Sort: Course',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: GameplanSortMode.priority,
                    child: Text('Priority'),
                  ),
                  PopupMenuItem(
                    value: GameplanSortMode.academy,
                    child: Text('Course'),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                initialValue: _academyFilter,
                onSelected: (value) => setState(() => _academyFilter = value),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: colorScheme.outline.withAlpha(90),
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _academyFilter,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                itemBuilder: (context) => academies
                    .map(
                      (academy) => PopupMenuItem<String>(
                        value: academy,
                        child: Text(academy),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: sections.isEmpty
                ? Center(
                    child: Text(
                      'No urgent work for today.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface.withAlpha(110),
                      ),
                    ),
                  )
                : ListView(children: sections),
          ),
        ],
      ),
    );
  }

  List<String> _academyOptions(List<CalendarEvent> events) {
    final values = events.map((event) => event.academyLabel).toSet().toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return ['All courses', ...values];
  }

  List<Widget> _buildSections(List<CalendarEvent> events) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final filtered = _academyFilter == 'All courses'
        ? events
        : events
              .where((event) => event.academyLabel == _academyFilter)
              .toList();

    final dueToday = filtered.where((event) {
      final date = DateTime(
        event.dtStart.year,
        event.dtStart.month,
        event.dtStart.day,
      );
      return date == today && event.isAssignmentLike;
    }).toList();

    final testsLater = filtered.where((event) {
      final date = DateTime(
        event.dtStart.year,
        event.dtStart.month,
        event.dtStart.day,
      );
      return date.isAfter(today) && event.isTestLike;
    }).toList();

    final assignmentsLater = filtered.where((event) {
      final date = DateTime(
        event.dtStart.year,
        event.dtStart.month,
        event.dtStart.day,
      );
      return date.isAfter(today) && event.isAssignmentLike;
    }).toList();

    void sortByMode(List<CalendarEvent> source, {required bool reverseTime}) {
      if (_sortMode == GameplanSortMode.academy) {
        source.sort((a, b) {
          final byAcademy = a.academyLabel.toLowerCase().compareTo(
            b.academyLabel.toLowerCase(),
          );
          if (byAcademy != 0) return byAcademy;
          return a.dtStart.compareTo(b.dtStart);
        });
        return;
      }
      source.sort((a, b) {
        final compare = a.dtStart.compareTo(b.dtStart);
        return reverseTime ? -compare : compare;
      });
    }

    sortByMode(dueToday, reverseTime: true);
    sortByMode(testsLater, reverseTime: false);
    sortByMode(assignmentsLater, reverseTime: false);

    final widgets = <Widget>[];
    widgets.addAll(_sectionWidgets('Due Today', dueToday, action: 'Finish'));
    widgets.addAll(
      _sectionWidgets(
        'Tests To Study For',
        testsLater.take(8).toList(),
        action: 'Study',
      ),
    );
    widgets.addAll(
      _sectionWidgets(
        'Assignments To Start',
        assignmentsLater.take(8).toList(),
        action: 'Start',
      ),
    );

    return widgets;
  }

  List<Widget> _sectionWidgets(
    String title,
    List<CalendarEvent> events, {
    required String action,
  }) {
    if (events.isEmpty) return const [];
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final output = <Widget>[
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          title,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurface.withAlpha(130),
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
    ];

    for (final event in events) {
      final taskId =
          '${action}_${event.uid}_${event.dtStart.toIso8601String()}';
      final isChecked = _checkedTaskIds.contains(taskId);
      output.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: isChecked,
                visualDensity: VisualDensity.compact,
                onChanged: (value) {
                  setState(() {
                    if (value == true) {
                      _checkedTaskIds.add(taskId);
                    } else {
                      _checkedTaskIds.remove(taskId);
                    }
                  });
                },
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(
                    '$action ${event.summary} [${event.academyLabel}] (${_timingLabel(event)})',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurface.withAlpha(170),
                      height: 1.35,
                      decoration: isChecked
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    output.add(const SizedBox(height: 6));
    return output;
  }

  String _timingLabel(CalendarEvent event) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(
      event.dtStart.year,
      event.dtStart.month,
      event.dtStart.day,
    );
    final days = date.difference(today).inDays;
    if (days == 0) {
      if (event.isAllDay) return 'due today';
      return 'due at ${_formatTime(event.dtStart)}';
    }
    if (days == 1) return 'tomorrow';
    return 'in $days days';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final suffix = date.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $suffix';
  }
}
