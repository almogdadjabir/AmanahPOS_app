import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/inventory/data/models/responses/expiry_alert_response_dto.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/expiry_bloc.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/expiry_alert_card.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ExpiryAlertsScreen extends StatefulWidget {
  const ExpiryAlertsScreen({super.key});

  @override
  State<ExpiryAlertsScreen> createState() => _ExpiryAlertsScreenState();
}

class _ExpiryAlertsScreenState extends State<ExpiryAlertsScreen> {
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => context.read<ExpiryBloc>().add(const OnExpiryAlertsInitial());

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;

    return DsPage.pushed(
      title: tr.exTitle,
      trailing: DsButton.secondary(
        icon: PhosphorIconsRegular.arrowsClockwise,
        semanticLabel: tr.retry,
        size: DsButtonSize.md,
        onPressed: _load,
      ),
      child: BlocBuilder<ExpiryBloc, ExpiryState>(
        builder: (context, state) {
          if (state.status == ExpiryStatus.loading ||
              state.status == ExpiryStatus.initial) {
            return const _LoadingView();
          }

          if (state.status == ExpiryStatus.failure) {
            return Center(
              child: DsErrorView(
                title: state.error ?? tr.exLoadFailed,
                retryLabel: tr.retry,
                icon: PhosphorIconsRegular.wifiSlash,
                onRetry: _load,
              ),
            );
          }

          if (state.alerts.isEmpty) {
            return Center(
              child: DsEmptyView(
                icon: PhosphorIconsRegular.sealCheck,
                title: tr.exEmptyTitle,
                message: tr.exEmptyBody,
              ),
            );
          }

          return CustomScrollView(
            clipBehavior: Clip.none,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top,
                ),
              ),
              if (state.expired.isNotEmpty) ...[
                _SectionHeader(
                  label: tr.invExpiryExpired,
                  count: state.expired.length,
                  tone: DsBadgeType.negative,
                  icon: PhosphorIconsRegular.warningCircle,
                ),
                _AlertList(items: state.expired),
              ],
              if (state.expiringSoon.isNotEmpty) ...[
                _SectionHeader(
                  label: tr.invExpiryExpiringSoon,
                  count: state.expiringSoon.length,
                  tone: DsBadgeType.warning,
                  icon: PhosphorIconsRegular.shieldWarning,
                ),
                _AlertList(items: state.expiringSoon),
              ],
              SliverToBoxAdapter(
                child: DsGap.v(
                  MediaQuery.paddingOf(context).bottom + ds.space.xl,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AlertList extends StatelessWidget {
  const _AlertList({required this.items});

  final List<ExpiryAlertData> items;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: ds.space.md),
      sliver: SliverList.separated(
        itemCount: items.length,
        separatorBuilder: (_, _) => DsGap.v(ds.space.sm),
        itemBuilder: (context, i) => ExpiryAlertCard(item: items[i]),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final int count;
  final DsBadgeType tone;
  final IconData icon;

  const _SectionHeader({
    required this.label,
    required this.count,
    required this.tone,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final color = tone == DsBadgeType.negative
        ? ds.color.systemNegativeForegroundPrimary
        : ds.color.systemWarningForegroundPrimary;

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        ds.space.md,
        ds.space.md,
        ds.space.md,
        ds.space.sm,
      ),
      sliver: SliverToBoxAdapter(
        child: Row(
          spacing: ds.space.xs,
          children: [
            DsIcon(icon, size: ds.space(18), color: color),
            DsText.headline(label),
            DsBadge.countBasic(count),
          ],
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DsSkeletonScope(
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(
          ds.space.md,
          MediaQuery.paddingOf(context).top + ds.space.md,
          ds.space.md,
          ds.space.md,
        ),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 6,
        separatorBuilder: (_, _) => DsGap.v(ds.space.sm),
        itemBuilder: (_, _) => DsSkeleton(height: 90, radius: ds.radius.xl),
      ),
    );
  }
}
