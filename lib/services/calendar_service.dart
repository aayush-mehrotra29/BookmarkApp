import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:bookmark/models/calendar_event_model.dart';

class CalendarFetchException implements Exception {
  final String message;
  CalendarFetchException(this.message);
  @override
  String toString() => message;
}

class CalendarParseException implements Exception {
  final String message;
  CalendarParseException(this.message);
  @override
  String toString() => message;
}

class CalendarService {
  final _firestore = FirebaseFirestore.instance;
  static final Map<String, _CacheEntry> _cacheByUrl = {};
  static final Map<String, Future<List<CalendarEvent>>> _inFlightByUrl = {};
  static const Duration _cacheTtl = Duration(minutes: 5);

  // URL persistence via Firestore (syncs across devices, persists forever)

  Future<void> saveUrl(String url) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await _firestore.collection('users').doc(uid).set({
      'calendarUrl': url,
    }, SetOptions(merge: true));
  }

  Future<String?> getSavedUrl() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    final doc = await _firestore.collection('users').doc(uid).get();
    final data = doc.data();
    return data?['calendarUrl'] as String?;
  }

  Future<void> clearUrl() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await _firestore.collection('users').doc(uid).update({
      'calendarUrl': FieldValue.delete(),
    });
  }

  // Fetch and parse

  Future<List<CalendarEvent>> fetchEvents(String icsUrl) async {
    final url = _normalizeUrl(icsUrl.trim());

    if (!url.startsWith('https://') && !url.startsWith('http://')) {
      throw CalendarFetchException('Please enter a valid calendar URL.');
    }

    final cached = _cacheByUrl[url];
    final now = DateTime.now();
    if (cached != null && now.difference(cached.fetchedAt) <= _cacheTtl) {
      return cached.events;
    }

    final inFlight = _inFlightByUrl[url];
    if (inFlight != null) {
      return inFlight;
    }

    final future = _fetchAndParse(url);
    _inFlightByUrl[url] = future;

    try {
      final events = await future;
      _cacheByUrl[url] = _CacheEntry(events: events, fetchedAt: now);
      return events;
    } finally {
      _inFlightByUrl.remove(url);
    }
  }

  Future<List<CalendarEvent>> _fetchAndParse(String url) async {
    final http.Response response;
    try {
      response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw CalendarFetchException(
        'Could not connect to the calendar. Check your internet connection and try again.',
      );
    }

    if (response.statusCode != 200) {
      throw CalendarFetchException(
        'Failed to load calendar (status ${response.statusCode}). Check the URL and try again.',
      );
    }

    final events = _parseIcs(response.body);
    events.sort((a, b) => a.dtStart.compareTo(b.dtStart));
    return events;
  }

  String _normalizeUrl(String url) {
    var normalized = url;
    if (normalized.startsWith('webcal://')) {
      normalized = normalized.replaceFirst('webcal://', 'https://');
    }
    if (kIsWeb) {
      normalized =
          'https://us-central1-bookmark-bca.cloudfunctions.net/fetchCalendar?url=${Uri.encodeComponent(normalized)}';
    }
    return normalized;
  }

  List<CalendarEvent> _parseIcs(String raw) {
    final unfolded = raw.replaceAll(RegExp(r'\r?\n[ \t]'), '');
    final lines = unfolded.split(RegExp(r'\r?\n'));

    final events = <CalendarEvent>[];
    bool inEvent = false;
    Map<String, String> props = {};

    for (final line in lines) {
      if (line.trim() == 'BEGIN:VEVENT') {
        inEvent = true;
        props = {};
        continue;
      }
      if (line.trim() == 'END:VEVENT') {
        inEvent = false;
        final event = _buildEvent(props);
        if (event != null) events.add(event);
        continue;
      }
      if (inEvent) {
        final colonIdx = line.indexOf(':');
        if (colonIdx == -1) continue;
        final key = line.substring(0, colonIdx).trim();
        final value = line.substring(colonIdx + 1).trim();
        final baseKey = key.contains(';')
            ? key.substring(0, key.indexOf(';'))
            : key;
        props[baseKey] = value;
        if (baseKey != key) {
          props['${baseKey}_PARAMS'] = key.substring(key.indexOf(';') + 1);
        }
      }
    }

    return events;
  }

  CalendarEvent? _buildEvent(Map<String, String> props) {
    final uid = props['UID'] ?? '';
    final summary = _unescapeIcs(props['SUMMARY'] ?? '');
    if (summary.isEmpty) return null;

    final dtStartStr = props['DTSTART'];
    if (dtStartStr == null) return null;

    final dtStart = _parseIcsDate(dtStartStr, props['DTSTART_PARAMS']);
    if (dtStart == null) return null;

    final dtEnd = props['DTEND'] != null
        ? _parseIcsDate(props['DTEND']!, props['DTEND_PARAMS'])
        : null;

    return CalendarEvent(
      uid: uid,
      summary: summary,
      description: _unescapeIcs(props['DESCRIPTION'] ?? ''),
      dtStart: dtStart,
      dtEnd: dtEnd,
      location: props['LOCATION'] != null
          ? _unescapeIcs(props['LOCATION']!)
          : null,
    );
  }

  DateTime? _parseIcsDate(String value, String? params) {
    try {
      final normalized = value.replaceAll('-', '').replaceAll(':', '');
      final isDateOnly =
          normalized.length == 8 ||
          (params?.toUpperCase().contains('VALUE=DATE') ?? false);
      final isUtc = normalized.endsWith('Z');
      final clean = normalized.replaceAll('Z', '');

      if (isDateOnly && clean.length >= 8) {
        return DateTime(
          int.parse(clean.substring(0, 4)),
          int.parse(clean.substring(4, 6)),
          int.parse(clean.substring(6, 8)),
        );
      }

      if (clean.length >= 15) {
        final dateStr = clean.replaceAll('T', '');
        final year = int.parse(dateStr.substring(0, 4));
        final month = int.parse(dateStr.substring(4, 6));
        final day = int.parse(dateStr.substring(6, 8));
        final hour = int.parse(dateStr.substring(8, 10));
        final minute = int.parse(dateStr.substring(10, 12));
        final second = int.parse(dateStr.substring(12, 14));

        if (isUtc) {
          return DateTime.utc(year, month, day, hour, minute, second).toLocal();
        }
        return DateTime(year, month, day, hour, minute, second);
      }

      return null;
    } catch (_) {
      return null;
    }
  }

  String _unescapeIcs(String text) {
    return text
        .replaceAll('\\n', '\n')
        .replaceAll('\\N', '\n')
        .replaceAll('\\,', ',')
        .replaceAll('\\;', ';')
        .replaceAll('\\\\', '\\');
  }
}

class _CacheEntry {
  final List<CalendarEvent> events;
  final DateTime fetchedAt;

  _CacheEntry({required this.events, required this.fetchedAt});
}
