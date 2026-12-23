import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

/// Portraits are stored as small square JPEGs inside the person's record
/// (a data: URI of about 30 KB). This works the same on Firebase and on the
/// ministry's own server, with no separate file storage to run.

/// Reads a picture kept by the ministry's server (`/api/files/…`), which
/// only shows it to those allowed. Set while the app is on that server.
ImageProvider Function(String path)? serverPhoto;

/// Image provider for a stored photo (data: URI, bundled `asset:` path for
/// the demo portraits, the server's file, or web address), or null.
ImageProvider? photoProvider(String? photo) {
  if (photo == null || photo.isEmpty) return null;
  if (photo.startsWith('data:')) return _stored(photo);
  if (photo.startsWith('asset:')) return AssetImage(photo.substring(6));
  if (photo.startsWith('/')) return serverPhoto?.call(photo);
  return NetworkImage(photo);
}

/// The same photo must be the same object at every rebuild: a new one is
/// decoded again each time a list moves, and blinks. The oldest leave first.
final _photos = <String, MemoryImage>{};

MemoryImage _stored(String photo) {
  final known = _photos.remove(photo);
  final image =
      known ??
      MemoryImage(base64Decode(photo.substring(photo.indexOf(',') + 1)));
  _photos[photo] = image;
  if (_photos.length > 200) _photos.remove(_photos.keys.first);
  return image;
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

/// A photographed page, kept in its own proportions: at most [maxSide] px
/// on its long side, as a JPEG data URI (about 60 to 120 KB).
String? pageDataUri(Uint8List bytes, {int maxSide = 1000, int quality = 70}) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  final page = img.bakeOrientation(decoded);
  final long = page.width > page.height ? page.width : page.height;
  final small = long <= maxSide
      ? page
      : img.copyResize(
          page,
          width: page.width >= page.height ? maxSide : null,
          height: page.height > page.width ? maxSide : null,
          interpolation: img.Interpolation.average,
        );
  return 'data:image/jpeg;base64,${base64Encode(img.encodeJpg(small, quality: quality))}';
}

/// Takes a photo of a page with the camera (tablets, phones) or picks an
/// image file (web). Null if cancelled; [FormatException] if unreadable.
Future<String?> capturePage() async {
  final file = await ImagePicker().pickImage(
    source: kIsWeb ? ImageSource.gallery : ImageSource.camera,
    maxWidth: 1600,
    maxHeight: 1600,
  );
  if (file == null) return null;
  final uri = pageDataUri(await file.readAsBytes());
  if (uri == null) throw const FormatException('unreadable image');
  return uri;
}
