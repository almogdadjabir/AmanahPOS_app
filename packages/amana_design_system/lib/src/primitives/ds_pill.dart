import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';
import 'ds_pressable.dart';
import 'ds_spinner.dart';

enum DsPillTone { elevated, brand, muted, negative }

enum DsPillSize { sm, md }

class DsPill extends StatelessWidget {
  const DsPill(
    this.label, {
    this.tone = DsPillTone.elevated,
    this.size = DsPillSize.sm,
    this.shadow = false,
    this.onTap,
    this.loading = false,
    super.key,
  });

  final String label;
  final DsPillTone tone;
  final DsPillSize size;
  final bool shadow;
  final VoidCallback? onTap;
  final bool loading;

  static const Key spinnerKey = Key('ds_pill_spinner');

  static const List<FontFeature> _figures = [FontFeature.tabularFigures()];

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final (bg, ink) = switch (tone) {
      DsPillTone.elevated => (ds.color.globalBackgroundElevated, ds.color.globalForegroundPrimary),
      DsPillTone.brand => (ds.brand.brandBackgroundSecondary, ds.brand.brandForegroundSecondary),
      DsPillTone.muted => (ds.color.globalBackgroundMuted, ds.color.globalForegroundSecondary),
      DsPillTone.negative => (
        ds.color.globalBackgroundElevated,
        ds.color.systemNegativeForegroundPrimary,
      ),
    };
    final small = size == DsPillSize.sm;
    final pill = Container(
      height: ds.space(small ? 32 : 40),
      padding: EdgeInsets.symmetric(horizontal: ds.space.sm),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(ds.radius.full),
        boxShadow: shadow
            ? const [BoxShadow(color: Color(0x0F000000), offset: Offset(0, 1), blurRadius: 6)]
            : null,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: loading ? 0 : 1,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: (small ? ds.text.footnote : ds.text.subheadline).copyWith(
                color: ink,
                fontWeight: FontWeight.w600,
                fontFeatures: _figures,
              ),
            ),
          ),
          if (loading)
            SizedBox.square(
              key: spinnerKey,
              dimension: ds.space(16),
              child: DsSpinner(color: ink),
            ),
        ],
      ),
    );
    if (loading) return Semantics(label: label, child: pill);
    if (onTap == null) return pill;
    return Semantics(
      container: true,
      button: true,
      child: DsPressable(onPressed: onTap, child: pill),
    );
  }
}
