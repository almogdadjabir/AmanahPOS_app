import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/services/notifications/notification_permission.dart';
import 'package:amana_pos/features/fx_pricing/presentation/prompt/fx_prompt_host.dart';
import 'package:amana_pos/features/main_screen/presentation/bloc/navigation_bloc.dart';
import 'package:amana_pos/features/main_screen/presentation/exit_confirm_scope.dart';
import 'package:amana_pos/features/main_screen/presentation/offline_preparation_listener.dart';
import 'package:amana_pos/features/main_screen/presentation/widgets/main_bottom_area.dart';
import 'package:amana_pos/features/main_screen/presentation/widgets/pos_app_bar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  @override
  void initState() {
    super.initState();
    // Ask for notifications only after the user is inside the app.
    // Automated QA runs (--dart-define=QA_AUTOMATION=true) skip the Android
    // system permission box: a Flutter test cannot tap it.
    const qaAutomation = bool.fromEnvironment('QA_AUTOMATION');
    _notifTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && !qaAutomation) requestNotificationPermissionInContext();
    });
  }

  Timer? _notifTimer;

  @override
  void dispose() {
    _notifTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final barWidth = MediaQuery.sizeOf(context).width - ds.space.md * 2;

    return ExitConfirmScope(
      child: OfflinePreparationListener(
        child: FxPromptHost(
          child: DsShell(
            // Tab content scrolls under the bar; the backdrop blurs it.
            navBar: DsNavBar(
              title: '',
              showTitle: false,
              leading: SizedBox(width: barWidth, child: const PosAppBar()),
            ),
            body: BlocBuilder<NavigationBloc, NavigationState>(
              buildWhen: (prev, curr) =>
                  prev.currentFeature != curr.currentFeature,
              builder: (context, state) => state.currentScreen,
            ),
            bottom: const MainBottomArea(),
          ),
        ),
      ),
    );
  }
}
