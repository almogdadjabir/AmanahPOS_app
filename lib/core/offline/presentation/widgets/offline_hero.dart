import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/motion/motion.dart';
import 'package:flutter/widgets.dart';

class OfflineHero extends StatefulWidget {
  const OfflineHero({super.key});

  @override
  State<OfflineHero> createState() => _OfflineHeroState();
}

class _OfflineHeroState extends State<OfflineHero>
    with SingleTickerProviderStateMixin {
  static const Duration _period = Duration(milliseconds: 1400);
  static const double _floatDistance = 6;

  late final AnimationController _controller;
  late final Animation<double> _float;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(vsync: this, duration: _period);

    _float = Tween<double>(
      begin: -_floatDistance,
      end: _floatDistance,
    ).animate(CurvedAnimation(parent: _controller, curve: DsMotion.fade));

    // Motion is read once at init: the setting changes at most once per
    // session and the widget is remounted when the screen is re-entered.
    if (Motion.on) {
      _controller.repeat(reverse: true);
    } else {
      // Rest centered (Tween midpoint => 0 offset) and never spin.
      _controller.value = 0.5;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final outer = ds.space(132);
    final inner = ds.space(82);
    final badge = ds.space(30);

    return AnimatedBuilder(
      animation: _float,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, ds.space(_float.value)),
          child: child,
        );
      },
      child: Container(
        width: outer,
        height: outer,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: ds.brand.brandBackgroundSecondary,
          boxShadow: DsEffects.shadowDefault(ds.color.shadowDefault),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: inner,
              height: inner,
              decoration: BoxDecoration(
                color: ds.color.globalBackgroundElevated,
                shape: BoxShape.circle,
              ),
            ),
            DsIcon(
              PhosphorIconsRegular.cloudArrowUp,
              size: 44,
              color: ds.brand.brandForegroundPrimary,
            ),
            PositionedDirectional(
              end: ds.space(26),
              bottom: ds.space(28),
              child: Container(
                width: badge,
                height: badge,
                decoration: BoxDecoration(
                  color: ds.color.systemPositiveBackgroundPrimary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: ds.color.globalBackgroundElevated,
                    width: ds.space.xs2 - 1,
                  ),
                ),
                child: Center(
                  child: DsIcon(
                    PhosphorIconsRegular.lightning,
                    size: 16,
                    color: ds.color.globalForegroundOnAccent,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
