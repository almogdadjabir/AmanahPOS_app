import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/ds_context.dart';

enum DsAlertIcon {
  snowflake('snowflake'),
  checkCircle('check_circle'),
  chatCircleDots('chat_circle_dots');

  const DsAlertIcon(this.asset);

  final String asset;
}

class DsAlertArt extends StatelessWidget {
  const DsAlertArt(this.icon, {super.key});

  final DsAlertIcon icon;

  static const String _package = 'amana_design_system';
  static const double _size = 72;

  @override
  Widget build(BuildContext context) {
    final edge = context.ds.space(_size);

    return SvgPicture.asset(
      'assets/icons/${icon.asset}.svg',
      package: _package,
      width: edge,
      height: edge,
      theme: SvgTheme(currentColor: context.ds.brand.brandForegroundPrimary),
      excludeFromSemantics: true,
    );
  }
}

class DsAlertDialog extends StatelessWidget {
  const DsAlertDialog({
    required this.title,
    required this.actions,
    this.description,
    this.icon,
    this.art,
    this.isCentered = false,
    super.key,
  });

  final String title;
  final List<Widget> actions;
  final String? description;
  final DsAlertIcon? icon;
  final Widget? art;
  final bool isCentered;

  static const List<FontFeature> _prose = [
    FontFeature('ss01'),
    FontFeature.slashedZero(),
    FontFeature.liningFigures(),
    FontFeature.tabularFigures(),
  ];

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final description = this.description;
    final icon = this.icon;
    final art = this.art ?? (icon == null ? null : DsAlertArt(icon));
    final textAlign = isCentered ? TextAlign.center : TextAlign.start;

    return Container(
      padding: EdgeInsets.all(ds.space.md),
      decoration: BoxDecoration(
        color: ds.color.globalBackgroundElevated,
        borderRadius: BorderRadius.circular(ds.radius.xl3),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ds.space.xs,
        children: [
          Flexible(
            child: SingleChildScrollView(
              primary: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: ds.space.xs,
                children: [
                  if (art != null)
                    Align(
                      alignment: isCentered
                          ? AlignmentDirectional.center
                          : AlignmentDirectional.centerStart,
                      child: art,
                    ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      ds.space.xs,
                      ds.space.xs,
                      ds.space.xs,
                      isCentered ? ds.space.xs : ds.space.md,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: ds.space.xs2,
                      children: [
                        Semantics(
                          header: true,
                          headingLevel: 2,
                          namesRoute: defaultTargetPlatform != TargetPlatform.iOS,
                          child: Text(
                            title,
                            textAlign: textAlign,
                            style: (isCentered ? ds.text.title3 : ds.text.headline).copyWith(
                              color: ds.color.globalForegroundPrimary,
                              fontFeatures: _prose,
                            ),
                          ),
                        ),
                        if (description != null)
                          Text(
                            description,
                            textAlign: textAlign,
                            style: ds.text.body.copyWith(
                              color: ds.color.globalForegroundSecondary,
                              fontFeatures: _prose,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (actions.isNotEmpty)
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: ds.space.xs,
              children: actions,
            ),
        ],
      ),
    );
  }
}
