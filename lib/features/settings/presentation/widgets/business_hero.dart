import 'dart:typed_data';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/receipt/data/business_logo_store.dart';
import 'package:flutter/widgets.dart';

/// The business as a contact card: its logo (kept on the phone after the first
/// download, so it still shows offline) or its initials, and its name.
class BusinessHero extends StatefulWidget {
  final String? name;
  final String? logoUrl;

  const BusinessHero({super.key, required this.name, required this.logoUrl});

  /// One store for the whole screen: the pictures live on disk.
  static final BusinessLogoStore _store = BusinessLogoStore();

  @override
  State<BusinessHero> createState() => _BusinessHeroState();
}

class _BusinessHeroState extends State<BusinessHero> {
  ImageProvider? _image;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(BusinessHero old) {
    super.didUpdateWidget(old);
    if (old.logoUrl != widget.logoUrl) _load();
  }

  Future<void> _load() async {
    final url = widget.logoUrl?.trim();
    if (url == null || url.isEmpty) {
      if (_image != null) setState(() => _image = null);
      return;
    }
    final Uint8List? bytes = await BusinessHero._store.load(url);
    if (!mounted || widget.logoUrl?.trim() != url) return;
    setState(() => _image = bytes == null ? null : MemoryImage(bytes));
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final title = (widget.name ?? '').trim();

    return Column(
      spacing: ds.space.sm,
      children: [
        DsAvatar(
          title.isEmpty ? '?' : title,
          image: _image,
          size: DsAvatarSize.xxxl,
        ),
        if (title.isNotEmpty)
          DsText.title2(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            align: TextAlign.center,
          ),
      ],
    );
  }
}
