import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

/// The business logo as bytes, for the receipt header (on screen, PDF, print).
///
/// The server only gives a URL (`logo_url` in the business feed). The picture
/// is downloaded once and kept on disk under a hash of the URL; the URL
/// changes whenever the logo changes, so the URL is a safe cache key. When the
/// phone is offline the last picture still prints. A plain GET: the media
/// address never gets the auth token.
class BusinessLogoStore {
  BusinessLogoStore({Dio? dio, Future<Directory> Function()? directory})
    : _dio = dio ?? _defaultDio(),
      _directory = directory ?? _defaultDirectory;

  final Dio _dio;
  final Future<Directory> Function() _directory;

  static Dio _defaultDio() => Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 12),
      responseType: ResponseType.bytes,
    ),
  );

  static Future<Directory> _defaultDirectory() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/business_logo');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static const _latestName = 'latest.bin';

  /// Bytes for [url]; null when there is no logo ([url] empty) or none can be
  /// had. A failed download falls back to the last picture kept on this phone.
  Future<Uint8List?> load(String? url) async {
    final u = url?.trim();
    if (u == null || u.isEmpty || !u.startsWith('http')) return null;
    try {
      final dir = await _directory();
      final file = File('${dir.path}/${_name(u)}');
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        if (bytes.isNotEmpty) return bytes;
      }

      final bytes = await _download(u);
      if (bytes != null) {
        await file.writeAsBytes(bytes, flush: true);
        await File('${dir.path}/$_latestName').writeAsBytes(bytes, flush: true);
        return bytes;
      }

      final latest = File('${dir.path}/$_latestName');
      return await latest.exists() ? await latest.readAsBytes() : null;
    } catch (_) {
      return null;
    }
  }

  /// Downloads and keeps the picture ahead of time, so a receipt printed
  /// offline later still has it. Never throws.
  Future<void> prefetch(String? url) async {
    await load(url);
  }

  /// Forgets the kept pictures (business removed, sign-out).
  Future<void> clear() async {
    try {
      final dir = await _directory();
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }

  Future<Uint8List?> _download(String url) async {
    try {
      final res = await _dio.get<List<int>>(
        url,
        options: Options(responseType: ResponseType.bytes),
      );
      final data = res.data;
      if (res.statusCode != 200 || data == null || data.isEmpty) return null;
      return Uint8List.fromList(data);
    } catch (_) {
      return null;
    }
  }

  static String _name(String url) =>
      '${sha1.convert(url.codeUnits).toString()}.bin';
}
