class CalendarEvent {
  final String uid;
  final String summary;
  final String description;
  final DateTime dtStart;
  final DateTime? dtEnd;
  final String? location;

  CalendarEvent({
    required this.uid,
    required this.summary,
    this.description = '',
    required this.dtStart,
    this.dtEnd,
    this.location,
  });

  bool get isAllDay =>
      dtStart.hour == 0 &&
      dtStart.minute == 0 &&
      dtStart.second == 0 &&
      (dtEnd == null ||
          (dtEnd!.hour == 0 && dtEnd!.minute == 0 && dtEnd!.second == 0));

  bool get isOverdue {
    final now = DateTime.now();
    final endOfDueDay = DateTime(dtStart.year, dtStart.month, dtStart.day + 1);
    final cutoff = now.subtract(const Duration(days: 7));
    return now.isAfter(endOfDueDay) && dtStart.isAfter(cutoff);
  }

  bool get isPast {
    final now = DateTime.now();
    final endOfDueDay = DateTime(dtStart.year, dtStart.month, dtStart.day + 1);
    return now.isAfter(endOfDueDay);
  }

  bool get isToday {
    final now = DateTime.now();
    return dtStart.year == now.year &&
        dtStart.month == now.month &&
        dtStart.day == now.day;
  }

  bool get isUpcoming =>
      dtStart.isAfter(DateTime.now()) &&
      dtStart.isBefore(DateTime.now().add(const Duration(days: 3)));

  bool get isTestLike {
    final text = '${summary.toLowerCase()} ${description.toLowerCase()}';
    return RegExp(
      r'\b(test|exam|quiz|midterm|final|assessment)\b',
    ).hasMatch(text);
  }

  bool get isAssignmentLike {
    final text = '${summary.toLowerCase()} ${description.toLowerCase()}';
    return RegExp(
      r'\b(assignment|homework|worksheet|submission|due|lab|project|paper|essay)\b',
    ).hasMatch(text);
  }

  String get academyLabel {
    final summaryClean = summary.trim();

    final courseMatch = RegExp(
      r'(?:course|class|academy|subject)\s*[:\-]\s*([^\n,|]+)',
      caseSensitive: false,
    ).firstMatch(description);
    if (courseMatch != null) {
      final value = courseMatch.group(1)?.trim();
      if (value != null && value.isNotEmpty) {
        return _cleanCourseName(value);
      }
    }

    if (summaryClean.contains(':')) {
      final prefix = summaryClean.split(':').first.trim();
      if (prefix.isNotEmpty && prefix.length <= 36) {
        return _cleanCourseName(prefix);
      }
    }

    if (summaryClean.contains(' - ')) {
      final prefix = summaryClean.split(' - ').first.trim();
      if (prefix.isNotEmpty && prefix.length <= 36) {
        return _cleanCourseName(prefix);
      }
    }

    return 'General';
  }

  String _cleanCourseName(String value) {
    final cleaned = value
        .replaceAll(RegExp(r'[*_~`]+'), ' ')
        .replaceAll(RegExp(r'[^\w\s&/\-]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (cleaned.isEmpty) {
      return 'General';
    }
    return cleaned;
  }
}
