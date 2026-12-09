import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

/// Shows the app's modal sheet: the design-system sheet route with the content
/// floating in an elevated card above the bottom safe area.
Future<T?> showAdaptivePanel<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool showDragHandle = true,
}) {
  return showDsSheet<T>(
    context,
    builder: (sheetContext) => _SheetCard(child: builder(sheetContext)),
  );
}

class _SheetCard extends StatelessWidget {
  const _SheetCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final media = MediaQuery.of(context);

    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          ds.space.md,
          ds.space.md,
          ds.space.md,
          ds.space.md + media.viewInsets.bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.9),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: ds.color.globalBackgroundElevated,
              borderRadius: BorderRadius.circular(ds.radius.xl2),
              boxShadow: DsEffects.shadowDefault(ds.color.shadowDefault),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(ds.radius.xl2),
              child: SingleChildScrollView(
                padding: EdgeInsets.all(ds.space.md),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
