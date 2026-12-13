import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/core/fx/fx_service.dart';
import 'package:amana_pos/core/permissions/app_permissions.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'fx_prompt_cubit.dart';
import 'fx_rate_sheet.dart';

/// Mounted once in the main shell. When the app opens, and each time it comes
/// back from the background, it asks [FxService] whether today's dollar rate
/// is still needed and, if so, opens the rate sheet. Cashiers never get one:
/// the host is not even built for them.
class FxPromptHost extends StatelessWidget {
  const FxPromptHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthBloc, AppUserRole>(
      (b) => b.state.permissions.role,
    );
    if (role != AppUserRole.owner && role != AppUserRole.manager) return child;
    return _Host(child: child);
  }
}

class _Host extends StatefulWidget {
  const _Host({required this.child});

  final Widget child;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with WidgetsBindingObserver {
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    if (_checking || !mounted) return;
    _checking = true;
    final cubit = FxPromptCubit(
      service: getIt<FxService>(),
      clock: getIt<BusinessClock>(),
    );
    try {
      await cubit.load();
      if (!mounted || !cubit.state.show) return;
      await showFxRateSheet(context, cubit);
    } catch (_) {
      // The prompt is a convenience: never break the shell.
    } finally {
      _checking = false;
      await cubit.close();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
