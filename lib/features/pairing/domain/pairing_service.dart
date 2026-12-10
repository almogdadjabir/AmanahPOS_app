import 'package:dio/dio.dart';

/// A code the desktop till types to link itself to this business.
class PairingCode {
  const PairingCode({
    required this.pairingId,
    required this.code,
    required this.expiresAt,
    required this.ttlSeconds,
    this.businessName,
  });

  final String pairingId;
  final String code;
  final DateTime expiresAt;
  final int ttlSeconds;
  final String? businessName;
}

/// Server wording for where a code is: pending (waiting), choosing (the
/// desktop typed it), used (linked), expired, replaced (a newer code was made).
enum PairingStatus { pending, choosing, used, expired, replaced }

class PairingProgress {
  const PairingProgress(this.status, {this.deviceName});
  final PairingStatus status;
  final String? deviceName;
}

enum PairingFailure { rateLimited, offline, forbidden, other }

class PairingException implements Exception {
  const PairingException(this.failure);
  final PairingFailure failure;
  @override
  String toString() => 'PairingException($failure)';
}

/// A desktop till linked to the business (`GET api/v1/sync/devices/`).
class Till {
  const Till({
    required this.id,
    required this.name,
    this.appVersion = '',
    this.linkedBy,
    this.linkedOn,
    this.lastSync,
    this.lastSale,
    this.sales24h = 0,
    this.shiftOpen = false,
  });

  final String id;
  final String name;
  final String appVersion;
  final String? linkedBy;
  final DateTime? linkedOn;
  final DateTime? lastSync;
  final DateTime? lastSale;
  final int sales24h;
  final bool shiftOpen;

  Till renamed(String value) => Till(
    id: id,
    name: value,
    appVersion: appVersion,
    linkedBy: linkedBy,
    linkedOn: linkedOn,
    lastSync: lastSync,
    lastSale: lastSale,
    sales24h: sales24h,
    shiftOpen: shiftOpen,
  );

  /// Phones register on the same endpoint; they are not tills.
  static const Set<String> _phones = {'android', 'ios', 'web'};

  /// Null for a phone or a removed device.
  static Till? fromJson(Map<String, dynamic> d) {
    final id = d['device_id']?.toString();
    final platform = '${d['platform']}'.toLowerCase();
    if (id == null || d['revoked'] == true || _phones.contains(platform)) {
      return null;
    }
    DateTime? date(String key) => DateTime.tryParse('${d[key]}')?.toUtc();
    final push = date('last_push_at');
    final pull = date('last_pull_at');
    final linkedBy = d['linked_by']?.toString().trim();
    return Till(
      id: id,
      name: '${d['name'] ?? ''}'.trim(),
      appVersion: '${d['app_version'] ?? ''}'.trim(),
      linkedBy: (linkedBy == null || linkedBy.isEmpty) ? null : linkedBy,
      linkedOn: date('created_at'),
      lastSync: push == null || (pull != null && pull.isAfter(push))
          ? pull
          : push,
      lastSale: date('last_sale_at'),
      sales24h: (d['sales_24h'] as num?)?.toInt() ?? 0,
      shiftOpen: d['shift_open'] == true,
    );
  }
}

/// `POST api/v1/sync/pairing/` and `GET api/v1/sync/pairing/<id>/`: what the
/// dashboard's link-device page does, started from the phone. Online only,
/// nothing is stored or queued.
class PairingService {
  PairingService(this._dio);

  final Dio _dio;

  static const String path = 'api/v1/sync/pairing/';
  static const String devicesPath = 'api/v1/sync/devices/';

  /// Owner or manager. Desktop tills only, most recently synced first.
  Future<List<Till>> tills() async {
    final Response<dynamic> r;
    try {
      r = await _dio.get<dynamic>(devicesPath);
    } on DioException catch (e) {
      throw _map(e);
    }
    final body = r.data;
    if (body is! Map || body['data'] is! List) {
      throw const PairingException(PairingFailure.other);
    }
    final tills = [
      for (final d in body['data'] as List)
        if (d is Map) ?Till.fromJson(Map<String, dynamic>.from(d)),
    ];
    final never = DateTime.utc(0);
    tills.sort((a, b) => (b.lastSync ?? never).compareTo(a.lastSync ?? never));
    return tills;
  }

  /// Owner only.
  Future<void> renameTill(String id, String name) async {
    try {
      await _dio.patch<dynamic>('$devicesPath$id/', data: {'name': name});
    } on DioException catch (e) {
      throw _map(e);
    }
  }

  /// Owner only. The till is signed out at its next sync.
  Future<void> removeTill(String id) async {
    try {
      await _dio.post<dynamic>('$devicesPath$id/revoke/');
    } on DioException catch (e) {
      throw _map(e);
    }
  }

  Future<PairingCode> create({String? businessId}) async {
    final Response<dynamic> r;
    try {
      r = await _dio.post<dynamic>(
        path,
        data: {
          if (businessId != null && businessId.isNotEmpty)
            'business_id': businessId,
        },
      );
    } on DioException catch (e) {
      throw _map(e);
    }
    final d = _data(r);
    final code = d['code']?.toString();
    final id = d['pairing_id']?.toString();
    final expires = DateTime.tryParse('${d['expires_at']}');
    if (code == null || id == null || expires == null) {
      throw const PairingException(PairingFailure.other);
    }
    return PairingCode(
      pairingId: id,
      code: code,
      expiresAt: expires.toUtc(),
      ttlSeconds: (d['ttl_seconds'] as num?)?.toInt() ?? 300,
      businessName: d['business_name']?.toString(),
    );
  }

  Future<PairingProgress> status(String pairingId) async {
    final Response<dynamic> r;
    try {
      r = await _dio.get<dynamic>('$path$pairingId/');
    } on DioException catch (e) {
      throw _map(e);
    }
    final d = _data(r);
    final status = PairingStatus.values.firstWhere(
      (s) => s.name == d['status'],
      orElse: () => PairingStatus.pending,
    );
    final name = d['device_name']?.toString();
    return PairingProgress(
      status,
      deviceName: (name == null || name.isEmpty) ? null : name,
    );
  }

  Map<String, dynamic> _data(Response<dynamic> r) {
    final body = r.data;
    if (body is Map && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    throw const PairingException(PairingFailure.other);
  }

  PairingException _map(DioException e) {
    final code = e.response?.statusCode;
    if (code == 429) return const PairingException(PairingFailure.rateLimited);
    if (code == 403) return const PairingException(PairingFailure.forbidden);
    if (code == null &&
        (e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.sendTimeout)) {
      return const PairingException(PairingFailure.offline);
    }
    return const PairingException(PairingFailure.other);
  }
}
