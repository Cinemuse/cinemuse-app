import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens the phone's gallery, or the computer's file window, and returns the
/// picked picture's bytes; null when the user picks none.
typedef PickPicture = Future<Uint8List?> Function();

final pickPictureProvider = Provider.autoDispose<PickPicture>(
  (ref) => _pickWithFilePicker,
);

Future<Uint8List?> _pickWithFilePicker() async {
  final result = await FilePicker.pickFiles(
    type: FileType.image,
    // A browser gives no path to read the file from.
    withData: true,
  );
  return result?.files.single.bytes;
}
