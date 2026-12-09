import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/utilities/format.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Type an amount, optionally label it, add it to the same ticket as items.
class PosKeypadView extends StatefulWidget {
  const PosKeypadView({super.key});

  @override
  State<PosKeypadView> createState() => _PosKeypadViewState();
}

class _PosKeypadViewState extends State<PosKeypadView>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static const int _maxIntDigits = 9;

  String _raw = '';
  String _note = '';

  double get _value => double.tryParse(_raw) ?? 0;
  bool get _hasValue => _value > 0;

  void _press(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (key == 'del') {
        if (_raw.isNotEmpty) _raw = _raw.substring(0, _raw.length - 1);
        return;
      }
      if (key == '.') {
        if (_raw.contains('.')) return;
        _raw = _raw.isEmpty ? '0.' : '$_raw.';
        return;
      }
      final parts = _raw.split('.');
      if (_raw.contains('.')) {
        if (parts[1].length >= 2) return;
      } else {
        if (parts[0].length >= _maxIntDigits) return;
        if (_raw == '0') {
          _raw = key;
          return;
        }
      }
      _raw = '$_raw$key';
    });
  }

  String get _display {
    if (_raw.isEmpty) return '0';
    final parts = _raw.split('.');
    final intPart = AppFormat.money(int.tryParse(parts[0]) ?? 0);
    return _raw.contains('.') ? '$intPart.${parts[1]}' : intPart;
  }

  Future<void> _editNote() async {
    final tr = context.tr;
    // The field is rebuilt while the sheet animates closed, so the controller
    // must live as long as the sheet widget (see _NoteField), not be disposed
    // when showDsSheet's future completes.
    var latest = _note;
    await showDsSheet<void>(
      context,
      builder: (sheetContext) => DsOverlay(
        title: tr.posAddNote,
        trailing: DsButton.ghost(
          label: tr.done,
          onPressed: () => Navigator.of(sheetContext).pop(),
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.symmetric(
            horizontal: sheetContext.ds.space.md,
          ),
          child: _NoteField(
            initial: _note,
            hint: tr.posNoteHint,
            onChanged: (value) => latest = value,
            onSubmitted: () => Navigator.of(sheetContext).pop(),
          ),
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _note = latest.trim());
  }

  void _add() {
    if (!_hasValue) return;
    final tr = context.tr;
    HapticFeedback.mediumImpact();
    context.read<PosBloc>().add(
      PosAddCustomAmount(
        amount: _value,
        note: _note.isEmpty ? tr.posCustomAmount : _note,
      ),
    );
    GlobalSnackBar.show(message: tr.posAddedToTicket, isInfo: true);
    setState(() {
      _raw = '';
      _note = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final ds = context.ds;
    final tr = context.tr;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: ds.space.sm,
            children: [
              Padding(
                padding: EdgeInsetsDirectional.symmetric(
                  horizontal: ds.space.md,
                ),
                child: DsAmount(
                  value: _display,
                  size: DsAmountSize.largeTitle,
                  align: DsAmountAlign.center,
                  singleLine: true,
                  color: _hasValue
                      ? ds.color.globalForegroundPrimary
                      : ds.color.globalForegroundDisabled,
                ),
              ),
              DsText.subheadline(
                _hasValue ? AppFormat.currency : tr.posEnterAmount,
                color: ds.color.globalForegroundTertiary,
              ),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 250),
                opacity: _hasValue ? DsOpacity.o100 : DsOpacity.o0,
                child: IgnorePointer(
                  ignoring: !_hasValue,
                  child: DsChip.common(
                    _note.isNotEmpty ? _note : tr.posAddNote,
                    leading: DsIcon(
                      PhosphorIconsRegular.pencilSimple,
                      size: 16,
                      color: ds.color.globalForegroundSecondary,
                    ),
                    selected: false,
                    onTap: _editNote,
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsetsDirectional.symmetric(
                  horizontal: ds.space.md,
                ),
                child: DsKeypad(
                  onDigit: _press,
                  onBackspace: () => _press('del'),
                  action: PhosphorIconsBold.dot,
                  onAction: () => _press('.'),
                  actionSemanticLabel: '.',
                  backspaceSemanticLabel: tr.delete,
                ),
              ),
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  ds.space.md,
                  0,
                  ds.space.md,
                  ds.space.md,
                ),
                child: DsButton.primary(
                  label: _hasValue
                      ? '${tr.posAddToTicket} · ${AppFormat.money(_value)}'
                      : tr.posAddToTicket,
                  onPressed: _hasValue ? _add : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Owns the note's [TextEditingController] so it is disposed together with the
/// sheet, after the closing animation, never while the field is still built.
class _NoteField extends StatefulWidget {
  const _NoteField({
    required this.initial,
    required this.hint,
    required this.onChanged,
    required this.onSubmitted,
  });

  final String initial;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  State<_NoteField> createState() => _NoteFieldState();
}

class _NoteFieldState extends State<_NoteField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DsTextInput(
      label: widget.hint,
      controller: _controller,
      autofocus: true,
      maxLength: 120,
      textInputAction: TextInputAction.done,
      textCapitalization: TextCapitalization.sentences,
      onChanged: widget.onChanged,
      onSubmitted: (_) => widget.onSubmitted(),
    );
  }
}
