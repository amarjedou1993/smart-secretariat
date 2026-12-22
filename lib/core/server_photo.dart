import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../data/server/server_api.dart';

/// A picture of the ministry's server, read with the session of the person
/// signed in. A changed picture has another address, so a kept one is right.
@immutable
class ServerPhoto extends ImageProvider<ServerPhoto> {
  const ServerPhoto(this.api, this.path);
  final ServerApi api;
  final String path;

  @override
  Future<ServerPhoto> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    ServerPhoto key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    try {
      final bytes = await api.file(path);
      return await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
    } on Object {
      // Asked again the next time it is shown.
      PaintingBinding.instance.imageCache.evict(this);
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is ServerPhoto && other.path == path && other.api == api;

  @override
  int get hashCode => Object.hash(api, path);
}
