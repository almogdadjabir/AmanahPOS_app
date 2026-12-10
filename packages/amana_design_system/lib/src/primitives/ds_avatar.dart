import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';
import 'ds_text.dart';

enum DsAvatarSize { s, base, m, l, xl, xxl, xxxl, hero }

class DsAvatar extends StatelessWidget {
  const DsAvatar(this.name, {this.image, this.size = DsAvatarSize.base, super.key});

  DsAvatar.base64(this.name, String? data, {this.size = DsAvatarSize.base, super.key})
    : image = _decode(data);

  final String name;
  final ImageProvider? image;
  final DsAvatarSize size;

  double get _diameter => switch (size) {
    DsAvatarSize.s => 32,
    DsAvatarSize.base => 40,
    DsAvatarSize.m => 48,
    DsAvatarSize.l => 54,
    DsAvatarSize.xl => 64,
    DsAvatarSize.xxl => 72,
    DsAvatarSize.xxxl => 86,
    DsAvatarSize.hero => 112,
  };

  String get _initials {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '';
    final first = words.first;
    final letters = words.length > 1
        ? '${first[0]}${words.last[0]}'
        : (first.length > 1 ? first.substring(0, 2) : first);
    return letters.toUpperCase();
  }

  static ImageProvider? _decode(String? data) {
    if (data == null || data.isEmpty) return null;
    final raw = data.contains(',') ? data.split(',').last : data;
    try {
      return MemoryImage(base64Decode(raw));
    } on FormatException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final fallback = Center(child: _label(ds.color.globalForegroundOnAccent));

    return Semantics(
      container: true,
      image: image != null,
      label: name,
      excludeSemantics: true,
      child: Container(
        width: _diameter,
        height: _diameter,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: ds.brand.brandBackgroundPrimary, shape: BoxShape.circle),
        child: image == null
            ? fallback
            : Image(
                image: image!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => fallback,
              ),
      ),
    );
  }

  Widget _label(Color color) => switch (size) {
    DsAvatarSize.s => DsText.subheadline(_initials, color: color, maxLines: 1),
    DsAvatarSize.base || DsAvatarSize.m => DsText.body(_initials, color: color, maxLines: 1),
    DsAvatarSize.l || DsAvatarSize.xl => DsText.title3(_initials, color: color, maxLines: 1),
    DsAvatarSize.xxl || DsAvatarSize.xxxl || DsAvatarSize.hero => DsText.title2(
      _initials,
      color: color,
      maxLines: 1,
    ),
  };
}
