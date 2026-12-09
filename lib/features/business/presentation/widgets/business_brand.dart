import 'dart:convert';

import 'package:amana_pos/common/auth_bloc/auth_bloc.dart' hide BusinessStatus;
import 'package:amana_pos/core/offline/offline_db.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/business/presentation/bloc/business_bloc.dart';
import 'package:amana_pos/features/business/presentation/widgets/settings/business_helpers.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The signed-in business with the freshest logo: the business list holds the
/// newest copy (refreshed by sync and after an edit), the sign-in's default
/// business is the fallback. Rebuilds the caller when either changes.
BusinessData? watchBusiness(BuildContext context) {
  final fallback = context.select<AuthBloc, BusinessData?>(
    (b) => b.state.defaultBusiness,
  );
  return context.select<BusinessBloc, BusinessData?>(
    (b) => currentBusiness(b.state, fallback),
  );
}

/// Name and logo address of the business as stored on this phone. For screens
/// that show before anyone is signed in (the lock screen), where no bloc has
/// the business yet.
class BusinessBrand {
  const BusinessBrand({this.name, this.logoUrl});

  final String? name;
  final String? logoUrl;

  static Future<BusinessBrand> readLocal() async {
    try {
      final db = await getIt<OfflineDb>().database;
      Map<String, dynamic> row = const {};
      for (final table in const ['synced_entities', 'businesses']) {
        final rows = await db.query(
          table,
          columns: ['json'],
          where: table == 'synced_entities' ? 'entity = ?' : null,
          whereArgs: table == 'synced_entities' ? ['business'] : null,
          limit: 1,
        );
        if (rows.isEmpty) continue;
        final raw = rows.first['json'];
        if (raw is! String) continue;
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          row = decoded;
          break;
        }
      }
      String? text(Object? v) =>
          v is String && v.trim().isNotEmpty ? v.trim() : null;
      return BusinessBrand(
        name: text(row['name']),
        logoUrl: text(row['logo_url']) ?? text(row['logo']),
      );
    } catch (_) {
      return const BusinessBrand();
    }
  }
}
