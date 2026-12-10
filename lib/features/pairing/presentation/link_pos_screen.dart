import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/features/pairing/domain/pairing_service.dart';
import 'package:amana_pos/features/pairing/presentation/till_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';

enum _Phase {
  starting,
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
    this.now = DateTime.now,
  });

  final PairingService? service;
  final String? businessId;
  final Duration pollEvery;

  /// The clock, replaceable in tests.
  final DateTime Function() now;

  @override
  State<LinkPosScreen> createState() => _LinkPosScreenState();
}

class _LinkPosScreenState extends State<LinkPosScreen> {
  late final PairingService _service;
  _Phase _phase = _Phase.starting;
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
    // Opening the screen is the request for a code.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _make();
    });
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
    final name = _deviceName ?? tr.plDeviceFallback;

    Widget digits({bool dim = false}) {
      final code = _code?.code ?? '';
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Padding(
          padding: EdgeInsets.only(top: ds.space(16), bottom: ds.space(6)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: ds.space(8),
              children: [
                for (final ch in code.split(''))
                  Container(
                    width: ds.space(48),
                    height: ds.space(62),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.globalBackgroundElevated,
                      borderRadius: BorderRadius.circular(ds.space(14)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0F000000),
                          offset: Offset(0, 4),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: KitText(
                      ch,
                      size: 28,
                      weight: 600,
                      color: dim ? colors.globalForegroundTertiary : null,
                    ),
                  ),
              ],
            ),
          ),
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

    final List<Widget> body;
    switch (_phase) {
      case _Phase.starting:
      case _Phase.loading:
        body = [DsGap.v(ds.space.xl2), const Center(child: DsSpinner())];
      case _Phase.code:
      case _Phase.choosing:
        final total = _code?.ttlSeconds ?? 300;
        final choosing = _phase == _Phase.choosing;
        final caption = KitText.style(
          context,
          size: 13,
          color: colors.globalForegroundSecondary,
        );
        body = [
          digits(dim: choosing),
          _CountdownBar(
            fraction: (_left / total).clamp(0.0, 1.0),
            isWarning: _left < 60,
          ),
          DsGap.v(ds.space(12)),
          if (choosing)
            Text(tr.tlKeepOpen, textAlign: TextAlign.center, style: caption)
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${tr.plExpiresIn(formatCountdown(_left))} · ',
                  style: caption,
                ),
                DsPressable(
                  onPressed: _make,
                  child: KitText(
                    tr.plNewCode,
                    size: 13,
                    weight: 700,
                    color: ds.brand.brandForegroundPrimary,
                  ),
                ),
              ],
            ),
          DsGap.v(ds.space(12)),
          KitSteps(
            steps: [
              KitStep(
                number: 1,
                title: choosing ? tr.tlCodeTyped : tr.tlCodeTitle,
                detail: choosing ? null : tr.tlCodeSub,
                state: choosing ? KitStepState.done : KitStepState.active,
              ),
              KitStep(
                number: 2,
                title: choosing ? tr.tlNamedConnected(name) : tr.tlConnected,
                detail: choosing ? tr.tlFinish : null,
                state: choosing ? KitStepState.active : KitStepState.pending,
              ),
              KitStep(number: 3, title: tr.tlStepLinked),
            ],
          ),
        ];
      case _Phase.linked:
        body = [
          DsGap.v(ds.space(32)),
          Center(
            child: Container(
              width: ds.space(88),
              height: ds.space(88),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.systemPositiveBackgroundSecondary,
                shape: BoxShape.circle,
              ),
              child: DsIcon(
                PhosphorIconsBold.check,
                size: ds.space(44),
                color: colors.systemPositiveBackgroundPrimary,
              ),
            ),
          ),
          DsGap.v(ds.space(14)),
          KitText(
            tr.plLinked(name),
            size: 17,
            weight: 600,
            align: TextAlign.center,
          ),
          DsGap.v(ds.space(6)),
          KitText(
            tr.tlLinkedSub,
            size: 15,
            align: TextAlign.center,
            color: colors.globalForegroundSecondary,
          ),
          DsGap.v(ds.space(18)),
          KitCard(
            children: [
              KitRow(
                leading: const KitIconTile(PhosphorIconsRegular.desktop),
                title: name,
                subtitle: tr.tlJustLinked,
                subtitleLeading: const TillDot(on: true),
                trailing: const KitCaret(),
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ];
      case _Phase.expired:
      case _Phase.replaced:
        body = [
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
        body = [message(tr.tlLink, tr.plForbidden)];
      case _Phase.failed:
        body = [
          message(tr.tlLink, tr.plError),
          DsButton.primary(label: tr.plTryAgain, onPressed: _make),
        ];
    }

    return DsPage.pushed(
      title: tr.tlLink,
      dock: _phase == _Phase.linked
          ? KitDock(
              label: tr.done,
              onPressed: () => Navigator.of(context).maybePop(),
            )
          : null,
      child: Builder(
        builder: (context) => ListView(
          padding: EdgeInsetsDirectional.fromSTEB(
            ds.space.md,
            DsPage.contentTop(context),
            ds.space.md,
            MediaQuery.paddingOf(context).bottom + ds.space.md,
          ),
          children: body,
        ),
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
    final height = ds.space(8);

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
