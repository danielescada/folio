import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

import 'cloud.dart';
import '../library/records.dart';

const _system = MethodChannel('org.folio.writer/storage');
const _googleScope = 'https://www.googleapis.com/auth/drive.appdata';
const _msScope =
    'https://graph.microsoft.com/Files.ReadWrite.AppFolder offline_access';
const _msEndpoint = '/common/oauth2/v2.0/';
const _msHost = 'login.microsoftonline.com';

Future<void> launchLogin(Uri uri) async {
  if (uri.scheme != 'https' ||
      uri.userInfo.isNotEmpty ||
      uri.port != 443 ||
      !const {
        'www.dropbox.com',
        'accounts.google.com',
        'microsoft.com',
        'www.microsoft.com',
        'login.microsoftonline.com',
      }.contains(uri.host)) {
    throw const CloudFailure('browser');
  }
  if (Platform.isAndroid) {
    await _system.invokeMethod<void>('browser', uri.toString());
  } else {
    final result = await Process.run('xdg-open', [
      uri.toString(),
    ]).timeout(const Duration(seconds: 12));
    if (result.exitCode != 0) throw const CloudFailure('browser');
  }
}

Future<String> googleAndroid({bool silent = false}) async {
  try {
    final access = await _system.invokeMethod<String>('googleDrive', silent);
    if (access != null && access.isNotEmpty) return access;
  } on PlatformException {
    throw const CloudFailure('google');
  }
  throw const CloudFailure('google');
}

class GrantStore {
  static final _memory = <String, Entry>{};

  Future<String?> _vault(String provider, String op, [String? text]) async {
    if (Platform.isAndroid) {
      return _system.invokeMethod<String>('cloudSecret', {
        'service': provider,
        'op': op,
        'text': text,
      });
    }
    final process = await Process.start('secret-tool', [
      if (op == 'write') ...[
        'store',
        '--label=Fólio · $provider',
      ] else if (op == 'read')
        'lookup'
      else
        'clear',
      'application',
      'org.folio.writer',
      'service',
      provider,
    ]);
    final output = process.stdout.transform(utf8.decoder).join();
    final errors = process.stderr.drain<void>();
    if (text != null) process.stdin.write(text);
    await process.stdin.close();
    final status = await process.exitCode.timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        process.kill();
        throw const CloudFailure('storage');
      },
    );
    await errors;
    final value = (await output).trim();
    if (status != 0 && op != 'read') throw const CloudFailure('storage');
    return value.isEmpty ? null : value;
  }

  Future<Entry?> read(String provider) async {
    if (_memory.containsKey(provider)) return _memory[provider];
    try {
      final raw = await _vault(provider, 'read');
      if (raw != null) {
        final grant = jsonDecode(raw);
        if (grant is Entry &&
            ['id', 'refresh', if (provider == drive) 'secret'].every(
              (key) =>
                  grant[key] is String &&
                  (grant[key] as String).trim().isNotEmpty,
            )) {
          return _memory[provider] = grant;
        }
      }
    } catch (_) {
      /* A locked vault does not prevent interactive sign-in. */
    }
    return null;
  }

  Future<bool> save(String provider, Entry grant) async {
    _memory[provider] = grant;
    try {
      await _vault(provider, 'write', jsonEncode(grant));
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> forget(String provider) async {
    _memory.remove(provider);
    try {
      await _vault(provider, 'remove');
      if (await _vault(provider, 'read') != null)
        throw const CloudFailure('storage');
    } on ProcessException {
      // No secret-tool means the grant was held in this session only.
    }
  }
}

String pkceChallenge(String verifier) => base64Url
    .encode(sha256.convert(ascii.encode(verifier)).bytes)
    .replaceAll('=', '');

class OAuth {
  OAuth(this.provider, this.clientId, {this.secret, this.send = sendHttps});
  final String provider, clientId;
  final String? secret;
  final Transport send;
  final _verifier = newId() + newId();
  final _state = newId();

  Uri get tokenUrl => switch (provider) {
    drive => Uri.https('oauth2.googleapis.com', '/token'),
    dropbox => Uri.https('api.dropboxapi.com', '/oauth2/token'),
    oneDrive => Uri.https(_msHost, _msEndpoint + 'token'),
    _ => throw const CloudFailure('invalid'),
  };
  Uri loginUrl({String? redirect}) => Uri.https(
    switch (provider) {
      drive => 'accounts.google.com',
      oneDrive => _msHost,
      _ => 'www.dropbox.com',
    },
    switch (provider) {
      drive => '/o/oauth2/v2/auth',
      oneDrive => _msEndpoint + 'authorize',
      _ => '/oauth2/authorize',
    },
    {
      'client_id': clientId,
      'response_type': 'code',
      'code_challenge_method': 'S256',
      'code_challenge': pkceChallenge(_verifier),
      if (redirect != null) ...{'redirect_uri': redirect, 'state': _state},
      if (provider == oneDrive) 'scope': _msScope,
      if (provider == drive) ...{
        'scope': _googleScope,
        'access_type': 'offline',
        'prompt': 'consent',
      },
      if (provider == dropbox) ...{
        'token_access_type': 'offline',
        'scope': 'files.metadata.read files.content.read files.content.write',
      },
    },
  );

  Future<Entry> _form(Uri uri, Map<String, String> fields) async {
    final result = await send(
      'POST',
      uri,
      {'Content-Type': 'application/x-www-form-urlencoded'},
      utf8.encode(
        Uri(queryParameters: {'client_id': clientId, ...fields}).query,
      ),
    );
    if (result.status == 429 ||
        result.status >= 500 ||
        result.status < 200 ||
        result.status >= 300 && result.status < 400) {
      checked(result);
    }
    final response = result.json;
    if (result.status >= 400 || response.containsKey('error')) {
      throw CloudFailure(switch (response['error']) {
        'authorization_pending' => 'pending',
        'slow_down' => 'slow',
        'invalid_client' || 'unauthorized_client' => 'client',
        'invalid_grant' ||
        'expired_token' ||
        'access_denied' ||
        'authorization_declined' => 'auth',
        _ => 'permission',
      });
    }
    return response;
  }

  Future<Entry> refresh(String refreshToken) => _form(tokenUrl, {
    'grant_type': 'refresh_token',
    'refresh_token': refreshToken,
    if (provider == drive) 'client_secret': secret!,
    if (provider == oneDrive) 'scope': _msScope,
  });

  Future<Entry> code(String value, {String? redirect}) => _form(tokenUrl, {
    'grant_type': 'authorization_code',
    'code': value,
    'code_verifier': _verifier,
    if (redirect != null) 'redirect_uri': redirect,
    if (provider == drive) 'client_secret': secret!,
    if (provider == oneDrive) 'scope': _msScope,
  });

  // The device code is displayed in the app. Only the short user_code is
  // entered on Microsoft's page, and the device_code stays on this device.
  Future<Entry> microsoftCode() => _form(
    Uri.https(_msHost, _msEndpoint + 'devicecode'),
    {'scope': _msScope},
  );
  Future<Entry> microsoftFinish(String deviceCode) => _form(tokenUrl, {
    'grant_type': 'urn:ietf:params:oauth:grant-type:device_code',
    'device_code': deviceCode,
  });

  Future<Entry?> desktopLogin(Future<void> cancel, {int port = 0}) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    final redirect = 'http://127.0.0.1:' + server.port.toString() + '/';
    try {
      final result = Completer<String?>();
      server.listen((request) async {
        final values = request.uri.queryParameters;
        final valid =
            request.method == 'GET' &&
            request.uri.path == '/' &&
            values['state'] == _state;
        final response = request.response;
        response.headers.contentType = ContentType.text;
        response.headers.set('Cache-Control', 'no-store');
        response.statusCode = valid ? 200 : 400;
        if (valid && !result.isCompleted) {
          result.complete(values['code'] ?? '');
        }
        response.write(
          valid
              ? 'Fólio · Volte ao aplicativo. Return to the app.'
              : 'Invalid request',
        );
        await response.close();
      });
      await launchLogin(loginUrl(redirect: redirect));
      final value = await Future.any<String?>([
        result.future,
        cancel.then((_) => null),
      ]).timeout(const Duration(minutes: 4), onTimeout: () => null);
      if (value == '') throw const CloudFailure('auth');
      return value == null ? null : await code(value, redirect: redirect);
    } finally {
      await server.close(force: true);
    }
  }
}
