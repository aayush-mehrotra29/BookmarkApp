import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:bookmark/theme/color_scheme.dart';
import 'package:bookmark/models/calendar_event_model.dart';
import 'package:bookmark/services/calendar_service.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

enum _ViewMode { month, week, agenda }

enum _EventSortMode { date, academy }

class _CalendarScreenState extends State<CalendarScreen> {
  final CalendarService _service = CalendarService();

  _ViewMode _viewMode = _ViewMode.week;
  List<CalendarEvent> _events = [];
  bool _isLoading = true;
  bool _isConnected = false;
  String? _errorMessage;
  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDate = DateTime.now();
  DateTime _weekStart = _getWeekStart(DateTime.now());
  String? _searchQuery;
  _EventSortMode _sortMode = _EventSortMode.date;

  static DateTime _getWeekStart(DateTime date) {
    final weekday = date.weekday % 7; // Sun=0
    return DateTime(date.year, date.month, date.day - weekday);
  }

  @override
  void initState() {
    super.initState();
    _loadCalendar();
  }

  Future<void> _loadCalendar() async {
    setState(() => _isLoading = true);
    try {
      final url = await _service.getSavedUrl();
      if (url != null && url.isNotEmpty) {
        final events = await _service.fetchEvents(url);
        if (mounted) {
          setState(() {
            _events = events;
            _isConnected = true;
            _isLoading = false;
            _errorMessage = null;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isConnected = false;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isConnected = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  List<CalendarEvent> _eventsForDate(DateTime date) {
    return _sortEvents(
      _events.where((e) {
        return e.dtStart.year == date.year &&
            e.dtStart.month == date.month &&
            e.dtStart.day == date.day;
      }),
    );
  }

  List<CalendarEvent> get _filteredEvents {
    if (_searchQuery == null || _searchQuery!.isEmpty) return _events;
    final q = _searchQuery!.toLowerCase();
    return _sortEvents(
      _events.where(
        (e) =>
            e.summary.toLowerCase().contains(q) ||
            e.description.toLowerCase().contains(q),
      ),
    );
  }

  List<CalendarEvent> get _upcomingEvents {
    final now = DateTime.now();
    return _sortEvents(
      _events
          .where(
            (e) => e.dtStart.isAfter(now.subtract(const Duration(hours: 1))),
          )
          .take(6),
    );
  }

  List<CalendarEvent> _sortEvents(Iterable<CalendarEvent> source) {
    final events = source.toList();
    if (_sortMode == _EventSortMode.academy) {
      events.sort((a, b) {
        final byAcademy = a.academyLabel.toLowerCase().compareTo(
          b.academyLabel.toLowerCase(),
        );
        if (byAcademy != 0) return byAcademy;
        return a.dtStart.compareTo(b.dtStart);
      });
      return events;
    }
    events.sort((a, b) => a.dtStart.compareTo(b.dtStart));
    return events;
  }

  int get _thisWeekCount {
    final now = DateTime.now();
    final weekEnd = _getWeekStart(now).add(const Duration(days: 7));
    return _events
        .where((e) => e.dtStart.isAfter(now) && e.dtStart.isBefore(weekEnd))
        .length;
  }

  int get _nextTwoWeeksCount {
    final now = DateTime.now();
    final twoWeeksLater = now.add(const Duration(days: 14));
    return _events
        .where(
          (e) => e.dtStart.isAfter(now) && e.dtStart.isBefore(twoWeeksLater),
        )
        .length;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Center(
          child: CircularProgressIndicator(
            color: colorScheme.primary,
            strokeWidth: 2,
          ),
        ),
      );
    }

    if (!_isConnected) {
      return _buildEmptyState(theme, colorScheme);
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Row(
        children: [
          // Main calendar area
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildToolbar(theme, colorScheme),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
                    child: _viewMode == _ViewMode.month
                        ? _buildMonthView(theme, colorScheme)
                        : _viewMode == _ViewMode.week
                        ? _buildWeekView(theme, colorScheme)
                        : _buildAgendaView(theme, colorScheme),
                  ),
                ),
              ],
            ),
          ),
          // Right sidebar
          _buildSidebar(theme, colorScheme),
        ],
      ),
    );
  }

  // ─── Empty State ───

  Widget _buildEmptyState(ThemeData theme, ColorScheme colorScheme) {
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HugeIcon(
              icon: HugeIcons.strokeRoundedCalendar01,
              color: colorScheme.onSurface.withAlpha(40),
              size: 56,
            ),
            const SizedBox(height: 20),
            Text(
              'No calendar configured',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface.withAlpha(180),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: 320,
              child: Text(
                'Connect your Schoology calendar feed in Settings to view your assignments and due dates here.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurface.withAlpha(102),
                  height: 1.6,
                ),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: 320,
                child: Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.error,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            InkWell(
              onTap: _loadCalendar,
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withAlpha(26),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Refresh',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Toolbar ───

  Widget _buildToolbar(ThemeData theme, ColorScheme colorScheme) {
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title row
          Row(
            children: [
              Text(
                'Calendar',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.5,
                ),
              ),
              const Spacer(),
              // Search
              SizedBox(
                width: 200,
                height: 34,
                child: TextField(
                  style: theme.textTheme.bodySmall,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Search events...',
                    hintStyle: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface.withAlpha(102),
                    ),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.only(left: 10, right: 6),
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedSearch01,
                        color: colorScheme.onSurface.withAlpha(102),
                        size: 16,
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 0,
                      minHeight: 0,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 0,
                    ),
                    filled: true,
                    fillColor: isDark ? darkSurface : lightSurface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: colorScheme.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _toolbarIconButton(
                icon: HugeIcons.strokeRoundedRefresh,
                tooltip: 'Refresh',
                onTap: _loadCalendar,
                colorScheme: colorScheme,
                isDark: isDark,
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Navigation row
          Row(
            children: [
              // View toggle
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: isDark ? darkSurface : lightSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _viewToggleChip('Week', _ViewMode.week, theme, isDark),
                    _viewToggleChip('Month', _ViewMode.month, theme, isDark),
                    _viewToggleChip('Agenda', _ViewMode.agenda, theme, isDark),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              // Date nav
              _toolbarIconButton(
                icon: HugeIcons.strokeRoundedArrowLeft01,
                tooltip: 'Previous',
                onTap: _navigateBack,
                colorScheme: colorScheme,
                isDark: isDark,
              ),
              const SizedBox(width: 4),
              _toolbarIconButton(
                icon: HugeIcons.strokeRoundedArrowRight01,
                tooltip: 'Next',
                onTap: _navigateForward,
                colorScheme: colorScheme,
                isDark: isDark,
              ),
              const SizedBox(width: 12),
              Text(
                _currentLabel(),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 12),
              PopupMenuButton<_EventSortMode>(
                initialValue: _sortMode,
                tooltip: 'Sort events',
                onSelected: (mode) => setState(() => _sortMode = mode),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isDark ? darkBorder : lightBorder,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedFilterHorizontal,
                        size: 14,
                        color: colorScheme.onSurface.withAlpha(150),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _sortMode == _EventSortMode.date
                            ? 'Sort: Date'
                            : 'Sort: Academy',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: _EventSortMode.date,
                    child: Text('Sort by date'),
                  ),
                  PopupMenuItem(
                    value: _EventSortMode.academy,
                    child: Text('Sort by academy'),
                  ),
                ],
              ),
              const Spacer(),
              InkWell(
                onTap: () {
                  final now = DateTime.now();
                  setState(() {
                    _selectedDate = now;
                    _currentMonth = DateTime(now.year, now.month);
                    _weekStart = _getWeekStart(now);
                  });
                },
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isDark ? darkBorder : lightBorder,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Today',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _toolbarIconButton({
    required dynamic icon,
    required String tooltip,
    required VoidCallback onTap,
    required ColorScheme colorScheme,
    required bool isDark,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(6)),
          child: Center(
            child: HugeIcon(
              icon: icon,
              color: colorScheme.onSurface.withAlpha(153),
              size: 18,
            ),
          ),
        ),
      ),
    );
  }

  Widget _viewToggleChip(
    String label,
    _ViewMode mode,
    ThemeData theme,
    bool isDark,
  ) {
    final isSelected = _viewMode == mode;
    return GestureDetector(
      onTap: () => setState(() => _viewMode = mode),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? darkSurfaceElevated : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withAlpha(isDark ? 40 : 12),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
            color: isSelected
                ? theme.colorScheme.onSurface
                : theme.colorScheme.onSurface.withAlpha(120),
          ),
        ),
      ),
    );
  }

  void _navigateBack() {
    setState(() {
      if (_viewMode == _ViewMode.month) {
        _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
      } else if (_viewMode == _ViewMode.week) {
        _weekStart = _weekStart.subtract(const Duration(days: 7));
        _currentMonth = DateTime(_weekStart.year, _weekStart.month);
      } else {
        _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
      }
    });
  }

  void _navigateForward() {
    setState(() {
      if (_viewMode == _ViewMode.month) {
        _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
      } else if (_viewMode == _ViewMode.week) {
        _weekStart = _weekStart.add(const Duration(days: 7));
        _currentMonth = DateTime(_weekStart.year, _weekStart.month);
      } else {
        _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
      }
    });
  }

  String _currentLabel() {
    if (_viewMode == _ViewMode.week) {
      final end = _weekStart.add(const Duration(days: 6));
      if (_weekStart.month == end.month) {
        return '${_monthName(_weekStart.month)} ${_weekStart.day}–${end.day}, ${_weekStart.year}';
      }
      return '${_monthNameShort(_weekStart.month)} ${_weekStart.day} – ${_monthNameShort(end.month)} ${end.day}, ${end.year}';
    }
    return '${_monthName(_currentMonth.month)} ${_currentMonth.year}';
  }

  // ─── Right Sidebar ───

  Widget _buildSidebar(ThemeData theme, ColorScheme colorScheme) {
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? darkBorder : lightBorder;

    return Container(
      width: 280,
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: borderColor, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Mini month calendar
          _buildMiniCalendar(theme, colorScheme),
          Divider(height: 1, color: borderColor),
          // Stats
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                _buildStatPill(
                  label: 'This week',
                  count: _thisWeekCount,
                  color: colorScheme.primary,
                  theme: theme,
                  isDark: isDark,
                ),
                const SizedBox(width: 8),
                _buildStatPill(
                  label: 'Next 14 days',
                  count: _nextTwoWeeksCount,
                  color: colorScheme.primary,
                  theme: theme,
                  isDark: isDark,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: borderColor),
          // Upcoming events
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Upcoming',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurface.withAlpha(153),
                      fontSize: 11,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: _upcomingEvents.isEmpty
                        ? Center(
                            child: Text(
                              'No upcoming events',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurface.withAlpha(80),
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: _upcomingEvents.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 4),
                            itemBuilder: (_, i) => _buildSidebarEvent(
                              _upcomingEvents[i],
                              theme,
                              colorScheme,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatPill({
    required String label,
    required int count,
    required Color color,
    required ThemeData theme,
    required bool isDark,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: color.withAlpha(isDark ? 20 : 15),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$count',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: color.withAlpha(180),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarEvent(
    CalendarEvent event,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final accentColor = event.isToday
        ? colorScheme.primary
        : colorScheme.onSurface.withAlpha(60);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: accentColor, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            event.summary,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            '${_relativeDayLabel(event.dtStart)} ${event.isAllDay ? '' : _formatTime(event.dtStart)}'
                .trim(),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurface.withAlpha(102),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Mini Calendar (sidebar) ───

  Widget _buildMiniCalendar(ThemeData theme, ColorScheme colorScheme) {
    final now = DateTime.now();
    final year = _currentMonth.year;
    final month = _currentMonth.month;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final startWeekday = DateTime(year, month, 1).weekday % 7;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Column(
        children: [
          // Month header
          Row(
            children: [
              InkWell(
                onTap: () => setState(() {
                  _currentMonth = DateTime(year, month - 1);
                }),
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowLeft01,
                  color: colorScheme.onSurface.withAlpha(120),
                  size: 16,
                ),
              ),
              const Spacer(),
              Text(
                '${_monthNameShort(month)} $year',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: () => setState(() {
                  _currentMonth = DateTime(year, month + 1);
                }),
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowRight01,
                  color: colorScheme.onSurface.withAlpha(120),
                  size: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Weekday headers
          Row(
            children: ['S', 'M', 'T', 'W', 'T', 'F', 'S']
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface.withAlpha(80),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 4),
          // Date grid
          ...List.generate(6, (week) {
            return SizedBox(
              height: 28,
              child: Row(
                children: List.generate(7, (dow) {
                  final dayIndex = week * 7 + dow - startWeekday + 1;
                  if (dayIndex < 1 || dayIndex > daysInMonth) {
                    return const Expanded(child: SizedBox());
                  }
                  final date = DateTime(year, month, dayIndex);
                  final isToday =
                      date.year == now.year &&
                      date.month == now.month &&
                      date.day == now.day;
                  final isSelected =
                      date.year == _selectedDate.year &&
                      date.month == _selectedDate.month &&
                      date.day == _selectedDate.day;
                  final hasEvents = _eventsForDate(date).isNotEmpty;

                  return Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedDate = date;
                          _weekStart = _getWeekStart(date);
                        });
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colorScheme.primary
                              : isToday
                              ? colorScheme.primary.withAlpha(20)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Center(
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Text(
                                '$dayIndex',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 12,
                                  color: isSelected
                                      ? Colors.white
                                      : colorScheme.onSurface,
                                  fontWeight: isToday || isSelected
                                      ? FontWeight.w500
                                      : FontWeight.w400,
                                ),
                              ),
                              if (hasEvents && !isSelected)
                                Positioned(
                                  bottom: 1,
                                  child: Container(
                                    width: 3,
                                    height: 3,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ─── Week View ───

  Widget _buildWeekView(ThemeData theme, ColorScheme colorScheme) {
    final isDark = theme.brightness == Brightness.dark;
    final now = DateTime.now();
    final days = List.generate(7, (i) => _weekStart.add(Duration(days: i)));
    final borderColor = isDark ? darkBorder : lightBorder;

    return Column(
      children: [
        // Day headers
        Row(
          children: days.map((date) {
            final isToday =
                date.year == now.year &&
                date.month == now.month &&
                date.day == now.day;
            final isSelected =
                date.year == _selectedDate.year &&
                date.month == _selectedDate.month &&
                date.day == _selectedDate.day;

            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedDate = date),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: borderColor, width: 1),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _weekdayShort(date.weekday),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface.withAlpha(102),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colorScheme.primary
                              : isToday
                              ? colorScheme.primary.withAlpha(20)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            '${date.day}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isSelected
                                  ? Colors.white
                                  : isToday
                                  ? colorScheme.primary
                                  : colorScheme.onSurface,
                              fontWeight: isToday || isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        // Event grid
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: days.map((date) {
            final dayEvents = _searchQuery != null && _searchQuery!.isNotEmpty
                ? _filteredEvents
                      .where(
                        (e) =>
                            e.dtStart.year == date.year &&
                            e.dtStart.month == date.month &&
                            e.dtStart.day == date.day,
                      )
                      .toList()
                : _eventsForDate(date);

            return Expanded(
              child: Container(
                constraints: const BoxConstraints(minHeight: 400),
                decoration: BoxDecoration(
                  border: Border(
                    right: BorderSide(
                      color: borderColor.withAlpha(60),
                      width: 1,
                    ),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Column(
                  children: dayEvents
                      .map(
                        (e) =>
                            _buildWeekEventChip(e, theme, colorScheme, isDark),
                      )
                      .toList(),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildWeekEventChip(
    CalendarEvent event,
    ThemeData theme,
    ColorScheme colorScheme,
    bool isDark,
  ) {
    final chipColor = event.isToday
        ? colorScheme.primary
        : event.isUpcoming
        ? colorScheme.primary
        : colorScheme.onSurface.withAlpha(80);

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(
          color: chipColor.withAlpha(isDark ? 25 : 18),
          borderRadius: BorderRadius.circular(4),
          border: Border(left: BorderSide(color: chipColor, width: 2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!event.isAllDay)
              Text(
                _formatTime(event.dtStart),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 10,
                  color: chipColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            Text(
              event.summary,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // ─── Month View ───

  Widget _buildMonthView(ThemeData theme, ColorScheme colorScheme) {
    final isDark = theme.brightness == Brightness.dark;
    final year = _currentMonth.year;
    final month = _currentMonth.month;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final startWeekday = DateTime(year, month, 1).weekday % 7;
    final now = DateTime.now();
    final borderColor = isDark ? darkBorder : lightBorder;

    return Column(
      children: [
        // Weekday headers
        Row(
          children: ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
              .map(
                (d) => Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: borderColor, width: 1),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        d,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface.withAlpha(102),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        // Weeks
        ...List.generate(6, (week) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(7, (dow) {
              final dayIndex = week * 7 + dow - startWeekday + 1;
              final isValid = dayIndex >= 1 && dayIndex <= daysInMonth;
              final date = isValid ? DateTime(year, month, dayIndex) : null;
              final isToday =
                  date != null &&
                  date.year == now.year &&
                  date.month == now.month &&
                  date.day == now.day;
              final dayEvents = date != null
                  ? _eventsForDate(date)
                  : <CalendarEvent>[];

              return Expanded(
                child: GestureDetector(
                  onTap: date != null
                      ? () => setState(() => _selectedDate = date)
                      : null,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 90),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: borderColor.withAlpha(60),
                          width: 1,
                        ),
                        right: BorderSide(
                          color: borderColor.withAlpha(60),
                          width: 1,
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isValid)
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: isToday
                                  ? colorScheme.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Center(
                              child: Text(
                                '$dayIndex',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 12,
                                  color: isToday
                                      ? Colors.white
                                      : colorScheme.onSurface.withAlpha(
                                          isValid ? 255 : 60,
                                        ),
                                  fontWeight: isToday
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                        ...dayEvents.take(3).map((e) {
                          final chipColor = e.isToday
                              ? colorScheme.primary
                              : colorScheme.primary.withAlpha(170);
                          return Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: chipColor.withAlpha(isDark ? 30 : 20),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                e.isAllDay
                                    ? e.summary
                                    : '${_formatTime(e.dtStart)} ${e.summary}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: chipColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          );
                        }),
                        if (dayEvents.length > 3)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              '+${dayEvents.length - 3} more',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 10,
                                color: colorScheme.onSurface.withAlpha(102),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          );
        }),
      ],
    );
  }

  // ─── Agenda View ───

  Widget _buildAgendaView(ThemeData theme, ColorScheme colorScheme) {
    final isDark = theme.brightness == Brightness.dark;
    final events = _searchQuery != null && _searchQuery!.isNotEmpty
        ? _filteredEvents
        : _events;

    if (events.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Center(
          child: Text(
            'No events found',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface.withAlpha(102),
            ),
          ),
        ),
      );
    }

    if (_sortMode == _EventSortMode.academy) {
      return _buildAgendaByAcademy(events, theme, colorScheme, isDark);
    }

    // Group by date
    final grouped = <DateTime, List<CalendarEvent>>{};
    for (final event in events) {
      final key = DateTime(
        event.dtStart.year,
        event.dtStart.month,
        event.dtStart.day,
      );
      grouped.putIfAbsent(key, () => []).add(event);
    }
    final sortedDates = grouped.keys.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: sortedDates.map((date) {
        final dayEvents = grouped[date]!;
        final borderColor = isDark ? darkBorder : lightBorder;

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date header
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: borderColor, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      _relativeDateLabel(date),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${dayEvents.length} event${dayEvents.length == 1 ? '' : 's'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface.withAlpha(102),
                      ),
                    ),
                  ],
                ),
              ),
              // Events
              ...dayEvents.map(
                (e) => _buildAgendaItem(e, theme, colorScheme, isDark),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAgendaByAcademy(
    List<CalendarEvent> events,
    ThemeData theme,
    ColorScheme colorScheme,
    bool isDark,
  ) {
    final grouped = <String, List<CalendarEvent>>{};
    for (final event in events) {
      grouped.putIfAbsent(event.academyLabel, () => []).add(event);
    }

    final academyNames = grouped.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: academyNames.map((academy) {
        final academyEvents = _sortEvents(grouped[academy]!);
        final borderColor = isDark ? darkBorder : lightBorder;

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: borderColor, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      academy,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${academyEvents.length} event${academyEvents.length == 1 ? '' : 's'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface.withAlpha(102),
                      ),
                    ),
                  ],
                ),
              ),
              ...academyEvents.map(
                (event) => _buildAgendaItem(event, theme, colorScheme, isDark),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAgendaItem(
    CalendarEvent event,
    ThemeData theme,
    ColorScheme colorScheme,
    bool isDark,
  ) {
    final accentColor = event.isToday
        ? colorScheme.primary
        : event.isUpcoming
        ? colorScheme.primary.withAlpha(180)
        : colorScheme.onSurface.withAlpha(60);

    final descriptionTrimmed = event.description.trim();
    final showDescription =
        descriptionTrimmed.isNotEmpty &&
        descriptionTrimmed.toLowerCase() != event.summary.toLowerCase();

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? darkSurface : colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border(left: BorderSide(color: accentColor, width: 3)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Time column
            SizedBox(
              width: 70,
              child: Text(
                event.isAllDay ? 'All day' : _formatTime(event.dtStart),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: accentColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.summary,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (showDescription) ...[
                    const SizedBox(height: 4),
                    Text(
                      descriptionTrimmed,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface.withAlpha(102),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (event.location != null && event.location!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        HugeIcon(
                          icon: HugeIcons.strokeRoundedLocation01,
                          color: colorScheme.onSurface.withAlpha(80),
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            event.location!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurface.withAlpha(102),
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Helpers ───

  String _monthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month - 1];
  }

  String _monthNameShort(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  String _weekdayShort(int weekday) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[weekday - 1];
  }

  String _relativeDayLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    return '${_monthNameShort(date.month)} ${date.day}';
  }

  String _relativeDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;

    if (diff == 0) return 'Today — ${_monthNameShort(date.month)} ${date.day}';
    if (diff == 1) {
      return 'Tomorrow — ${_monthNameShort(date.month)} ${date.day}';
    }
    if (diff == -1) {
      return 'Yesterday — ${_monthNameShort(date.month)} ${date.day}';
    }
    if (diff > 1 && diff < 7) {
      final names = [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ];
      return '${names[date.weekday - 1]} — ${_monthNameShort(date.month)} ${date.day}';
    }
    return '${_monthName(date.month)} ${date.day}, ${date.year}';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour < 12 ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }
}
