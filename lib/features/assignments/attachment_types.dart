import 'dart:typed_data';

import 'package:rocis_schedule/shared/models/assignment_model.dart';

/// Largest stored attachment. A Firestore document is capped at 1 MiB, so this
/// leaves room for the metadata fields and the field overhead.
const int kMaxAttachmentBytes = 700 * 1024;

/// Thrown when a file can't be made small enough to store.
class AttachmentTooLargeException implements Exception {
  final String fileName;
  final int originalBytes;
  final int bestBytes;

  const AttachmentTooLargeException(
    this.fileName,
    this.originalBytes,
    this.bestBytes,
  );

  @override
  String toString() =>
      '$fileName is too large even after compression '
      '(${(bestBytes / 1024).round()} KB, limit '
      '${kMaxAttachmentBytes ~/ 1024} KB)';
}

/// An attachment ready to store: its metadata plus the (compressed) bytes.
class PreparedAttachment {
  final AssignmentAttachment meta;
  final Uint8List data;

  const PreparedAttachment(this.meta, this.data);
}
