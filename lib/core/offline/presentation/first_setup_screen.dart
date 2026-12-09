import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/offline/presentation/bloc/offline_status_bloc.dart';
import 'package:amana_pos/core/sync/bootstrap/bootstrapper.dart';
import 'package:amana_pos/core/sync/sync_engine.dart' show SyncBlockReason;
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Blocking first-setup host (spec 2026-11-16 phase 2, section 5). Shown by
/// `OfflinePreparationListener` while the signed-in scope was never
/// bootstrapped; closed when the final bootstrap transaction commits. Same
/// dialog-on-root-navigator slot the legacy "preparing offline" screen used.
class FirstSetupScreen {
  static bool isShowing = false;
  static const Duration _fade = Duration(milliseconds: 360);

  static Future<void> show(BuildContext context) async {
    if (isShowing) return;
    isShowing = true;

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: context.tr.fsTitle,
      useRootNavigator: true,
      transitionDuration: _fade,
      pageBuilder: (_, _, _) => BlocProvider.value(
        value: getIt<OfflineStatusBloc>(),
        child: const FirstSetupBody(),
      ),
      transitionBuilder: (_, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: DsMotion.fade),
        child: child,
      ),
    );

    isShowing = false;
  }

  static void close(BuildContext context) {
    if (!isShowing) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    if (navigator.canPop()) navigator.pop();
    isShowing = false;
  }

  static void reset() => isShowing = false;
}

/// Bloc-wired page: retry -> [OnOfflineStatusRefreshRequested]; sign out
/// -> the app's existing [OnLogoutEvent] (review I1: a blocked first setup
/// must never trap the user). The logout gate passes in practice (no sale
/// is possible before setup, so the outbox is empty); when it refuses, its
/// own message is shown here.
class FirstSetupBody extends StatelessWidget {
  const FirstSetupBody({super.key, this.authBloc});

  /// Defaults to the app's [AuthBloc] singleton.
  final AuthBloc? authBloc;

  @override
  Widget build(BuildContext context) {
    final auth = authBloc ?? getIt<AuthBloc>();
    return PopScope(
      canPop: false,
      child: BlocListener<AuthBloc, AuthState>(
        bloc: auth,
        listenWhen: (p, c) =>
            c.authStatus == AuthStatus.failure &&
            c.responseError != null &&
            (p.authStatus != c.authStatus ||
                p.responseError != c.responseError),
        listener: (context, state) {
          GlobalSnackBar.showError(message: state.responseError!);
        },
        child: BlocBuilder<OfflineStatusBloc, OfflineStatusState>(
          buildWhen: (p, c) => p.setupStatus != c.setupStatus,
          builder: (context, state) => FirstSetupView(
            status: state.setupStatus,
            onRetry: () => context.read<OfflineStatusBloc>().add(
              const OnOfflineStatusRefreshRequested(),
            ),
            onSignOut: () => auth.add(const OnLogoutEvent(localOnly: true)),
          ),
        ),
      ),
    );
  }
}

/// The user-facing steps; each groups feed entities in bootstrap order
/// ([Bootstrapper.entityOrder]), so a step is done once the run moved past
/// its last entity.
enum FirstSetupStep {
  business(['business', 'shop'], PhosphorIconsRegular.storefront),
  catalog(['category', 'product'], PhosphorIconsRegular.package),
  people([
    'vendor',
    'customer',
    'user',
    'subscription',
    'bankak_account',
  ], PhosphorIconsRegular.users),
  stock(['stock', 'expiry_batch'], PhosphorIconsRegular.stack),
  history([
    'sale',
    'refund',
    'inbound',
    'notification',
  ], PhosphorIconsRegular.receipt);

  const FirstSetupStep(this.entities, this.icon);

  final List<String> entities;
  final IconData icon;

  String label(AppLocalizations tr) => switch (this) {
    FirstSetupStep.business => tr.fsStepBusiness,
    FirstSetupStep.catalog => tr.fsStepCatalog,
    FirstSetupStep.people => tr.fsStepPeople,
    FirstSetupStep.stock => tr.fsStepStock,
    FirstSetupStep.history => tr.fsStepHistory,
  };

  int get _lastOrder => entities
      .map(Bootstrapper.entityOrder.indexOf)
      .reduce((a, b) => a > b ? a : b);
}

enum _StepState { waiting, current, done }

/// Pure first-setup page (testable without the bloc).
class FirstSetupView extends StatelessWidget {
  const FirstSetupView({
    super.key,
    required this.status,
    required this.onRetry,
    required this.onSignOut,
  });

  static const retryKey = ValueKey('fs-retry');
  static const signOutKey = ValueKey('fs-sign-out');

  final FirstSetupStatus status;
  final VoidCallback onRetry;

  /// Way out of a blocking setup (wrong account, server never ready).
  final VoidCallback onSignOut;

  bool get _canRetry => switch (status.phase) {
    FirstSetupPhase.required ||
    FirstSetupPhase.blockedOffline ||
    FirstSetupPhase.blockedServer ||
    FirstSetupPhase.blockedAccount => true,
    _ => false,
  };

  _StepState _stepState(FirstSetupStep step) {
    if (status.phase == FirstSetupPhase.done) return _StepState.done;
    if (!status.isRunning) return _StepState.waiting;
    final current = Bootstrapper.entityOrder.indexOf(status.entity ?? '');
    if (current < 0) return _StepState.waiting;
    if (step.entities.contains(status.entity)) return _StepState.current;
    return step._lastOrder < current ? _StepState.done : _StepState.waiting;
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    final subtitle = switch (status.phase) {
      FirstSetupPhase.running => tr.fsSubRunning,
      FirstSetupPhase.done => tr.fsImagesDownloading,
      FirstSetupPhase.blockedAccount => tr.fsSubBlockedAccount,
      _ => tr.fsSubRequired,
    };

    final hasDockContent = _canRetry || status.blocksApp;

    return DsPage.tab(
      title: tr.fsTitle,
      // An empty dock still paints its background and padding, which reads
      // as a bare bar for nothing: only build one when it has a button.
      dock: !hasDockContent
          ? null
          : DsDock(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: ds.space.xs,
                children: [
                  if (_canRetry)
                    status.phase == FirstSetupPhase.required
                        ? DsButton.secondary(
                            key: retryKey,
                            label: tr.fsRetry,
                            icon: PhosphorIconsRegular.arrowsClockwise,
                            onPressed: onRetry,
                          )
                        : DsButton.primary(
                            key: retryKey,
                            label: tr.fsRetry,
                            icon: PhosphorIconsRegular.arrowsClockwise,
                            onPressed: onRetry,
                          ),
                  if (status.blocksApp)
                    DsButton.ghost(
                      key: signOutKey,
                      label: tr.fsSignOut,
                      onPressed: onSignOut,
                    ),
                ],
              ),
            ),
      bodyBuilder: (context, controller) => ListView(
        controller: controller,
        // The nav bar floats over the body (it doesn't reserve space), so
        // the body has to clear its full height itself, not just the raw
        // status-bar inset.
        padding: EdgeInsets.fromLTRB(
          ds.space.md,
          DsNavBar.heightOf(context) + ds.space.md,
          ds.space.md,
          ds.space.md,
        ),
        children: [
          Center(heightFactor: 1, child: _Header(phase: status.phase)),
          DsGap.v(ds.space.xl),
          DsText.title2(
            status.phase == FirstSetupPhase.done ? tr.fsDoneTitle : tr.fsTitle,
            align: TextAlign.center,
          ),
          DsGap.v(ds.space.xs),
          DsText.callout(
            subtitle,
            align: TextAlign.center,
            color: ds.color.globalForegroundSecondary,
          ),
          if (status.phase == FirstSetupPhase.blockedOffline)
            _Notice(
              isDanger: false,
              title: tr.fsOfflineTitle,
              body: tr.fsOfflineBody,
            ),
          if (status.phase == FirstSetupPhase.blockedServer)
            _Notice(
              isDanger: true,
              title: tr.fsServerTitle,
              body: tr.fsServerBody,
            ),
          if (status.phase == FirstSetupPhase.blockedAccount)
            _accountNotice(tr, status.blockReason),
          DsGap.v(ds.space.xl),
          if (status.isRunning && status.count > 0) ...[
            _ProgressBar(value: status.index / status.count),
            DsGap.v(ds.space.md),
          ],
          DsList(
            hasBackground: true,
            hasDivider: true,
            children: [
              for (final (i, step) in FirstSetupStep.values.indexed)
                _StepRow(
                  index: i,
                  step: step,
                  state: _stepState(step),
                  detail: _stepState(step) == _StepState.current
                      ? '${tr.fsStepOf(status.index + 1, status.count)}'
                            ' · ${tr.fsRowsSaved(status.rowsApplied)}'
                      : null,
                ),
            ],
          ),
          if (status.phase != FirstSetupPhase.done) ...[
            DsGap.v(ds.space.md),
            DsText.footnote(
              tr.fsResumeNote,
              align: TextAlign.center,
              color: ds.color.globalForegroundTertiary,
            ),
          ],
        ],
      ),
    );
  }
}

/// F7: the session/account reason behind a [FirstSetupPhase.blockedAccount]
/// (sign-out stays offered below it).
Widget _accountNotice(AppLocalizations tr, SyncBlockReason? reason) {
  final (String title, String body) = switch (reason) {
    SyncBlockReason.accountDisabled => (
      tr.fsAccountDisabledTitle,
      tr.fsAccountDisabledBody,
    ),
    SyncBlockReason.deviceRevoked => (
      tr.fsDeviceRevokedTitle,
      tr.fsDeviceRevokedBody,
    ),
    SyncBlockReason.noSession => (tr.fsNoSessionTitle, tr.fsNoSessionBody),
    _ => (tr.fsTokenExpiredTitle, tr.fsTokenExpiredBody),
  };
  return _Notice(isDanger: true, title: title, body: body);
}

class _Header extends StatelessWidget {
  const _Header({required this.phase});

  final FirstSetupPhase phase;

  @override
  Widget build(BuildContext context) {
    // One calm, static mark for every phase: no bobbing, no badge. The
    // progress bar below already carries the sense of ongoing motion.
    final (IconData icon, DsBeautifulIconTone tone) = switch (phase) {
      FirstSetupPhase.blockedOffline => (
        PhosphorIconsRegular.wifiSlash,
        DsBeautifulIconTone.warning,
      ),
      FirstSetupPhase.blockedServer || FirstSetupPhase.blockedAccount => (
        PhosphorIconsRegular.warningCircle,
        DsBeautifulIconTone.negative,
      ),
      FirstSetupPhase.done => (
        PhosphorIconsRegular.check,
        DsBeautifulIconTone.positive,
      ),
      _ => (PhosphorIconsRegular.cloudArrowUp, DsBeautifulIconTone.brand),
    };
    return DsBeautifulIcon(icon, tone: tone, size: DsBeautifulIconSize.lg);
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.isDanger,
    required this.title,
    required this.body,
  });

  final bool isDanger;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: context.ds.space.md),
      child: isDanger
          ? DsInlineAlert.negative(title: title, message: body)
          : DsInlineAlert.warning(title: title, message: body),
    );
  }
}

/// Determinate progress track built from tokens (the design system has no
/// linear progress component yet).
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});

  final double value;

  static const double _height = 6;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return ClipRRect(
      borderRadius: BorderRadius.circular(ds.radius.full),
      child: Container(
        height: ds.space(_height),
        color: ds.brand.brandBackgroundSecondary,
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: value.clamp(0.0, 1.0),
          child: ColoredBox(
            color: ds.brand.brandBackgroundPrimary,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.index,
    required this.step,
    required this.state,
    this.detail,
  });

  final int index;
  final FirstSetupStep step;
  final _StepState state;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final title = step.label(context.tr);

    // Not a picker: "selected" would read as a row the user chose. The icon
    // colour and trailing spinner already say which step is running, so
    // every row keeps the plain, unselected background.
    final row = DsListItem(
      leading: DsListLeading.glyph(
        step.icon,
        color: switch (state) {
          _StepState.done => ds.color.systemPositiveForegroundPrimary,
          _StepState.current => ds.brand.brandForegroundPrimary,
          _StepState.waiting => ds.color.globalForegroundTertiary,
        },
      ),
      trailing: switch (state) {
        _StepState.done => DsIcon(
          PhosphorIconsRegular.check,
          size: 18,
          color: ds.color.systemPositiveForegroundPrimary,
        ),
        _StepState.current => SizedBox(
          width: ds.space(16),
          height: ds.space(16),
          child: const DsSpinner(),
        ),
        _StepState.waiting => null,
      },
      child: detail == null
          ? DsListText.oneLine(title)
          : DsListText.twoLine(
              title,
              twoLineType: DsListTextTwoLineType.labelText,
              subtitle: detail,
            ),
    );
    return switch (state) {
      _StepState.current => KeyedSubtree(
        key: const ValueKey('fs-step-current'),
        child: row,
      ),
      _StepState.done => KeyedSubtree(
        key: ValueKey('fs-step-done-$index'),
        child: row,
      ),
      _StepState.waiting => KeyedSubtree(
        key: ValueKey('fs-step-waiting-$index'),
        child: row,
      ),
    };
  }
}
