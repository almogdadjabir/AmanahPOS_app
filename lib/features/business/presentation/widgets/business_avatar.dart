import 'dart:typed_data';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/receipt/data/business_logo_store.dart';
import 'package:flutter/widgets.dart';

/// The business as a circle: its logo (read through [BusinessLogoStore], so it
/// is kept on the phone and still shows offline) or its initials when it has
/// none or while it loads.
class BusinessAvatar extends StatefulWidget {
  const BusinessAvatar({
    required this.name,
    required this.logoUrl,
    this.size = DsAvatarSize.base,
    super.key,
  });

  final String? name;
  final String? logoUrl;
  final DsAvatarSize size;

  /// One store for the whole app: pictures live on disk, this only avoids
  /// building a client per widget.
  static final BusinessLogoStore store = BusinessLogoStore();

  @override
  State<BusinessAvatar> createState() => _BusinessAvatarState();
}

class _BusinessAvatarState extends State<BusinessAvatar> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(BusinessAvatar old) {
    super.didUpdateWidget(old);
    if (old.logoUrl != widget.logoUrl) _load();
  }

  Future<void> _load() async {
    final url = widget.logoUrl?.trim();
    if (url == null || url.isEmpty) {
      if (_bytes != null) setState(() => _bytes = null);
      return;
    }
    final bytes = await BusinessAvatar.store.load(url);
    if (!mounted || widget.logoUrl?.trim() != url) return;
    setState(() => _bytes = bytes);
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    return DsAvatar(
      (widget.name ?? '').trim(),
      image: bytes == null ? null : MemoryImage(bytes),
      size: widget.size,
    );
  }
}
