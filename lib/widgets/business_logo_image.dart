import 'dart:typed_data';

import 'package:amana_pos/features/receipt/data/business_logo_store.dart';
import 'package:flutter/material.dart';

/// The business logo picture. Read through [BusinessLogoStore], so it is kept
/// on the phone after the first download and still shows offline. While it
/// loads, or when there is none, [fallback] is drawn; the picture fades in
/// (not at all with "reduce motion").
class BusinessLogoImage extends StatefulWidget {
  const BusinessLogoImage({
    super.key,
    required this.url,
    required this.fallback,
    this.fit = BoxFit.contain,
  });

  final String? url;
  final WidgetBuilder fallback;
  final BoxFit fit;

  /// One store for the whole app: the pictures live on disk, this only avoids
  /// building a client per widget.
  static final BusinessLogoStore store = BusinessLogoStore();

  @override
  State<BusinessLogoImage> createState() => _BusinessLogoImageState();
}

class _BusinessLogoImageState extends State<BusinessLogoImage> {
  Uint8List? _bytes;
  String? _loadedFor;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(BusinessLogoImage old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) _load();
  }

  Future<void> _load() async {
    final url = widget.url?.trim();
    if (url == null || url.isEmpty) {
      if (_bytes != null) setState(() => _bytes = null);
      return;
    }
    if (_loadedFor == url && _bytes != null) return;
    final bytes = await BusinessLogoImage.store.load(url);
    if (!mounted || widget.url?.trim() != url) return;
    setState(() {
      _bytes = bytes;
      _loadedFor = url;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : const Duration(milliseconds: 220),
      child: bytes == null
          ? KeyedSubtree(
              key: const ValueKey('fallback'),
              child: widget.fallback(context),
            )
          : Image.memory(
              bytes,
              key: ValueKey(bytes.length),
              fit: widget.fit,
              gaplessPlayback: true,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (ctx, _, _) => widget.fallback(ctx),
            ),
    );
  }
}
