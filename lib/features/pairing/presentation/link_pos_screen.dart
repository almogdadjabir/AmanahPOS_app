import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/pairing/domain/pairing_service.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';

enum _Phase {
  intro,
  loading,
  code,
  choosing,
  linked,
  expired,
  replaced,
  rateLimited,
  offline,
  forbidden,
  failed,
}

String formatCountdown(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// Owner/manager makes the 6-digit code the desktop till types. Online only.
class LinkPosScreen extends StatefulWidget {
  const LinkPosScreen({
    super.key,
    this.service,
    this.businessId,
    this.pollEvery = const Duration(seconds: 3),
    this.scan,
    this.now = DateTime.now,
  });

  final PairingService? service;
  final String? businessId;
  final Duration pollEvery;

  /// Returns the scanned text (null = cancelled). Default opens the camera.
  final Future<String?> Function(BuildContext context)? scan;

  /// The clock, replaceable in tests.
  final DateTime Function() now;

  @override
  State<LinkPosScreen> createState() => _LinkPosScreenState();
}

class _LinkPosScreenState extends State<LinkPosScreen> {
  late final PairingService _service;
  _Phase _phase = _Phase.intro;
  PairingCode? _code;
  String? _deviceName;
  int _left = 0;
  DateTime? _endsAt;
  Timer? _tick;
  Timer? _poll;
  bool _polling = false;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? getIt<PairingService>();
  }

  @override
  void dispose() {
    _stopTimers();
    super.dispose();
  }

  void _stopTimers() {
    _tick?.cancel();
    _poll?.cancel();
    _tick = null;
    _poll = null;
  }

  Future<void> _scan() async {
    final tr = context.tr;
    final navigator = Navigator.of(context);
    while (mounted) {
      final raw = widget.scan != null
          ? await widget.scan!(context)
          : await navigator.pushNamed<String>(
              RouteStrings.barcodeScannerScreen,
            );
      if (!mounted || raw == null) return;
      if (PairingService.isLinkDeviceCode(raw)) {
        return _make();
      }
      GlobalSnackBar.showError(message: tr.plNotDesktopQr);
    }
  }

  Future<void> _make() async {
    // A second tap while a code is being made must not create another.
    if (_phase == _Phase.loading) return;
    _stopTimers();
    setState(() => _phase = _Phase.loading);
    try {
      final c = await _service.create(businessId: widget.businessId);
      if (!mounted) return;
      _code = c;
      _deviceName = null;
      _endsAt = widget.now().add(Duration(seconds: c.ttlSeconds));
      _left = c.ttlSeconds;
      setState(() => _phase = _Phase.code);
      _tick = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
      _poll = Timer.periodic(widget.pollEvery, (_) => _check());
    } on PairingException catch (e) {
      if (!mounted) return;
      setState(
        () => _phase = switch (e.failure) {
          PairingFailure.rateLimited => _Phase.rateLimited,
          PairingFailure.offline => _Phase.offline,
          PairingFailure.forbidden => _Phase.forbidden,
          PairingFailure.other => _Phase.failed,
        },
      );
    } catch (_) {
      // Never leave the spinner up on an unexpected failure.
      if (mounted) setState(() => _phase = _Phase.failed);
    }
  }

  void _onTick() {
    final end = _endsAt;
    if (end == null || !mounted) return;
    final left = end.difference(widget.now()).inSeconds;
    if (left <= 0 && _phase == _Phase.code) {
      _stopTimers();
      setState(() {
        _left = 0;
        _phase = _Phase.expired;
      });
    } else {
      setState(() => _left = left);
    }
  }

  Future<void> _check() async {
    final c = _code;
    if (c == null || _polling) return;
    _polling = true;
    try {
      final p = await _service.status(c.pairingId);
      if (!mounted || _code != c) return;
      switch (p.status) {
        case PairingStatus.pending:
          break;
        case PairingStatus.choosing:
          setState(() {
            _deviceName = p.deviceName;
            _phase = _Phase.choosing;
          });
        case PairingStatus.used:
          _stopTimers();
          setState(() {
            _deviceName = p.deviceName ?? _deviceName;
            _phase = _Phase.linked;
          });
        case PairingStatus.expired:
          _stopTimers();
          setState(() => _phase = _Phase.expired);
        case PairingStatus.replaced:
          _stopTimers();
          setState(() => _phase = _Phase.replaced);
      }
    } on PairingException {
      // A missed check is fine: the next one tries again.
    } finally {
      _polling = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final colors = ds.color;

    Widget digits({bool dim = false}) {
      final code = _code?.code ?? '';
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: ds.space.xs2,
          children: [
            for (final ch in code.split(''))
              DecoratedBox(
                decoration: BoxDecoration(
                  color: dim
                      ? colors.globalBackgroundMuted
                      : colors.globalBackgroundElevated,
                  borderRadius: BorderRadius.circular(ds.radius.md),
                  border: Border.all(color: colors.globalBackgroundMuted),
                ),
                child: SizedBox(
                  width: ds.space(40),
                  height: ds.space(52),
                  child: Center(
                    child: DsText.title2(
                      ch,
                      color: dim
                          ? colors.globalForegroundSecondary
                          : colors.globalForegroundPrimary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    Widget message(String title, String body) => Padding(
      padding: EdgeInsets.symmetric(vertical: ds.space.xl),
      child: Column(
        spacing: ds.space.xs,
        children: [
          DsText.title3(title, align: TextAlign.center),
          DsText.callout(
            body,
            align: TextAlign.center,
            color: colors.globalForegroundSecondary,
          ),
        ],
      ),
    );

    final name = _deviceName ?? tr.plDeviceFallback;
    final List<Widget> body;
    switch (_phase) {
      case _Phase.intro:
        body = [
          message(tr.plIntro, tr.plIntroSub),
          for (final s in [tr.plStep1, tr.plStep2, tr.plStep3])
            Padding(
              padding: EdgeInsets.only(bottom: ds.space.xs),
              child: DsText.callout(s),
            ),
          DsGap.v(ds.space.md),
          DsButton.primary(label: tr.plScan, onPressed: _scan),
          DsGap.v(ds.space.xs),
          DsButton.secondary(label: tr.plShow, onPressed: _make),
        ];
      case _Phase.loading:
        body = [DsGap.v(ds.space.xl2), const Center(child: DsSpinner())];
      case _Phase.code:
      case _Phase.choosing:
        final total = _code?.ttlSeconds ?? 300;
        body = [
          DsGap.v(ds.space.md),
          digits(dim: _phase == _Phase.choosing),
          DsGap.v(ds.space.sm),
          _CountdownBar(
            fraction: (_left / total).clamp(0.0, 1.0),
            isWarning: _left < 60,
          ),
          DsGap.v(ds.space.xs),
          DsText.footnote(
            tr.plExpiresIn(formatCountdown(_left)),
            align: TextAlign.center,
            color: colors.globalForegroundSecondary,
          ),
          DsGap.v(ds.space.md),
          if (_phase == _Phase.code)
            DsInlineAlert.info(message: tr.plWaiting)
          else
            DsInlineAlert.info(
              title: tr.plChoosing,
              message: tr.plChoosingBody(name),
            ),
          DsGap.v(ds.space.md),
          DsButton.secondary(label: tr.plNewCode, onPressed: _make),
        ];
      case _Phase.linked:
        body = [
          message(tr.plLinked(name), tr.plLinkedBody),
          DsButton.primary(
            label: tr.done,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          DsGap.v(ds.space.xs),
          DsButton.secondary(label: tr.plLinkAnother, onPressed: _make),
        ];
      case _Phase.expired:
      case _Phase.replaced:
        body = [
          DsGap.v(ds.space.md),
          digits(dim: true),
          DsGap.v(ds.space.md),
          DsInlineAlert.warning(
            message: _phase == _Phase.expired ? tr.plExpired : tr.plReplaced,
          ),
          DsGap.v(ds.space.md),
          DsButton.primary(label: tr.plNewCode, onPressed: _make),
        ];
      case _Phase.rateLimited:
        body = [
          message(tr.plTooMany, tr.plTooManyBody),
          DsButton.secondary(
            label: tr.back,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ];
      case _Phase.offline:
        body = [
          message(tr.plOffline, tr.plOfflineBody),
          DsButton.primary(label: tr.plTryAgain, onPressed: _make),
        ];
      case _Phase.forbidden:
        body = [message(tr.plTitle, tr.plForbidden)];
      case _Phase.failed:
        body = [
          message(tr.plTitle, tr.plError),
          DsButton.primary(label: tr.plTryAgain, onPressed: _make),
        ];
    }

    return DsPage.pushed(
      title: tr.plTitle,
      child: ListView(
        padding: EdgeInsetsDirectional.fromSTEB(
          ds.space.md,
          MediaQuery.paddingOf(context).top + ds.space.md,
          ds.space.md,
          MediaQuery.viewPaddingOf(context).bottom + ds.space.md,
        ),
        children: body,
      ),
    );
  }
}

/// Time left on the code: a thin track that turns to the warning colour in
/// the last minute.
class _CountdownBar extends StatelessWidget {
  const _CountdownBar({required this.fraction, required this.isWarning});

  final double fraction;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final height = ds.space.xs;

    return ClipRRect(
      borderRadius: BorderRadius.circular(ds.radius.full),
      child: SizedBox(
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(color: ds.color.globalBackgroundMuted),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: fraction,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: isWarning
                      ? ds.color.systemWarningForegroundPrimary
                      : ds.brand.brandBackgroundPrimary,
                ),
                child: SizedBox(height: height),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
