import 'dart:io';

import 'package:invenman/app/core/app_exception.dart';

/// Turns any thrown error into a sentence a shop owner can act on. Raw
/// database or file-system text is never shown.
String errorText(Object error) {
  if (error is AppException) return error.message;
  if (error is FileSystemException) {
    return 'Could not read or write a file on this device. Check storage space and permissions.';
  }
  if (error is FormatException) {
    return 'Some saved data could not be read.';
  }
  return 'Something failed while saving. Try again.';
}
