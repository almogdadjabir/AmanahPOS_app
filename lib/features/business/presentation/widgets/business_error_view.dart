import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/business/presentation/bloc/business_bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class BusinessErrorView extends StatelessWidget {
  final String? message;
  const BusinessErrorView({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return DsErrorView(
      title: tr.somethingWentWrong,
      message: message,
      retryLabel: tr.retry,
      onRetry: () => context.read<BusinessBloc>().add(OnBusinessInitial()),
    );
  }
}
