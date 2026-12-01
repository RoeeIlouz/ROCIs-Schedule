import 'package:flutter/foundation.dart';

/// An event to open once the schedule is on screen.
@immutable
class PendingEventLink {
  const PendingEventLink(this.eventId, [this.day]);

  final String eventId;

  /// The session's date (for a class that meets every week), if given.
  final DateTime? day;

  @override
  bool operator ==(Object other) =>
      other is PendingEventLink && other.eventId == eventId && other.day == day;

  @override
  int get hashCode => Object.hash(eventId, day);
}

/// rocisschedule:// links from other ROCIs apps (ROCIs Tasks opens a lecture
/// with `rocisschedule://event?id=<id>&date=<yyyy-mm-dd>`).
class ScheduleDeepLink {
  ScheduleDeepLink._();

  static const scheme = 'rocisschedule';

  /// Set when a link asks for an event; ScheduleScreen opens it and clears it.
  static final pendingEvent = ValueNotifier<PendingEventLink?>(null);

  /// The app location for [uri], or null when it is not a rocisschedule://
  /// link. An event link also sets [pendingEvent].
  static String? redirect(Uri uri) {
    final event = parseEvent(uri);
    if (event != null) {
      pendingEvent.value = event;
      return '/schedule';
    }
    if (uri.scheme != scheme) return null;
    return switch (uri.host) {
      'assignments' || 'assignment' => '/assignments',
      'courses' => '/courses',
      _ => '/schedule',
    };
  }

  /// The event an event link names. Depending on the platform the router sees
  /// the whole link or only its query, so a bare "/?id=…" counts too.
  @visibleForTesting
  static PendingEventLink? parseEvent(Uri uri) {
    final isEventLink =
        (uri.scheme == scheme && uri.host == 'event') ||
        (uri.scheme.isEmpty &&
            (uri.path.isEmpty || uri.path == '/') &&
            uri.queryParameters.containsKey('id'));
    if (!isEventLink) return null;
    final id = uri.queryParameters['id']?.trim() ?? '';
    if (id.isEmpty) return null;
    final date = DateTime.tryParse(uri.queryParameters['date'] ?? '');
    return PendingEventLink(
      id,
      date == null ? null : DateTime(date.year, date.month, date.day),
    );
  }
}
