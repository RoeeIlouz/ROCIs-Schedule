import 'dart:typed_data';
import 'dart:ui' show TextDirection;

import 'package:rocis_schedule/shared/models/schedule_models.dart';

enum NotesPaperStyle { ruled, grid }

/// Interface for building a per-course notebook PDF without eagerly pulling
/// in `package:pdf`.
abstract class CourseNotesPdfBuilder {
  Future<Uint8List> buildPdf({
    required Course course,
    required List<ScheduleEvent> events,
    required String instructorLabel,
    required String scheduleLabel,
    required String localeCode,
    required TextDirection textDirection,
    required int pageCount,
    required NotesPaperStyle paper,
  });
}

/// Safe file and folder names for per-course notebooks.
class CourseNotesNames {
  static final _unsafeNameChars = RegExp(r'[\\/:*?"<>|\x00-\x1F]');

  static String _safeName(String name) {
    final cleaned = name.replaceAll(_unsafeNameChars, '_').trim();
    return cleaned.isEmpty ? 'notes' : cleaned;
  }

  /// A file name safe on every share target, e.g. "Calculus 2.pdf".
  static String fileNameFor(Course course) => '${_safeName(course.name)}.pdf';

  /// The per-course folder name used in the notes folder, e.g. "Calculus 2".
  static String folderNameFor(Course course) => _safeName(course.name);
}
