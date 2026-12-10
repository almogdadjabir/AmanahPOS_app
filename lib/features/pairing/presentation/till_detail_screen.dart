import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/features/pairing/domain/pairing_service.dart';
import 'package:amana_pos/features/pairing/presentation/till_format.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// One till: its numbers and, for the owner, rename and remove.
class TillDetailScreen extends StatefulWidget {
  const TillDetailScreen({
    super.key,
    required this.till,
    required this.service,
    this.now = DateTime.now,
  });

  final Till till;
  final PairingService service;
  final DateTime Function() now;

  @override
  State<TillDetailScreen> createState() => _TillDetailScreenState();
}

class _TillDetailScreenState extends State<TillDetailScreen> {
  late Till _till = widget.till;
  bool _busy = false;

  /// Runs an owner change; reports a failure and resolves to false.
  Future<bool> _change(Future<void> Function() write, String done) async {
    if (_busy) return false;
    setState(() => _busy = true);
    final failed = context.tr.tlFailed;
    final offline = context.tr.tlOffline;
    try {
      await write();
      GlobalSnackBar.show(message: done, isInfo: true);
      return true;
    } on PairingException catch (e) {
      GlobalSnackBar.show(
        message: e.failure == PairingFailure.offline ? offline : failed,
        isError: true,
      );
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rename() async {
    final tr = context.tr;
    final controller = TextEditingController(text: _till.name);
    final name = await showKitSheet<String>(
      context,
      title: tr.tlRename,
      children: (sheetContext) => [
        KitCard(
          children: [
            KitFormRow(
              label: tr.pfName,
              child: DsRowTextField(
                controller: controller,
                textInputAction: TextInputAction.done,
                onSubmitted: (v) => Navigator.of(sheetContext).pop(v),
              ),
            ),
          ],
        ),
        KitSheetButton(
          label: tr.save,
          onPressed: () => Navigator.of(sheetContext).pop(controller.text),
        ),
      ],
    );
    final value = name?.trim() ?? '';
    // The sheet is still animating out while the field is mounted.
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    if (value.isEmpty || value == _till.name || !mounted) return;
    final ok = await _change(
      () => widget.service.renameTill(_till.id, value),
      tr.tlRenamed,
    );
    if (ok && mounted) setState(() => _till = _till.renamed(value));
  }

  Future<void> _remove() async {
    final tr = context.tr;
    final navigator = Navigator.of(context);
    final now = widget.now();
    final last = _till.lastSync;
    final confirmed = await showKitSheet<bool>(
      context,
      title: tr.tlRemoveAsk(tillName(context, _till)),
      message: tr.tlRemoveBody(
        last == null
            ? '${tr.tlNeverSynced}.'
            : tr.tlLastSynced(tillAgo(context, last, now)),
      ),
      children: (sheetContext) => [
        KitSheetButton(
          label: tr.tlRemoveConfirm,
          negative: true,
          onPressed: () => Navigator.of(sheetContext).pop(true),
        ),
        KitSheetButton(
          label: tr.cancel,
          white: true,
          onPressed: () => Navigator.of(sheetContext).pop(false),
        ),
      ],
    );
    if (confirmed != true || !mounted) return;
    final ok = await _change(
      () => widget.service.removeTill(_till.id),
      tr.tlRemoved,
    );
    if (ok && mounted) navigator.pop();
  }

  /// "14:05" today, else "3 Dec".
  String _lastSale(BuildContext context, DateTime now) {
    final sale = _till.lastSale?.toLocal();
    if (sale == null) return '-';
    final locale = Localizations.localeOf(context).toLanguageTag();
    final local = now.toLocal();
    final today =
        sale.year == local.year &&
        sale.month == local.month &&
        sale.day == local.day;
    return DateFormat(today ? 'HH:mm' : 'd MMM', locale).format(sale);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final isOwner = context.select<AuthBloc, bool>(
      (b) => b.state.permissions.isOwner,
    );
    final now = widget.now();
    final locale = Localizations.localeOf(context).toLanguageTag();
    final linkedOn = _till.linkedOn;
    final linkedBy = _till.linkedBy;

    Widget stat(String value, String label) => Expanded(
      child: Container(
        padding: EdgeInsets.all(ds.space(12)),
        decoration: kitCardDecoration(context, radius: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            KitText(value, size: 20, weight: 600, maxLines: 1),
            KitText(
              label,
              size: 13,
              color: ds.color.globalForegroundSecondary,
            ),
          ],
        ),
      ),
    );

    return DsPage.pushed(
      title: tr.tlTitle,
      child: Builder(
        builder: (context) => SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            ds.space.md,
            DsPage.contentTop(context) + ds.space.xs,
            ds.space.md,
            MediaQuery.viewPaddingOf(context).bottom + ds.space.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: ds.space(10),
            children: [
              Column(
                children: [
                  SizedBox(height: ds.space(6)),
                  const KitIconTile(
                    PhosphorIconsRegular.desktop,
                    size: 88,
                    radius: 24,
                    iconSize: 42,
                  ),
                  SizedBox(height: ds.space(10)),
                  KitText(
                    tillName(context, _till),
                    size: 24,
                    weight: 600,
                    align: TextAlign.center,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TillDot(on: tillIsFresh(_till, now)),
                      Flexible(
                        child: KitText(
                          tillSyncText(context, _till, now),
                          size: 16,
                          color: ds.color.globalForegroundSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                spacing: ds.space.xs,
                children: [
                  stat('${_till.sales24h}', tr.tlSalesDay),
                  stat(_lastSale(context, now), tr.tlLastSale),
                ],
              ),
              KitCard(
                children: [
                  KitValueRow(
                    label: tr.tlShift,
                    value: _till.shiftOpen ? tr.tlOpen : tr.tlClosed,
                  ),
                  if (linkedBy != null)
                    KitValueRow(label: tr.tlLinkedBy, value: linkedBy),
                  if (linkedOn != null)
                    KitValueRow(
                      label: tr.tlLinkedOn,
                      value: DateFormat(
                        'd MMM yyyy',
                        locale,
                      ).format(linkedOn.toLocal()),
                    ),
                  if (_till.appVersion.isNotEmpty)
                    KitValueRow(label: tr.tlVersion, value: _till.appVersion),
                ],
              ),
              if (isOwner) ...[
                KitCard(
                  children: [
                    KitRow(
                      title: tr.tlRename,
                      titleColor: ds.brand.brandForegroundPrimary,
                      titleWeight: 500,
                      onTap: _busy ? null : _rename,
                    ),
                  ],
                ),
                KitActionCard(
                  label: tr.tlRemove,
                  onPressed: _busy ? null : _remove,
                ),
                KitFooter(tr.tlOwnerOnly),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
