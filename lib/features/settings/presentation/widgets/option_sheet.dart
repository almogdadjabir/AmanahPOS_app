import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

class OptionSheetOption<T> {
  final T value;
  final String title;
  final String? subtitle;

  const OptionSheetOption(this.value, this.title, [this.subtitle]);
}

/// Bottom-sheet card with a title, a trailing action (Save / Done) and a
/// single-choice list. Presentational: the caller owns the selection.
class OptionSheet<T> extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;
  final List<OptionSheetOption<T>> options;
  final T? selected;
  final ValueChanged<T> onSelect;

  const OptionSheet({
    super.key,
    required this.title,
    required this.actionLabel,
    required this.onAction,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Align(
      alignment: Alignment.bottomCenter,
      // Shrink to the card: a full-height root swallows taps above it.
      heightFactor: 1,
      child: Padding(
        padding: EdgeInsets.all(ds.space.md),
        child: Container(
          padding: EdgeInsets.all(ds.space.md),
          decoration: ShapeDecoration(
            color: ds.color.globalBackgroundElevated,
            shape: DsShape.adaptive(
              borderRadius: BorderRadius.circular(ds.radius.xl3),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: ds.space.xs,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DsText.title3(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DsButton.ghost(label: actionLabel, onPressed: onAction),
                ],
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: DsList(
                    hasDivider: true,
                    isTransparent: true,
                    spacing: DsSpace.zero,
                    children: [
                      for (final o in options)
                        DsListItem(
                          onTap: () => onSelect(o.value),
                          state: o.value == selected
                              ? DsListItemState.selected
                              : DsListItemState.normal,
                          trailing: DsListTrailing(
                            variant: DsListTrailingVariant.radio,
                            selected: o.value == selected,
                            onChanged: (_) => onSelect(o.value),
                            semanticLabel: o.title,
                          ),
                          child: o.subtitle == null
                              ? DsListText.oneLine(o.title)
                              : DsListText.twoLine(
                                  o.title,
                                  twoLineType: DsListTextTwoLineType.labelText,
                                  subtitle: o.subtitle,
                                  subtitleMaxLines: 3,
                                ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
