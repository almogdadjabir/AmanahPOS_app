import 'package:dio/dio.dart';

/// Reads `X-Error-Catalog-Version` (sent on every response, success and
/// error) and tells the catalog cache, which refetches when it is newer.
class CatalogVersionInterceptor extends Interceptor {
  CatalogVersionInterceptor(this.onVersion);

  static const header = 'x-error-catalog-version';
  final void Function(String? version) onVersion;

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    _note(response);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final r = err.response;
    if (r != null) _note(r);
    handler.next(err);
  }

  void _note(Response r) {
    try {
      onVersion(r.headers.value(header));
    } catch (_) {}
  }
}
