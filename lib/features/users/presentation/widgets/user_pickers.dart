import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/settings/presentation/widgets/option_sheet.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_format.dart';
import 'package:flutter/widgets.dart';

/// Role picker sheet: two options with plain-language descriptions and Save.
/// Resolves to the saved role, or null when dismissed.
Future<String?> showRolePicker(
  BuildContext context, {
  required String current,
}) {
  final tr = context.tr;
  return showDsSheet<String>(
    context,
    builder: (_) => _OptionSheet(
      title: tr.tmRole,
      initial: current,
      options: [
        for (final r in kUserRoles)
          OptionSheetOption(
            r,
            userRoleLabel(context, r),
            userRoleDesc(context, r),
          ),
      ],
    ),
  );
}

/// Branch picker sheet. Resolves to the saved shop id, or null when dismissed.
Future<String?> showBranchPicker(
  BuildContext context, {
  required List<ShopData> shops,
  required String? current,
}) {
  final tr = context.tr;
  return showDsSheet<String>(
    context,
    builder: (_) => _OptionSheet(
      title: tr.tmBranch,
      initial: current ?? shops.first.id!,
      options: [
        for (final s in shops) OptionSheetOption(s.id!, s.name?.trim() ?? ''),
      ],
    ),
  );
}

class _OptionSheet extends StatefulWidget {
  final String title;
  final String initial;
  final List<OptionSheetOption<String>> options;

  const _OptionSheet({
    required this.title,
    required this.initial,
    required this.options,
  });

  @override
  State<_OptionSheet> createState() => _OptionSheetState();
}

class _OptionSheetState extends State<_OptionSheet> {
  late String _selected = widget.initial;

  @override
  Widget build(BuildContext context) {
    return OptionSheet<String>(
      title: widget.title,
      actionLabel: context.tr.save,
      onAction: () => Navigator.of(context).pop(_selected),
      options: widget.options,
      selected: _selected,
      onSelect: (value) => setState(() => _selected = value),
    );
  }
}
