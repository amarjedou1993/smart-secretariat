import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../models.dart';
import '../repositories.dart';

typedef Json = Map<String, Object?>;

/// "This list changed", from the server's live connection. 'ready' is the
/// connection itself: whatever happened before it may have been missed.
@immutable
class LiveEvent {
  const LiveEvent(this.topic, [this.id]);
  final String topic;
  final String? id;
}

/// Speaks to the ministry's own server (server/README.md): requests, the
/// live connection, and the last state of the records read.
///
/// The server decides rights, order, numbers, notices and the audit log;
/// the repositories built on this only say what the person did.
class ServerApi {
  ServerApi(this.address, {HttpClient? http}) : _http = http ?? HttpClient() {
    _http
      ..connectionTimeout = const Duration(seconds: 8)
      ..idleTimeout = const Duration(seconds: 15)
      ..userAgent = 'smart-secretariat';
  }

  /// For example https://secretariat.culture.lan
  final Uri address;
  final HttpClient _http;

  static const _answerWithin = Duration(seconds: 20);

  String? _token;
  final _live = StreamController<LiveEvent>.broadcast();
  final _signedOut = StreamController<void>.broadcast();
  final _records = <String, Json>{};

  /// The signed-in person; set by the auth repository.
  AppUser? user;

  Stream<LiveEvent> get live => _live.stream;

  /// The server no longer knows this session.
  Stream<void> get signedOut => _signedOut.stream;

  bool get isOpen => _token != null;

  /// The offices whose lists this person reads.
  List<Office> get offices => switch (user?.role) {
    Role.superAdmin || Role.reception => Office.values,
    final r => [?r?.office],
  };

  // ---- Session -----------------------------------------------------------

  void open(String token) {
    close();
    _token = token;
    unawaited(_listen(token));
  }

  void close() {
    _token = null;
    user = null;
    _records.clear();
    _retry?.cancel();
    _socket?.close().ignore();
    _socket = null;
  }

  void dispose() {
    close();
    _http.close(force: true);
    _live.close();
    _signedOut.close();
  }

  void _ended(String token) {
    if (_token != token) return;
    close();
    _signedOut.add(null);
  }

  // ---- Requests ----------------------------------------------------------

  Future<Object?> get(String path, [Map<String, Object?> query = const {}]) =>
      _json('GET', path, query: query);
  Future<Object?> post(
    String path, [
    Json body = const {},
    Map<String, Object?> query = const {},
  ]) => _json('POST', path, body: body, query: query);
  Future<Object?> put(
    String path,
    Json body, [
    Map<String, Object?> query = const {},
  ]) => _json('PUT', path, body: body, query: query);
  Future<Object?> delete(String path) => _json('DELETE', path);

  Future<List<Json>> list(
    String path, [
    Map<String, Object?> query = const {},
  ]) async => _maps(await get(path, query));

  Future<Object?> _json(
    String method,
    String path, {
    Map<String, Object?> query = const {},
    Json? body,
  }) async {
    final bytes = await _send(
      method,
      path,
      query: query,
      type: body == null ? null : 'application/json',
      body: body == null
          ? null
          : utf8.encode(jsonEncode(body, toEncodable: _encode)),
    );
    if (bytes.isEmpty) return null;
    return jsonDecode(utf8.decode(bytes));
  }

  static Object? _encode(Object? v) => switch (v) {
    DateTime d => d.toUtc().toIso8601String(),
    Enum e => e.name,
    _ => throw ArgumentError.value(v, 'body'),
  };

  Future<Uint8List> _send(
    String method,
    String path, {
    Map<String, Object?> query = const {},
    String? type,
    List<int>? body,
  }) async {
    final token = _token;
    final uri = address.replace(
      path: path,
      queryParameters: query.isEmpty
          ? null
          : {
              for (final e in query.entries)
                e.key: e.value is DateTime
                    ? '${_encode(e.value)}'
                    : '${e.value}',
            },
    );
    Future<Uint8List> once() async {
      final q = await _http.openUrl(method, uri);
      // The token must never follow the request to another address.
      q.followRedirects = false;
      if (token != null) {
        q.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (type != null) q.headers.set(HttpHeaders.contentTypeHeader, type);
      if (body != null) {
        q.contentLength = body.length;
        q.add(body);
      }
      final r = await q.close();
      final out = BytesBuilder(copy: false);
      await r.forEach(out.add);
      final bytes = out.takeBytes();
      if (r.statusCode >= 200 && r.statusCode < 300) return bytes;
      throw ServerFailure(_code(bytes), r.statusCode);
    }

    try {
      try {
        return await once().timeout(_answerWithin);
      } on HttpException {
        // The kept connection had just been closed: reading again is safe.
        if (method != 'GET') rethrow;
        return await once().timeout(_answerWithin);
      }
    } on ServerFailure catch (e) {
      if (e.status == 401 && token != null) _ended(token);
      rethrow;
    } on TlsException {
      throw const ServerFailure('certificate');
    } on IOException {
      throw const ServerFailure('network');
    } on TimeoutException {
      throw const ServerFailure('network');
    }
  }

  static String _code(List<int> bytes) {
    try {
      final m = jsonDecode(utf8.decode(bytes));
      if (m is Map && m['code'] is String) return m['code'] as String;
    } on FormatException {
      // Not from our server (a proxy's page).
    }
    return 'failed';
  }

  // ---- Files -------------------------------------------------------------

  static const _files = '/api/files/';
  static bool isFile(String? url) => url != null && url.startsWith(_files);

  Future<Uint8List> file(String url) {
    if (!isFile(url)) throw ArgumentError.value(url, 'url');
    return _send('GET', url);
  }

  /// A new picture is sent first, and the record then points to it; one the
  /// server already has is left alone.
  Future<String?> stored(String? photo, String kind, [String? hostId]) async {
    if (photo == null || photo.isEmpty) return null;
    if (!photo.startsWith('data:')) return photo;
    return upload(
      base64Decode(photo.substring(photo.indexOf(',') + 1)),
      kind,
      mime: 'image/jpeg',
      hostId: hostId,
    );
  }

  /// Sends a file (picture, speech, voice note); returns its address.
  Future<String> upload(
    List<int> bytes,
    String kind, {
    required String mime,
    String? hostId,
  }) async {
    final boundary = 'part-${Random.secure().nextInt(1 << 32)}-$kind';
    final body = BytesBuilder()
      ..add(
        ascii.encode(
          '--$boundary\r\n'
          'Content-Disposition: form-data; name="file"; filename="$kind"\r\n'
          'Content-Type: $mime\r\n\r\n',
        ),
      )
      ..add(bytes)
      ..add(ascii.encode('\r\n--$boundary--\r\n'));
    final answer = await _send(
      'POST',
      '/api/files',
      query: {'kind': kind, 'hostId': ?hostId},
      type: 'multipart/form-data; boundary=$boundary',
      body: body.takeBytes(),
    );
    return (jsonDecode(utf8.decode(answer)) as Map)['url'] as String;
  }

  // ---- The records read, as the server wrote them --------------------------

  /// Remembers [m]: an edit sends back what the screens do not show, and the
  /// version it was made on.
  Json keep(String kind, Object? m) =>
      _records['$kind/${(m as Map)['id']}'] = m.cast<String, Object?>();

  List<Json> keepAll(String kind, Iterable<Json> l) => [
    for (final m in l) keep(kind, m),
  ];

  Json? known(String kind, String id) => _records['$kind/$id'];

  Iterable<Json> allKnown(String kind) => [
    for (final e in _records.entries)
      if (e.key.startsWith('$kind/')) e.value,
  ];

  // ---- The live connection -------------------------------------------------

  WebSocket? _socket;
  Timer? _retry;
  final _random = Random();

  Future<void> _listen(String token, [int failures = 0]) async {
    if (_token != token) return;
    int? closed;
    var next = failures + 1;
    try {
      final socket = await WebSocket.connect(
        address
            .replace(
              scheme: address.scheme == 'https' ? 'wss' : 'ws',
              path: '/api/live',
            )
            .toString(),
        headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
        customClient: _http,
      ).timeout(_answerWithin);
      if (_token != token) {
        await socket.close();
        return;
      }
      _socket = socket..pingInterval = const Duration(seconds: 20);
      await for (final message in socket) {
        next = 0;
        final m = jsonDecode(message as String) as Map;
        _live.add(LiveEvent(m['topic'] as String, m['id'] as String?));
      }
      closed = socket.closeCode;
    } on Object catch (e) {
      debugPrint('live: ${e.runtimeType}');
    }
    if (_token != token) return;
    _socket = null;
    if (closed == 4401) return _ended(token);
    if (next > 1) {
      // Refused, or no network? A refused session signs out here.
      await get('/api/auth/me').then((_) {}, onError: (_) {});
      if (_token != token) return;
    }
    // 1, 2, 4… up to 15 seconds, and not every tablet at the same instant
    // when the server comes back.
    final wait = min(15000, 1000 << min(next, 4)) ~/ 2;
    _retry = Timer(
      Duration(milliseconds: wait + _random.nextInt(wait)),
      () => unawaited(_listen(token, next)),
    );
  }

  /// What [fetch] reads, now and again after each change of [topics].
  /// Without network the last value stays; [empty] is what someone without
  /// the right to read it sees.
  Stream<T> watch<T>(
    Set<String> topics,
    Future<T> Function() fetch, {
    required T empty,
    bool Function(LiveEvent)? when,
    Duration? every,
  }) {
    late final StreamController<T> out;
    StreamSubscription<LiveEvent>? sub;
    Timer? again;
    Timer? regular;
    var reading = false, stale = false, shown = false;

    Future<void> read() async {
      if (reading) {
        stale = true;
        return;
      }
      reading = true;
      again?.cancel();
      do {
        stale = false;
        try {
          final value = await fetch();
          if (out.isClosed || !out.hasListener) return;
          out.add(value);
          shown = true;
        } on ServerFailure catch (e, trace) {
          if (out.isClosed || !out.hasListener) return;
          if (e.status == 403 || e.status == 404) {
            out.add(empty);
            shown = true;
          } else if (e.status != 401) {
            if (!shown) out.addError(e, trace);
            again = Timer(const Duration(seconds: 5), read);
          }
        } on Object catch (e, trace) {
          if (!out.isClosed && out.hasListener) out.addError(e, trace);
        }
      } while (stale);
      reading = false;
    }

    out = StreamController<T>(
      onListen: () {
        sub = _live.stream.listen((e) {
          if (e.topic == 'ready' ||
              topics.contains(e.topic) && (when?.call(e) ?? true)) {
            unawaited(read());
          }
        });
        if (every != null) regular = Timer.periodic(every, (_) => read());
        unawaited(read());
      },
      onCancel: () {
        again?.cancel();
        regular?.cancel();
        return sub?.cancel();
      },
    );
    return out.stream;
  }
}

List<Json> _maps(Object? l) => [
  for (final m in (l as List?) ?? const []) (m as Map).cast<String, Object?>(),
];
