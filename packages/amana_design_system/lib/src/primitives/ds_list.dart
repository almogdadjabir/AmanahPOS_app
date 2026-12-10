import 'dart:math' as math;

import 'dart:ui';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

enum DsListTextLines { one, two, three }

enum DsListTextState { defaultState, accent, destructive, disabled, info, secondary, tertiary }

enum DsListTextTwoLineType { labelText, labelAction, labelBigText, labelValue }

enum DsListTextThreeLineType { labelTextText, labelBigTextWithBadge, labelBigText }

enum DsListItemState { normal, selected, disabled }

enum DsListHeaderSize { small, big }

enum DsListHeaderBigType { titleWithLabel, titleWithSubtitleAndLabel, titleWithTrailingText }

class DsList extends StatelessWidget {
  const DsList({
    required this.children,
    this.header,
    this.spacing = DsSpace.xs,
    this.hasBackground = false,
    this.hasDivider = false,
    this.hasShadow = true,
    this.isTransparent = false,
    super.key,
  }) : assert(!(hasBackground && isTransparent), 'A transparent list has no background');

  final DsListHeader? header;
  final List<Widget> children;
  final double spacing;
  final bool hasBackground;
  final bool hasDivider;
  final bool hasShadow;
  final bool isTransparent;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    // A list in a sheet is flat: see [DsSheetScope].
    final flat = DsSheetScope.of(context);
    final body = _DsListScope(
      isTransparent: isTransparent || flat,
      child: DsListBody(spacing: spacing, hasDivider: hasDivider, children: children),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null) ...[
          // Over a card the title lines up with the row content.
          if (hasBackground && !flat)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: ds.space.md),
              child: header,
            )
          else
            header!,
          // Never glued to the first row, however tight the rows are.
          if (children.isNotEmpty) DsGap.v(ds.space(math.max(spacing, DsSpace.xs))),
        ],
        if (hasBackground && !flat)
          Container(
            decoration: _listBackground(ds, hasShadow: hasShadow),
            foregroundDecoration: _listStroke(ds),
            // A row that paints itself (press, swipe, own fill) keeps the
            // card's rounded top and bottom.
            child: ClipRRect(borderRadius: BorderRadius.circular(ds.radius.xl3), child: body),
          )
        else
          body,
      ],
    );
  }
}

class DsSliverList extends StatelessWidget {
  const DsSliverList.builder({
    required this.itemCount,
    required this.itemBuilder,
    this.spacing = DsSpace.xs,
    this.hasBackground = false,
    this.hasDivider = false,
    this.isTransparent = false,
    this.itemExtent,
    super.key,
  }) : assert(!(hasBackground && isTransparent), 'A transparent list has no background');

  /// Same row height for every item: the list jumps to any offset without
  /// building the rows above (paged windows). Rows then touch; the divider is
  /// drawn inside the row, and [spacing] is not used.
  final double? itemExtent;

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double spacing;
  final bool hasBackground;
  final bool hasDivider;
  final bool isTransparent;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    final flat = DsSheetScope.of(context);
    final isCard = hasBackground && !flat;
    final isInset = !isTransparent && !flat;
    final extent = itemExtent;

    // The first and last rows follow the card's corners. Every row gets the
    // same wrapper (and keeps its key), so one that becomes first or last
    // keeps its state.
    Widget clipped(int index, Widget row, Widget child) {
      if (!isCard) return KeyedSubtree(key: row.key, child: child);
      final first = index == 0;
      final last = index == itemCount - 1;
      final corner = Radius.circular(ds.radius.xl3);
      return KeyedSubtree(
        key: row.key,
        child: ClipRRect(
          clipBehavior: first || last ? Clip.antiAlias : Clip.none,
          borderRadius: BorderRadius.vertical(
            top: first ? corner : Radius.zero,
            bottom: last ? corner : Radius.zero,
          ),
          child: child,
        ),
      );
    }

    final list = _DsListScope(
      isTransparent: isTransparent || flat,
      child: extent == null
          ? SliverList.separated(
              itemCount: itemCount,
              itemBuilder: (context, i) {
                final row = itemBuilder(context, i);
                return clipped(i, row, row);
              },
              separatorBuilder: (_, _) =>
                  _listSeparator(ds, hasDivider: hasDivider, spacing: spacing, isInset: isInset),
            )
          : SliverFixedExtentList(
              itemExtent: extent,
              delegate: SliverChildBuilderDelegate((context, i) {
                final row = itemBuilder(context, i);
                return clipped(
                  i,
                  row,
                  Stack(
                    fit: StackFit.expand,
                    children: [
                      row,
                      if (hasDivider && i != itemCount - 1)
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: _listSeparator(
                            ds,
                            hasDivider: true,
                            spacing: spacing,
                            isInset: isInset,
                          ),
                        ),
                    ],
                  ),
                );
              }, childCount: itemCount),
            ),
    );

    if (!isCard) return list;

    return DecoratedSliver(
      decoration: _listBackground(ds),
      sliver: DecoratedSliver(
        decoration: _listStroke(ds),
        position: DecorationPosition.foreground,
        sliver: list,
      ),
    );
  }
}

class _DsListScope extends InheritedWidget {
  const _DsListScope({required this.isTransparent, required super.child});

  final bool isTransparent;

  static bool isTransparentOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_DsListScope>()?.isTransparent ?? false;

  @override
  bool updateShouldNotify(_DsListScope oldWidget) => isTransparent != oldWidget.isTransparent;
}

class _DsListRowScope extends InheritedWidget {
  const _DsListRowScope({required this.ownsSemantics, required super.child});

  final bool ownsSemantics;

  static bool ownsSemanticsOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_DsListRowScope>()?.ownsSemantics ?? false;

  @override
  bool updateShouldNotify(_DsListRowScope oldWidget) => ownsSemantics != oldWidget.ownsSemantics;
}

BoxDecoration _listBackground(DsTokens ds, {bool hasShadow = true}) => BoxDecoration(
  color: ds.color.globalBackgroundElevated,
  borderRadius: BorderRadius.circular(ds.radius.xl3),
  boxShadow: hasShadow ? DsEffects.shadowDefault(ds.color.shadowDefault) : null,
);

// Transparent outside high contrast; foreground so it never shifts the content.
BoxDecoration _listStroke(DsTokens ds) => BoxDecoration(
  borderRadius: BorderRadius.circular(ds.radius.xl3),
  border: Border.all(color: ds.color.strokeHcOnlyDefault),
);

Widget _listSeparator(
  DsTokens ds, {
  required bool hasDivider,
  required double spacing,
  bool isInset = true,
}) => hasDivider
    ? Padding(
        padding: EdgeInsets.symmetric(horizontal: isInset ? ds.space.md : 0),
        child: const DsDivider(height: 1),
      )
    : DsGap.v(ds.space(spacing));

class DsListHeader extends StatelessWidget {
  const DsListHeader({
    required this.title,
    this.size = DsListHeaderSize.small,
    this.bigType = DsListHeaderBigType.titleWithLabel,
    this.subtitle,
    this.label,
    this.trailingText,
    this.titleMaxLines = 1,
    super.key,
  });

  final String title;
  final int titleMaxLines;
  final DsListHeaderSize size;
  final DsListHeaderBigType bigType;
  final String? subtitle;
  final Widget? label;
  final String? trailingText;

  @override
  Widget build(BuildContext context) {
    return switch (size) {
      DsListHeaderSize.small => _buildSmallHeader(context),
      DsListHeaderSize.big => _buildBigHeader(context),
    };
  }

  Widget _buildSmallHeader(BuildContext context) {
    final ds = context.ds;

    return Semantics(
      header: true,
      headingLevel: 2,
      child: DsText.headline(
        title,
        color: ds.color.globalForegroundPrimary,
        maxLines: titleMaxLines,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildBigHeader(BuildContext context) {
    final ds = context.ds;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: _buildBigTitle(context)),
        if (label != null &&
            (bigType == DsListHeaderBigType.titleWithLabel ||
                bigType == DsListHeaderBigType.titleWithSubtitleAndLabel)) ...[
          DsGap.h(ds.space.xs),
          label!,
        ],
        if (bigType == DsListHeaderBigType.titleWithTrailingText && trailingText != null) ...[
          DsGap.h(ds.space.xs),
          DsText.headline(
            trailingText!,
            color: ds.color.globalForegroundPrimary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }

  Widget _buildBigTitle(BuildContext context) {
    final ds = context.ds;

    final titleWidget = Semantics(
      header: true,
      headingLevel: 2,
      child: DsText.title3(
        title,
        color: ds.color.globalForegroundPrimary,
        maxLines: titleMaxLines,
        overflow: TextOverflow.ellipsis,
      ),
    );

    if (bigType != DsListHeaderBigType.titleWithSubtitleAndLabel) {
      return titleWidget;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        titleWidget,
        if (subtitle != null)
          DsText.subheadline(
            subtitle!,
            color: ds.color.globalForegroundSecondary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }
}

class DsListBody extends StatelessWidget {
  const DsListBody({
    required this.children,
    this.spacing = DsSpace.xs,
    this.hasDivider = false,
    super.key,
  });

  final List<Widget> children;
  final double spacing;
  final bool hasDivider;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < children.length; index++) ...[
          if (index > 0)
            _listSeparator(
              ds,
              hasDivider: hasDivider,
              spacing: spacing,
              isInset: !_DsListScope.isTransparentOf(context),
            ),
          children[index],
        ],
      ],
    );
  }
}

class DsListItem extends StatelessWidget {
  const DsListItem({
    required this.child,
    this.leading,
    this.details,
    this.trailing,
    this.state = DsListItemState.normal,
    this.onTap,
    this.semanticLabel,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.minRowHeight,
    super.key,
  });

  final Widget child;
  final CrossAxisAlignment crossAxisAlignment;
  // Figma's one-line value rows (label + trailing text) are 44 tall.
  final double? minRowHeight;
  final Widget? leading;
  final Widget? details;
  final Widget? trailing;
  final DsListItemState state;
  final VoidCallback? onTap;
  final String? semanticLabel;

  static const double minHeight = 60;

  bool? get _enabled => state == DsListItemState.disabled ? false : (onTap == null ? null : true);

  bool get _selected => state == DsListItemState.selected;

  bool get _isChoice {
    final trailing = this.trailing;
    return trailing is DsListTrailing && trailing.variant == DsListTrailingVariant.checkmark;
  }

  bool get _checkmarked => _isChoice && (trailing! as DsListTrailing).selected;

  bool get _hugsContent {
    final trailing = this.trailing;
    if (leading != null) return false;
    if (trailing == null) return true;
    return trailing is DsListTrailing &&
        (trailing.variant == DsListTrailingVariant.text1Line ||
            trailing.variant == DsListTrailingVariant.text2Line);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final palette = _palette(ds);
    final isTransparent = _DsListScope.isTransparentOf(context);

    return Semantics(
      container: true,
      button: onTap != null,
      enabled: _enabled,
      selected: _selected || _checkmarked,
      inMutuallyExclusiveGroup: _isChoice ? true : null,
      label: semanticLabel,
      child: DsPressable(
        onPressed: state == DsListItemState.disabled ? null : onTap,
        child: Opacity(
          opacity: state == DsListItemState.disabled ? DsOpacity.o40 : DsOpacity.o100,
          child: Container(
            constraints: BoxConstraints(
              minHeight: ds.space(minRowHeight ?? (_hugsContent ? 0 : minHeight)),
            ),
            padding: EdgeInsets.symmetric(horizontal: isTransparent ? 0 : ds.space.md),
            decoration: BoxDecoration(
              // A flat sheet row marks selection with its colours and
              // control only: a fill with no padding crowds the text.
              color: isTransparent && (!_selected || DsSheetScope.of(context))
                  ? null
                  : palette.background,
              borderRadius: BorderRadius.circular(ds.radius.xl3),
            ),
            child: Row(
              crossAxisAlignment: crossAxisAlignment,
              children: [
                if (leading != null) ...[leading!, DsGap.h(ds.space.md)],
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      child,
                      if (details != null) ...[DsGap.v(ds.space.sm), details!],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  DsGap.h(ds.space.xs),
                  _DsListRowScope(ownsSemantics: _enabled != null, child: trailing!),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  _Palette _palette(DsTokens ds) {
    final color = ds.color;
    final brand = ds.brand;

    return switch (state) {
      DsListItemState.normal => _Palette(
        background: color.globalBackgroundElevated,
        foreground: color.globalForegroundPrimary,
        secondaryForeground: color.globalForegroundSecondary,
      ),
      DsListItemState.selected => _Palette(
        background: brand.brandBackgroundSecondary,
        foreground: brand.brandForegroundPrimary,
        secondaryForeground: brand.brandForegroundSecondary,
      ),
      DsListItemState.disabled => _Palette(
        background: color.globalBackgroundElevated,
        foreground: color.globalForegroundPrimary,
        secondaryForeground: color.globalForegroundSecondary,
      ),
    };
  }
}

class DsListText extends StatelessWidget {
  const DsListText.oneLine(
    this.title, {
    this.state = DsListTextState.defaultState,
    this.badge,
    this.titleMaxLines = 1,
    super.key,
  }) : subtitle = null,
       action = null,
       bigText = null,
       description = null,
       twoLineType = null,
       threeLineType = null,
       subtitleMaxLines = 1,
       lines = DsListTextLines.one;

  const DsListText.twoLine(
    this.title, {
    required this.twoLineType,
    this.subtitle,
    this.action,
    this.bigText,
    this.state = DsListTextState.defaultState,
    this.badge,
    this.titleMaxLines = 1,
    this.subtitleMaxLines = 1,
    super.key,
  }) : description = null,
       threeLineType = null,
       lines = DsListTextLines.two;

  const DsListText.threeLine(
    this.title, {
    required this.threeLineType,
    this.subtitle,
    this.description,
    this.bigText,
    this.state = DsListTextState.defaultState,
    this.badge,
    super.key,
  }) : action = null,
       twoLineType = null,
       titleMaxLines = 1,
       subtitleMaxLines = 1,
       lines = DsListTextLines.three;

  final String title;
  final String? subtitle;
  final Widget? action;
  final String? bigText;
  final String? description;
  final DsListTextLines lines;
  final DsListTextTwoLineType? twoLineType;
  final DsListTextThreeLineType? threeLineType;
  final DsListTextState state;
  final Widget? badge;
  final int titleMaxLines;
  final int subtitleMaxLines;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    final titleColor = switch (state) {
      DsListTextState.defaultState => ds.color.globalForegroundPrimary,
      DsListTextState.accent => ds.color.systemPositiveForegroundSecondary,
      DsListTextState.destructive => ds.color.systemNegativeForegroundSecondary,
      DsListTextState.disabled => ds.color.globalForegroundDisabled,
      DsListTextState.info => ds.color.systemInfoForegroundSecondary,
      DsListTextState.secondary => ds.color.globalForegroundSecondary,
      DsListTextState.tertiary => ds.color.globalForegroundTertiary,
    };

    final pad = lines == DsListTextLines.one ? ds.space.sm : ds.space.xs;

    return Opacity(
      opacity: state == DsListTextState.disabled ? DsOpacity.o40 : DsOpacity.o100,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: pad),
        child: switch (lines) {
          DsListTextLines.one => _buildOneLineContent(context, titleColor),
          DsListTextLines.two => _buildTwoLineContent(context, titleColor),
          DsListTextLines.three => _buildThreeLineContent(context, titleColor),
        },
      ),
    );
  }

  Widget _buildOneLineContent(BuildContext context, Color titleColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Flexible(
          child: DsText.headline(
            title,
            color: titleColor,
            maxLines: titleMaxLines,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (badge != null) ...[DsGap.h(context.ds.space.xs), badge!],
      ],
    );
  }

  Widget _buildTwoLineContent(BuildContext context, Color titleColor) {
    final ds = context.ds;
    final resolvedTitleColor = switch (twoLineType) {
      DsListTextTwoLineType.labelBigText => ds.color.globalForegroundTertiary,
      DsListTextTwoLineType.labelValue => ds.color.globalForegroundSecondary,
      _ => titleColor,
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DsText.headline(
          title,
          color: resolvedTitleColor,
          maxLines: titleMaxLines,
          overflow: TextOverflow.ellipsis,
        ),
        DsGap.v(ds.space.xs2),
        _buildTwoLineValue(context),
      ],
    );
  }

  Widget _buildTwoLineValue(BuildContext context) {
    final ds = context.ds;

    switch (twoLineType!) {
      case DsListTextTwoLineType.labelText:
        return DsText.headline(
          subtitle!,
          color: ds.color.globalForegroundSecondary,
          maxLines: subtitleMaxLines,
          overflow: TextOverflow.ellipsis,
        );

      case DsListTextTwoLineType.labelAction:
        return action!;

      case DsListTextTwoLineType.labelValue:
        return DsText.headline(
          subtitle!,
          color: ds.color.globalForegroundPrimary,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );

      case DsListTextTwoLineType.labelBigText:
        return DsText.title3(
          bigText!,
          color: ds.color.globalForegroundPrimary,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
    }
  }

  Widget _buildThreeLineContent(BuildContext context, Color titleColor) {
    final ds = context.ds;

    final isBigText =
        threeLineType == DsListTextThreeLineType.labelBigText ||
        threeLineType == DsListTextThreeLineType.labelBigTextWithBadge;

    final resolvedTitleColor = isBigText ? ds.color.globalForegroundSecondary : titleColor;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DsText.headline(
          title,
          color: resolvedTitleColor,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        DsGap.v(ds.space.xs2),
        _buildThreeLineValue(context),
      ],
    );
  }

  Widget _buildThreeLineValue(BuildContext context) {
    final ds = context.ds;

    switch (threeLineType!) {
      case DsListTextThreeLineType.labelTextText:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DsText.headline(
              subtitle!,
              color: ds.color.globalForegroundSecondary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            DsGap.v(ds.space.xs2),
            DsText.caption2(
              description!,
              color: ds.color.globalForegroundSecondary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        );

      case DsListTextThreeLineType.labelBigTextWithBadge:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DsText.title3(
              bigText!,
              color: ds.color.globalForegroundPrimary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (badge != null) ...[DsGap.v(ds.space.xs), badge!],
          ],
        );

      case DsListTextThreeLineType.labelBigText:
        return DsText.title3(
          bigText!,
          color: ds.color.globalForegroundPrimary,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
    }
  }
}

enum DsListLeadingType { step, cards, image, avatar, flag, icon, glyph }

enum DsListCardState { unblocked, blocked }

enum DsListStepVariant { actual, upcoming, passed }

enum DsListImageVariant { icon, picture, picSmall }

enum DsListAvatarVariant { image, logo }

class DsListStep {
  const DsListStep({required this.variant, this.child});

  final DsListStepVariant variant;
  final Widget? child;
}

class DsListLeading extends StatelessWidget {
  const DsListLeading({
    required this.type,
    this.steps,
    this.children = const [],
    this.child,
    this.imageVariant,
    this.avatarVariant,
    this.image,
    this.size = DsSpace.xl4,
    this.isBlocked = false,
    super.key,
  }) : glyph = null,
       glyphColor = null;

  const DsListLeading.glyph(IconData this.glyph, {Color? color, super.key})
    : type = DsListLeadingType.glyph,
      glyphColor = color,
      steps = null,
      children = const [],
      child = null,
      imageVariant = null,
      avatarVariant = null,
      image = null,
      size = DsSpace.xl4,
      isBlocked = false;

  const DsListLeading.glyphChild(Widget this.child, {super.key})
    : type = DsListLeadingType.glyph,
      glyph = null,
      glyphColor = null,
      steps = null,
      children = const [],
      imageVariant = null,
      avatarVariant = null,
      image = null,
      size = DsSpace.xl4,
      isBlocked = false;

  static const double glyphSize = 32;
  static const double _glyphTop = 14;

  final DsListLeadingType type;
  final List<DsListStep>? steps;
  final List<Widget> children;
  final Widget? child;
  final DsListImageVariant? imageVariant;
  final DsListAvatarVariant? avatarVariant;
  final ImageProvider? image;
  final double size;
  final bool isBlocked;
  final IconData? glyph;
  final Color? glyphColor;

  @override
  Widget build(BuildContext context) {
    return switch (type) {
      DsListLeadingType.glyph => _buildGlyph(context),
      DsListLeadingType.step => _buildStep(context),
      DsListLeadingType.cards => _buildCards(context),
      DsListLeadingType.image => buildImage(context),
      DsListLeadingType.avatar => buildAvatar(context),
      DsListLeadingType.flag => buildFlag(context),
      DsListLeadingType.icon => buildIcon(context),
    };
  }

  Widget _buildGlyph(BuildContext context) {
    final ds = context.ds;
    return SizedBox(
      width: ds.space(glyphSize),
      height: ds.space(DsListItem.minHeight),
      child: Padding(
        padding: EdgeInsets.only(top: ds.space(_glyphTop)),
        child: Align(
          alignment: Alignment.topCenter,
          child: glyph == null
              ? SizedBox.square(dimension: ds.space(glyphSize), child: child)
              : DsPlainIcon(
                  glyph,
                  size: ds.space(glyphSize),
                  color: glyphColor ?? ds.color.globalForegroundSecondary,
                ),
        ),
      ),
    );
  }

  Widget buildFlag(BuildContext context) {
    final ds = context.ds;
    return ClipRRect(
      borderRadius: BorderRadius.circular(ds.radius.full),
      child: SizedBox(width: ds.space(32), height: ds.space(32), child: child),
    );
  }

  Widget buildIcon(BuildContext context) {
    final space = context.ds.space(48);
    return SizedBox(width: space, height: space, child: child);
  }

  Widget _buildStep(BuildContext context) {
    final ds = context.ds;
    final stepItems = steps ?? const <DsListStep>[];

    if (stepItems.isEmpty) {
      return const SizedBox.shrink();
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < stepItems.length; i++)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: ds.space.md),
            child: _StepItem(variant: stepItems[i].variant),
          ),
      ],
    );
  }

  Widget _buildCards(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DsListCard(state: DsListCardState.unblocked),
        DsGap.h(context.ds.space.xs),
        DsListCard(state: DsListCardState.blocked),
      ],
    );
  }

  Widget buildImage(BuildContext context) {
    assert(imageVariant != null, 'imageVariant is required when type is DsListLeadingType.image');

    return switch (imageVariant!) {
      DsListImageVariant.icon => buildImageIcon(context),
      DsListImageVariant.picture => buildPicture(context, small: false),
      DsListImageVariant.picSmall => buildPicture(context, small: true),
    };
  }

  Widget buildImageIcon(BuildContext context) {
    final ds = context.ds;

    return Container(
      width: ds.space(72),
      height: ds.space(72),
      decoration: BoxDecoration(
        color: ds.brand.brandBackgroundSecondary,
        borderRadius: BorderRadius.circular(ds.radius.lg),
      ),
      alignment: Alignment.center,
      child: IconTheme(
        data: IconThemeData(color: ds.brand.brandForegroundPrimary, size: ds.space.xl3),
        child: child!,
      ),
    );
  }

  Widget buildPicture(BuildContext context, {required bool small}) {
    final ds = context.ds;
    final size = ds.space(small ? 60.0 : 72.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(ds.radius.lg),
      child: SizedBox(
        width: size,
        height: size,
        child: image != null ? Image(image: image!, fit: BoxFit.cover) : child,
      ),
    );
  }

  Widget buildAvatar(BuildContext context) {
    assert(
      avatarVariant != null,
      'avatarVariant is required when type is DsListLeadingType.avatar',
    );

    return switch (avatarVariant!) {
      DsListAvatarVariant.image => buildAvatarImage(context),
      DsListAvatarVariant.logo => buildAvatarLogo(context),
    };
  }

  Widget buildAvatarImage(BuildContext context) {
    return ClipOval(
      child: SizedBox(
        width: 48,
        height: 48,
        child: image != null ? Image(image: image!, fit: BoxFit.cover) : child,
      ),
    );
  }

  Widget buildAvatarLogo(BuildContext context) {
    final ds = context.ds;

    return ClipOval(
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(color: ds.color.systemInfoBackgroundSecondary),
        alignment: Alignment.center,
        child: SizedBox(width: 26, height: 26, child: child),
      ),
    );
  }
}

class DsListCard extends StatelessWidget {
  const DsListCard({required this.state, super.key});

  final DsListCardState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final blocked = state == DsListCardState.blocked;

    return ClipRRect(
      borderRadius: BorderRadius.circular(context.ds.radius.md),
      child: Stack(
        alignment: Alignment.center,
        children: [
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: blocked ? 2 : 0, sigmaY: blocked ? 2 : 0),
            child: Container(
              width: 48,
              height: 30,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: [
                    ds.color.accentAmanaBackgroundSecondary,
                    ds.color.accentAmanaBackgroundPrimary,
                  ],
                ),
                borderRadius: BorderRadius.circular(context.ds.radius.md),
              ),
            ),
          ),
          if (blocked)
            DsPlainIcon(
              PhosphorIconsFill.lock,
              size: context.ds.space.lg,
              color: ds.color.globalForegroundOnAccent,
            ),
        ],
      ),
    );
  }
}

class _StepItem extends StatelessWidget {
  const _StepItem({required this.variant});

  final DsListStepVariant variant;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final isUpcoming = variant == DsListStepVariant.upcoming;

    final color = isUpcoming ? ds.color.globalForegroundSecondary : ds.brand.brandBackgroundPrimary;

    return SizedBox(
      width: context.ds.space.xl3,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepCircle(variant: variant),
          Container(width: context.ds.space.xs2, height: context.ds.space.xl4, color: color),
        ],
      ),
    );
  }
}

class _StepCircle extends StatelessWidget {
  const _StepCircle({required this.variant});

  final DsListStepVariant variant;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    switch (variant) {
      case DsListStepVariant.upcoming:
        return DsPlainIcon(
          PhosphorIconsFill.nut,
          size: context.ds.space.xl3,
          color: ds.color.globalBackgroundInverseMuted,
        );

      case DsListStepVariant.actual:
        return Container(
          width: context.ds.space.xl3,
          height: context.ds.space.xl3,
          decoration: BoxDecoration(shape: BoxShape.circle, color: ds.brand.brandBackgroundPrimary),
          child: Center(
            child: Container(
              width: context.ds.space.sm,
              height: context.ds.space.sm,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ds.color.globalBackgroundElevated,
              ),
            ),
          ),
        );

      case DsListStepVariant.passed:
        return Container(
          width: context.ds.space.xl3,
          height: context.ds.space.xl3,
          decoration: BoxDecoration(shape: BoxShape.circle, color: ds.brand.brandBackgroundPrimary),
          child: DsPlainIcon(
            PhosphorIconsFill.checkFat,
            size: context.ds.space.md,
            color: ds.color.globalBackgroundElevated,
          ),
        );
    }
  }
}

class DsListTrailing extends StatelessWidget {
  const DsListTrailing({
    required this.variant,
    this.text,
    this.secondaryText,
    this.amount,
    this.currency,
    this.type,
    this.cashbackIcon,
    this.actionLabel,
    this.expanded = false,
    this.selected = false,
    this.isBold = false,
    this.onTap,
    this.onChanged,
    this.semanticLabel,
    super.key,
  });

  final DsListTrailingVariant variant;
  final String? text;
  final String? secondaryText;
  final String? amount;
  final String? currency;
  final Text2LineType? type;
  final Widget? cashbackIcon;
  final String? actionLabel;
  final bool expanded;
  final bool selected;
  final bool isBold;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final child = switch (variant) {
      DsListTrailingVariant.text1Line => Text1Line(text: text ?? '', isBold: isBold),
      DsListTrailingVariant.text2Line =>
        type == Text2LineType.balance
            ? Text2Line.balance(title: text ?? '', amount: amount ?? '')
            : Text2Line.cashback(
                title: text ?? '',
                amount: amount ?? '',
                cashbackIcon: cashbackIcon,
              ),
      DsListTrailingVariant.switchControl => _Switch(selected: selected, onChanged: onChanged),
      DsListTrailingVariant.action => _Action(label: actionLabel ?? '', onTap: onTap),
      DsListTrailingVariant.chevron => _Chevron(onTap: onTap),
      DsListTrailingVariant.expandCollapse => _ExpandCollapse(expanded: expanded, onTap: onTap),
      DsListTrailingVariant.radio => _Radio(selected: selected, onChanged: onChanged),
      DsListTrailingVariant.checkbox => _CheckBox(selected: selected, onChanged: onChanged),
      DsListTrailingVariant.checkmark => _Checkmark(selected: selected),
    };

    final rowOwnsSemantics = semanticLabel == null && _DsListRowScope.ownsSemanticsOf(context);
    final isEnabled = rowOwnsSemantics ? null : onChanged != null;

    return switch (variant) {
      DsListTrailingVariant.text1Line ||
      DsListTrailingVariant.text2Line ||
      DsListTrailingVariant.chevron =>
        semanticLabel == null
            ? child
            : Semantics(container: true, label: semanticLabel, child: child),
      DsListTrailingVariant.switchControl => Semantics(
        container: semanticLabel != null,
        toggled: selected,
        enabled: isEnabled,
        label: semanticLabel,
        excludeSemantics: rowOwnsSemantics,
        child: child,
      ),
      DsListTrailingVariant.checkbox => Semantics(
        container: semanticLabel != null,
        checked: selected,
        enabled: isEnabled,
        label: semanticLabel,
        excludeSemantics: rowOwnsSemantics,
        child: child,
      ),
      DsListTrailingVariant.radio => Semantics(
        container: semanticLabel != null,
        checked: selected,
        inMutuallyExclusiveGroup: true,
        enabled: isEnabled,
        label: semanticLabel,
        excludeSemantics: rowOwnsSemantics,
        child: child,
      ),
      DsListTrailingVariant.expandCollapse => Semantics(
        container: true,
        button: true,
        expanded: expanded,
        label: semanticLabel ?? DsStringsScope.of(context).expand,
        child: child,
      ),
      DsListTrailingVariant.action => Semantics(
        container: true,
        label: semanticLabel,
        child: child,
      ),
      // The row speaks for it: see [DsListItem].
      DsListTrailingVariant.checkmark => ExcludeSemantics(child: child),
    };
  }
}

enum DsListTrailingVariant {
  text1Line,
  text2Line,
  switchControl,
  action,
  chevron,
  expandCollapse,
  checkbox,
  radio,

  /// The iOS single-choice mark: a tick on the chosen row, nothing on the
  /// others. The row is the control, so give it the `onTap`.
  checkmark,
}

class Text1Line extends StatelessWidget {
  const Text1Line({required this.text, required this.isBold, super.key});

  final String text;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return isBold
        ? DsText.headline(
            text,
            color: ds.color.globalForegroundPrimary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          )
        : DsText.body(
            text,
            color: ds.color.globalForegroundPrimary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
  }
}

enum Text2LineType { balance, cashback }

class Text2Line extends StatelessWidget {
  const Text2Line.balance({required this.title, required this.amount, super.key})
    : type = Text2LineType.balance,
      cashbackIcon = null;

  const Text2Line.cashback({
    required this.title,
    required this.amount,
    required this.cashbackIcon,
    super.key,
  }) : type = Text2LineType.cashback;

  final String title;
  final Text2LineType type;
  final String amount;
  final Widget? cashbackIcon;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    if (type == Text2LineType.balance) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          DsText.subheadline(
            title,
            color: ds.color.globalForegroundSecondary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          DsText.headline(
            amount,
            color: ds.color.globalForegroundPrimary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        DsText.headline(
          amount,
          color: ds.color.globalForegroundPrimary,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            cashbackIcon!,
            DsGap.h(context.ds.space.xs2),
            DsText.subheadline(
              title,
              color: ds.color.accentPinkForegroundPrimary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ],
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({required this.selected, required this.onChanged});

  final bool selected;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return GestureDetector(
      onTap: onChanged == null ? null : () => onChanged!(!selected),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 64,
        height: 28,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: selected ? ds.brand.brandBackgroundPrimary : ds.color.globalBackgroundMuted,
          borderRadius: BorderRadius.circular(100),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 150),
          alignment: selected ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
          child: Container(
            width: 39,
            height: 24,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(100),
              color: ds.color.globalForegroundOnAccent,
            ),
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return DsButton.primary(label: label, onPressed: onTap, size: DsButtonSize.md);
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsPressable(
      onPressed: onTap,
      child: DsPlainIcon(
        Directionality.of(context) == TextDirection.rtl
            ? PhosphorIconsBold.caretLeft
            : PhosphorIconsBold.caretRight,
        size: ds.space(16),
        color: ds.color.globalForegroundSecondary,
      ),
    );
  }
}

class _ExpandCollapse extends StatelessWidget {
  const _ExpandCollapse({required this.expanded, required this.onTap});

  final bool expanded;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsPressable(
      onPressed: onTap,
      child: DsPlainIcon(
        PhosphorIconsFill.caretUpDown,
        size: 24,
        color: ds.color.globalForegroundSecondary,
      ),
    );
  }
}

class _Checkmark extends StatelessWidget {
  const _Checkmark({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final size = ds.space(20);

    // The slot stays when unselected, so titles never reflow on a pick.
    return SizedBox(
      width: size,
      height: size,
      child: selected
          ? DsPlainIcon(PhosphorIconsBold.check, size: size, color: ds.brand.brandForegroundPrimary)
          : null,
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected, required this.onChanged});

  final bool selected;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsPressable(
      onPressed: onChanged == null ? null : () => onChanged!(!selected),
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? ds.color.globalBackgroundElevated : null,
          border: Border.all(color: ds.brand.brandBackgroundPrimary, width: selected ? 8 : 1.5),
        ),
      ),
    );
  }
}

class _CheckBox extends StatelessWidget {
  const _CheckBox({required this.selected, required this.onChanged});

  final bool selected;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return GestureDetector(
      onTap: onChanged == null ? null : () => onChanged!(!selected),
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: selected ? ds.brand.brandBackgroundPrimary : null,
          border: Border.all(color: ds.brand.brandBackgroundPrimary, width: 1.5),
          borderRadius: BorderRadius.circular(context.ds.radius.full),
        ),
        child: selected
            ? DsPlainIcon(
                PhosphorIconsFill.checkFat,
                size: 18,
                color: ds.color.globalForegroundOnAccent,
              )
            : null,
      ),
    );
  }
}

class DsListDetails extends StatelessWidget {
  const DsListDetails({required this.label, this.value, this.trailing, super.key});

  final String label;
  final String? value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: DsText.caption2(
            label,
            color: ds.color.globalForegroundSecondary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (value != null) ...[
          DsGap.h(context.ds.space.xs),
          DsText.caption2(
            value!,
            color: ds.color.globalForegroundPrimary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        if (trailing != null) ...[DsGap.h(context.ds.space.xs), trailing!],
      ],
    );
  }
}

class DsEmptyState extends StatelessWidget {
  const DsEmptyState({
    required this.icon,
    required this.iconButton,
    required this.message,
    required this.actionLabel,
    this.onAction,
    super.key,
  });

  final Widget icon;
  final IconData iconButton;
  final String message;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: context.ds.space.xl,
        vertical: context.ds.space.xl4,
      ),
      decoration: BoxDecoration(
        color: ds.color.globalBackgroundElevated,
        borderRadius: BorderRadius.circular(context.ds.radius.xl3),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          DsGap.v(context.ds.space.xs),
          DsText.body(message, color: ds.color.globalForegroundTertiary),
          DsGap.v(context.ds.space.md),
          DsButton.primary(icon: iconButton, label: actionLabel, onPressed: onAction),
        ],
      ),
    );
  }
}

class _Palette {
  const _Palette({
    required this.background,
    required this.foreground,
    required this.secondaryForeground,
  });

  final Color background;
  final Color foreground;
  final Color secondaryForeground;
}
