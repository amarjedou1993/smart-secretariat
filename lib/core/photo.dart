import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

/// Portraits are stored as small square JPEGs inside the person's record
/// (a data: URI of about 30 KB). This works the same on Firebase and on the
/// ministry's own server, with no separate file storage to run.

/// Image provider for a stored photo (data: URI, bundled `asset:` path for
/// the demo portraits, or web address), or null.
ImageProvider? photoProvider(String? photo) {
  if (photo == null || photo.isEmpty) return null;
  if (photo.startsWith('data:')) {
    final comma = photo.indexOf(',');
    return MemoryImage(base64Decode(photo.substring(comma + 1)));
  }
  if (photo.startsWith('asset:')) return AssetImage(photo.substring(6));
  return NetworkImage(photo);
}

/// Center-crops [bytes] to a square, resizes to [size] px and encodes it as
/// a JPEG data URI. Returns null when the bytes are not a readable image.
String? portraitDataUri(Uint8List bytes, {int size = 320, int quality = 82}) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  final oriented = img.bakeOrientation(decoded);
  final side = oriented.width < oriented.height
      ? oriented.width
      : oriented.height;
  final square = img.copyCrop(
    oriented,
    x: (oriented.width - side) ~/ 2,
    y: (oriented.height - side) ~/ 2,
    width: side,
    height: side,
  );
  final small = img.copyResize(
    square,
    width: size,
    height: size,
    interpolation: img.Interpolation.average,
  );
  return 'data:image/jpeg;base64,${base64Encode(img.encodeJpg(small, quality: quality))}';
}

/// Opens the system picker for one image. Returns the portrait data URI,
/// null if cancelled, or throws [FormatException] for an unreadable file.
Future<String?> pickPortrait() async {
  final file = await FilePicker.pickFile(type: FileType.image);
  if (file == null) return null;
  final uri = portraitDataUri(await file.readAsBytes());
  if (uri == null) throw const FormatException('unreadable image');
  return uri;
}
