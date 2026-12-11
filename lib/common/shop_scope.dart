import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// True when [business] has more than one active branch.
///
/// The single source of truth for "should the UI mention branches at all".
/// A business with one branch never sees a branch name, picker or count.
bool businessHasMultipleShops(BusinessData? business) {
  final shops = business?.shops;
  if (shops == null) return false;
  var active = 0;
  for (final s in shops) {
    if ((s.id?.trim().isNotEmpty ?? false) && (s.isActive ?? true)) active++;
  }
  return active > 1;
}

/// Rebuilds when the number of active branches crosses 1.
bool hasMultipleShops(BuildContext context) => context.select<AuthBloc, bool>(
  (b) => businessHasMultipleShops(b.state.defaultBusiness),
);
