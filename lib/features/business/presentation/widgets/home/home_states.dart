import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_card.dart';
import 'package:amana_pos/features/main_screen/data/app_feature.dart';
import 'package:amana_pos/features/main_screen/presentation/bloc/navigation_bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Skeleton in the final layout while the first summary loads.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsSkeletonScope(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeCard(
            padding: EdgeInsets.all(ds.space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: ds.space.sm,
              children: [
                DsSkeleton.line(width: ds.space(90)),
                DsSkeleton(height: ds.space(44), width: ds.space(220)),
                DsSkeleton(height: ds.space(78)),
              ],
            ),
          ),
          const HomeSectionLabel(' '),
          HomeCard(
            padding: EdgeInsets.all(ds.space.md),
            child: Column(
              spacing: ds.space.md,
              children: [
                DsSkeleton(height: ds.space.xs),
                const DsSkeleton.line(width: double.infinity),
                const DsSkeleton.line(width: double.infinity),
              ],
            ),
          ),
          const HomeSectionLabel(' '),
          HomeCard(
            padding: EdgeInsets.all(ds.space.md),
            child: Column(
              spacing: ds.space.sm,
              children: [
                for (var i = 0; i < 3; i++)
                  Row(
                    spacing: ds.space.sm,
                    children: [
                      DsSkeleton(
                        height: ds.space(40),
                        width: ds.space(40),
                        radius: ds.radius.md,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: ds.space.xs,
                          children: [
                            DsSkeleton.line(width: ds.space(150)),
                            DsSkeleton.line(width: ds.space(70)),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Zero state under the hero card: invites the first sale.
class HomeEmptyCard extends StatelessWidget {
  const HomeEmptyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    return Padding(
      padding: EdgeInsets.only(top: ds.space.sm),
      child: HomeCard(
        padding: EdgeInsets.all(ds.space.xl),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            spacing: ds.space.xs,
            children: [
              DsText.headline(tr.homeNoSalesTitle, align: TextAlign.center),
              DsText.subheadline(
                tr.homeNoSalesBody,
                color: ds.color.globalForegroundSecondary,
                align: TextAlign.center,
              ),
              DsGap.v(ds.space.xs),
              DsButton.primary(
                label: tr.homeStartSelling,
                onPressed: () => context.read<NavigationBloc>().add(
                  const NavigationFeatureSelected(AppFeature.pos),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
