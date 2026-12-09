import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';
import 'ds_text.dart';

/// Large title with an optional one-line subtitle and trailing control, as at
/// the top of a tab root. Put it first in the scroll content; [DsPage.tab]
/// fades the small nav-bar title in once it scrolls away.
class DsLargeTitle extends StatelessWidget {
  const DsLargeTitle({required this.title, this.subtitle, this.trailing, super.key});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Padding(
      padding: EdgeInsetsDirectional.only(top: ds.space.xs2, bottom: ds.space.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: DsText.largeTitle(title, maxLines: 2, overflow: TextOverflow.ellipsis),
                ),
                if (subtitle != null) ...[
                  SizedBox(height: ds.space(2)),
                  DsText.subheadline(
                    subtitle!,
                    color: ds.color.globalForegroundSecondary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[SizedBox(width: ds.space.sm), trailing!],
        ],
      ),
    );
  }
}
