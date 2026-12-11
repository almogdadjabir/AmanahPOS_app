import 'dart:io';
import 'dart:typed_data';

import 'package:amana_pos/features/receipt/data/business_logo_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);

  final List<int>? Function(Uri uri) respond;
  final calls = <Uri>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add(options.uri);
    final body = respond(options.uri);
    if (body == null) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    return ResponseBody.fromBytes(body, 200);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('logo_store_'));
  tearDown(() => dir.deleteSync(recursive: true));

  BusinessLogoStore store(_Adapter a) => BusinessLogoStore(
    dio: Dio()..httpClientAdapter = a,
    directory: () async => dir,
  );

  test('no url means no logo and no request', () async {
    final a = _Adapter((_) => [1]);
    expect(await store(a).load(null), isNull);
    expect(await store(a).load('  '), isNull);
    expect(a.calls, isEmpty);
  });

  test('downloads once, then reads from disk', () async {
    final a = _Adapter((_) => [9, 8, 7]);
    final s = store(a);
    expect(await s.load('https://cdn.test/a.webp?v=1'), [9, 8, 7]);
    expect(await s.load('https://cdn.test/a.webp?v=1'), [9, 8, 7]);
    expect(a.calls.length, 1);
  });

  test('a new url (replaced logo) downloads the new picture', () async {
    var body = [1];
    final a = _Adapter((_) => body);
    final s = store(a);
    expect(await s.load('https://cdn.test/a.webp?v=1'), [1]);
    body = [2];
    expect(await s.load('https://cdn.test/a.webp?v=2'), [2]);
  });

  test('offline keeps printing the last picture', () async {
    var online = true;
    final a = _Adapter((_) => online ? [5, 5] : null);
    final s = store(a);
    await s.load('https://cdn.test/a.webp?v=1');
    online = false;
    expect(await s.load('https://cdn.test/a.webp?v=2'), [5, 5]);
  });

  test('offline with nothing kept gives no logo', () async {
    final a = _Adapter((_) => null);
    expect(await store(a).load('https://cdn.test/a.webp'), isNull);
  });
}
