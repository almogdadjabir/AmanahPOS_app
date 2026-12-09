import 'dart:typed_data';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/receipt/data/business_logo_store.dart';
import 'package:flutter/widgets.dart';

/// The business logo as a design-system avatar. The picture is read through
/// [BusinessLogoStore], so it is kept on the phone after the first download
/// and still shows offline; until it arrives the initials are drawn.
class PinBrandAvatar extends StatefulWidget {
  const PinBrandAvatar({
    super.key,
    required this.name,
    required this.logoUrl,
    this.size = DsAvatarSize.xxl,
  });

  final String name;
  final String? logoUrl;
  final DsAvatarSize size;

  static final BusinessLogoStore _store = BusinessLogoStore();

  @override
  State<PinBrandAvatar> createState() => _PinBrandAvatarState();
}

class _PinBrandAvatarState extends State<PinBrandAvatar> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(PinBrandAvatar old) {
    super.didUpdateWidget(old);
    if (old.logoUrl != widget.logoUrl) _load();
  }

  Future<void> _load() async {
    final url = widget.logoUrl?.trim();
    if (url == null || url.isEmpty) {
      if (_bytes != null) setState(() => _bytes = null);
      return;
    }
    final bytes = await PinBrandAvatar._store.load(url);
    if (!mounted || widget.logoUrl?.trim() != url) return;
    setState(() => _bytes = bytes);
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    return DsAvatar(
      widget.name,
      size: widget.size,
      image: bytes == null ? null : MemoryImage(bytes),
    );
  }
}
