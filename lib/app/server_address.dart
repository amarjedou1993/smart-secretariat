import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/repositories.dart' show ServerFailure;

/// The ministry's server this device works with, typed once at installation.
abstract final class ServerAddress {
  static const _key = 'server_address';

  /// Builds made for one ministry: `--dart-define=SERVER=https://…`.
  static const _built = String.fromEnvironment('SERVER');

  /// Null: the online demonstration. The web page is served by its own
  /// server and never asks.
  static Future<Uri?> saved() async {
    if (kIsWeb) return null;
    final text =
        (await SharedPreferences.getInstance()).getString(_key) ?? _built;
    return text.isEmpty ? null : Uri.parse(text);
  }

  /// Null goes back to the online demonstration.
  static Future<void> save(Uri? address) async {
    await (await SharedPreferences.getInstance()).setString(
      _key,
      address?.toString() ?? '',
    );
  }

  /// What to try for the [typed] text, best first. Unencrypted only on a
  /// private network: the PINs and names would cross the internet in clear.
  /// Throws [ServerFailure] ('not-found', 'not-private').
  static List<Uri> candidates(String typed) {
    final text = typed.trim();
    final given = RegExp(
      r'^(https?)://',
      caseSensitive: false,
    ).firstMatch(text);
    final uri = Uri.tryParse(given == null ? 'https://$text' : text);
    if (uri == null || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      throw const ServerFailure('not-found');
    }
    Uri at(String scheme) => Uri(
      scheme: scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
    );
    final scheme = given?[1]!.toLowerCase();
    if (scheme == 'http' && !isPrivate(uri.host)) {
      throw const ServerFailure('not-private');
    }
    return [
      if (scheme != 'http') at('https'),
      if (scheme != 'https' && isPrivate(uri.host)) at('http'),
    ];
  }

  /// An address of the building's own network.
  static bool isPrivate(String host) {
    final ip = InternetAddress.tryParse(host);
    if (ip == null) {
      return host == 'localhost' ||
          !host.contains('.') ||
          RegExp(r'\.(local|lan|internal|home\.arpa)$').hasMatch(host);
    }
    if (ip.isLoopback || ip.isLinkLocal) return true;
    final b = ip.rawAddress;
    return ip.type == InternetAddressType.IPv4
        ? b[0] == 10 ||
              (b[0] == 172 && b[1] >= 16 && b[1] < 32) ||
              (b[0] == 192 && b[1] == 168)
        : b[0] & 0xfe == 0xfc;
  }

  /// The first of the [candidates] where a Smart Secretariat server answers.
  /// Throws [ServerFailure] ('not-found', 'not-private', 'certificate').
  static Future<Uri> find(String typed) async {
    ServerFailure? why;
    for (final address in candidates(typed)) {
      final http = HttpClient()..connectionTimeout = const Duration(seconds: 6);
      try {
        final request = await http.getUrl(address.replace(path: '/api/auth/me'))
          ..followRedirects = false;
        final answer = await request.close().timeout(
          const Duration(seconds: 8),
        );
        final body = await answer
            .transform(const Utf8Decoder(allowMalformed: true))
            .take(4)
            .join();
        // Nobody is signed in yet: our server says so in its own words.
        if (answer.statusCode == 401 && body.contains('"signed-out"')) {
          return address;
        }
      } on HandshakeException {
        // No TLS there at all, or a certificate this device does not trust.
        why = const ServerFailure('certificate');
      } on Object {
        // Nothing answers there.
      } finally {
        http.close(force: true);
      }
    }
    throw why ?? const ServerFailure('not-found');
  }
}
