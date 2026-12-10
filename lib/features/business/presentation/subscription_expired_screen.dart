import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart' hide BusinessStatus;
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Blocks the app when the plan has ended. Cannot be dismissed.
class SubscriptionExpiredScreen extends StatelessWidget {
  const SubscriptionExpiredScreen({super.key});

  static bool _isShowing = false;
  static bool get isShowing => _isShowing;

  static void show(BuildContext context) {
    if (_isShowing) return;
    _isShowing = true;
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => const SubscriptionExpiredScreen(),
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
  }

  static void close(BuildContext context) {
    if (!_isShowing) return;
    _isShowing = false;
    Navigator.of(context, rootNavigator: true).pop();
  }

  static void reset() => _isShowing = false;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    return PopScope(
      // The back button must not dismiss the blocker.
      canPop: false,
      child: DsPage.tab(
        title: tr.obExpiredTitle,
        dock: DsDock(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: ds.space.xs,
            children: [
              DsButton.primary(
                label: tr.obExpiredAction,
                icon: PhosphorIconsRegular.whatsappLogo,
                // TODO(support-number): open the WhatsApp support chat
                // once the real number is known.
                onPressed: () {},
              ),
              DsButton.ghost(
                label: tr.obExpiredSignOut,
                onPressed: () => context.read<AuthBloc>().add(OnLogoutEvent()),
              ),
            ],
          ),
        ),
        bodyBuilder: (context, controller) => Center(
          child: SingleChildScrollView(
            controller: controller,
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom,
            ),
            child: DsEmptyView(
              icon: PhosphorIconsRegular.clock,
              title: tr.obExpiredTitle,
              message: tr.obExpiredBody,
              tone: DsBeautifulIconTone.warning,
            ),
          ),
        ),
      ),
    );
  }
}
