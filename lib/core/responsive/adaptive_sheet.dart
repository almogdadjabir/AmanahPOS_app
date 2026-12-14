import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Shows the app's modal sheet: the design-system sheet route with the content
/// floating in an elevated card above the bottom safe area.
///
/// The card pads its content once, with the screen margin, and scrolls it:
/// [builder] adds neither. Tapping above the card closes it unless
/// [dismissible] says otherwise (lock it while work is in flight).
Future<T?> showAdaptivePanel<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  ValueListenable<bool>? dismissible,
}) {
  return showDsSheet<T>(
    context,
    dismissible: dismissible,
    builder: (sheetContext) => _SheetCard(child: builder(sheetContext)),
  );
}

class _SheetCard extends StatelessWidget {
  const _SheetCard({required this.child});

  final Widget child;

  static const double _handleWidth = 36;
  static const double _handleHeight = 5;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final media = MediaQuery.of(context);

    return Align(
      alignment: Alignment.bottomCenter,
      // Shrink to the card: a full-height root swallows taps above it.
      heightFactor: 1,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          ds.space.md,
          0,
          ds.space.md,
          ds.space.md + media.viewInsets.bottom,
        ),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: ds.color.globalBackgroundElevated,
            shape: DsShape.adaptive(
              borderRadius: BorderRadius.circular(ds.radius.xl2),
            ),
          ),
          child: DsClip(
            borderRadius: BorderRadius.circular(ds.radius.xl2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: ds.space.xs),
                Container(
                  key: const ValueKey('sheet-handle'),
                  width: ds.space(_handleWidth),
                  height: ds.space(_handleHeight),
                  decoration: ShapeDecoration(
                    color: ds.color.globalForegroundDisabled,
                    shape: StadiumBorder(),
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(ds.space.md),
                    child: SizedBox(width: double.infinity, child: child),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
