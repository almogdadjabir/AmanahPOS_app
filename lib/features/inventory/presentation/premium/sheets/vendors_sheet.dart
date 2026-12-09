import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/responsive/adaptive_sheet.dart';
import 'package:amana_pos/core/sync/catalog_sync_marks.dart';
import 'package:amana_pos/features/inventory/data/models/requests/create_vendor_request_dto.dart';
import 'package:amana_pos/features/inventory/data/models/requests/update_vendor_request_dto.dart';
import 'package:amana_pos/features/inventory/data/models/responses/vendor_response_dto.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/vendors_bloc.dart';
import 'package:amana_pos/features/sync/presentation/widgets/catalog_sync_pill.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

void showVendorsSheet(BuildContext context) {
  context.read<VendorsBloc>()
    ..add(const OnVendorsStarted())
    ..add(const OnVendorsSyncRequested());
  showAdaptivePanel<void>(
    context,
    builder: (_) => BlocProvider.value(
      value: context.read<VendorsBloc>(),
      child: const _VendorsSheet(),
    ),
  );
}

/// Opens the add / edit vendor form. [bloc] defaults to the one in
/// [context] (the pending-sync screen passes its own for "Edit and retry").
/// Completes with true when the user submitted (the sheet closes right
/// after dispatching the save, which may still be running: see
/// [VendorsState.submitStatus]).
Future<bool?> showVendorFormSheet(
  BuildContext context, {
  VendorData? existing,
  VendorsBloc? bloc,
}) => showAdaptivePanel<bool>(
  context,
  builder: (_) => BlocProvider.value(
    value: bloc ?? context.read<VendorsBloc>(),
    child: _VendorFormSheet(existing: existing),
  ),
);

class _VendorsSheet extends StatelessWidget {
  const _VendorsSheet();

  void _addVendor(BuildContext context) => showVendorFormSheet(context);

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    // Vendor writes are owner/manager only (BE `forbidden` otherwise).
    final canEdit = context.select<AuthBloc, bool>(
      (b) => b.state.permissions.canEditCatalog,
    );
    return BlocListener<VendorsBloc, VendorsState>(
      listenWhen: (prev, curr) => prev.submitStatus != curr.submitStatus,
      listener: (context, state) {
        if (state.submitStatus == VendorsSubmitStatus.success) {
          GlobalSnackBar.showSuccess(message: tr.invVendorSaved);
        } else if (state.submitStatus == VendorsSubmitStatus.failure) {
          GlobalSnackBar.showError(
            message: state.submitError ?? tr.invVendorFailed,
          );
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ds.space.md,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: DsText.title3(tr.invVendors),
                ),
              ),
              if (canEdit)
                DsButton.secondary(
                  key: const ValueKey('vendors-add'),
                  label: tr.add,
                  icon: PhosphorIconsRegular.plusCircle,
                  size: DsButtonSize.md,
                  onPressed: () => _addVendor(context),
                ),
            ],
          ),
          BlocBuilder<VendorsBloc, VendorsState>(
            builder: (context, state) {
              if (state.status == VendorsStatus.loading) {
                return Padding(
                  padding: EdgeInsets.all(ds.space.xl),
                  child: const Center(child: DsSpinner()),
                );
              }
              if (state.status == VendorsStatus.failure &&
                  state.vendors.isEmpty) {
                return DsErrorView(
                  key: const ValueKey('vendors-error'),
                  title: tr.pcErrorTitle,
                  message: tr.pcErrorBody,
                  retryLabel: tr.retry,
                  icon: PhosphorIconsRegular.wifiSlash,
                  onRetry: () =>
                      context.read<VendorsBloc>().add(const OnVendorsStarted()),
                );
              }
              if (state.vendors.isEmpty) {
                return DsEmptyView(
                  icon: PhosphorIconsRegular.storefront,
                  title: tr.invNoVendorsYet,
                  actionLabel: canEdit ? tr.invAddFirstVendor : null,
                  onAction: canEdit ? () => _addVendor(context) : null,
                );
              }
              return DsList(
                hasBackground: true,
                hasDivider: true,
                children: [
                  for (final vendor in state.vendors)
                    _VendorRow(vendor: vendor, state: state, canEdit: canEdit),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _VendorRow extends StatelessWidget {
  const _VendorRow({
    required this.vendor,
    required this.state,
    required this.canEdit,
  });

  final VendorData vendor;
  final VendorsState state;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final mark = state.syncMarks.markOf(vendor.id);
    final showPill = mark != CatalogSyncMark.synced;
    final phone = vendor.phone;

    final row = DsListItem(
      leading: DsAvatar(vendor.name),
      trailing: showPill ? CatalogSyncPill(mark: mark) : null,
      child: phone == null || phone.isEmpty
          ? DsListText.oneLine(vendor.name)
          : DsListText.twoLine(
              vendor.name,
              twoLineType: DsListTextTwoLineType.labelText,
              subtitle: phone,
            ),
    );
    if (!canEdit) return row;

    return DsSwipeActions(
      actions: [
        DsSwipeAction(
          label: tr.edit,
          icon: PhosphorIconsRegular.pencilSimple,
          tone: DsSwipeTone.info,
          onPressed: () => showVendorFormSheet(context, existing: vendor),
        ),
        DsSwipeAction(
          label: tr.invVendorDeactivate,
          icon: PhosphorIconsRegular.prohibit,
          tone: DsSwipeTone.negative,
          onPressed: () => context.read<VendorsBloc>().add(
            OnVendorUpdate(
              vendor.id,
              const UpdateVendorRequestDto(isActive: false),
            ),
          ),
        ),
      ],
      child: row,
    );
  }
}

class _VendorFormSheet extends StatefulWidget {
  final VendorData? existing;
  const _VendorFormSheet({this.existing});

  @override
  State<_VendorFormSheet> createState() => _VendorFormSheetState();
}

class _VendorFormSheetState extends State<_VendorFormSheet> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name);
    _phone = TextEditingController(text: widget.existing?.phone);
    _email = TextEditingController(text: widget.existing?.email);
    _notes = TextEditingController(text: widget.existing?.notes);
    _name.addListener(_onNameChanged);
  }

  void _onNameChanged() => setState(() {});

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _notes.dispose();
    super.dispose();
  }

  String? _optional(TextEditingController c) {
    final v = c.text.trim();
    return v.isEmpty ? null : v;
  }

  void _submit() {
    if (_name.text.trim().isEmpty) return;
    final bloc = context.read<VendorsBloc>();
    final existing = widget.existing;
    if (existing != null) {
      bloc.add(
        OnVendorUpdate(
          existing.id,
          UpdateVendorRequestDto(
            name: _name.text.trim(),
            phone: _optional(_phone),
            email: _optional(_email),
            notes: _optional(_notes),
          ),
        ),
      );
    } else {
      bloc.add(
        OnVendorCreate(
          CreateVendorRequestDto(
            name: _name.text.trim(),
            phone: _optional(_phone),
            email: _optional(_email),
            notes: _optional(_notes),
          ),
        ),
      );
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final isEdit = widget.existing != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.md,
      children: [
        Semantics(
          header: true,
          child: DsText.title3(isEdit ? tr.invEditVendor : tr.invAddVendor),
        ),
        DsFormGroup(
          children: [
            DsFormRow(
              label: tr.invVendorNameLabel,
              child: DsRowTextField(
                controller: _name,
                hint: tr.nameRequired,
                textInputAction: TextInputAction.next,
              ),
            ),
            DsFormRow(
              label: tr.fieldPhone,
              child: DsRowTextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                isNumeric: true,
              ),
            ),
            DsFormRow(
              label: tr.fieldEmail,
              child: DsRowTextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.none,
              ),
            ),
            DsFormRow(
              label: tr.fieldNotes,
              crossAxisAlignment: CrossAxisAlignment.start,
              child: DsRowTextField(controller: _notes, maxLines: 2),
            ),
          ],
        ),
        DsButton.primary(
          label: isEdit ? tr.saveChanges : tr.invAddVendor,
          onPressed: _name.text.trim().isEmpty ? null : _submit,
        ),
      ],
    );
  }
}
