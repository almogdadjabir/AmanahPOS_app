import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';

enum DsRichTextRole { headline, body, callout, subheadline, footnote, caption1 }

/// One run of a [DsRichText]. [onTap] makes it a link; [isAccent] paints it in
/// the brand ink (links are accent by default).
class DsTextSpan {
  const DsTextSpan(this.text, {this.onTap, this.isAccent, this.isStrong = false});

  final String text;
  final VoidCallback? onTap;
  final bool? isAccent;
  final bool isStrong;
}

/// Inline mixed text (plain + links + emphasis) in a design-system role.
/// The only way for a screen to show a sentence with a link in the middle.
class DsRichText extends StatefulWidget {
  const DsRichText({
    required this.spans,
    this.role = DsRichTextRole.body,
    this.color,
    this.align,
    this.maxLines,
    super.key,
  });

  final List<DsTextSpan> spans;
  final DsRichTextRole role;
  final Color? color;
  final TextAlign? align;
  final int? maxLines;

  @override
  State<DsRichText> createState() => _DsRichTextState();
}

class _DsRichTextState extends State<DsRichText> {
  final List<TapGestureRecognizer> _recognizers = [];

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final base = switch (widget.role) {
      DsRichTextRole.headline => ds.text.headline,
      DsRichTextRole.body => ds.text.body,
      DsRichTextRole.callout => ds.text.callout,
      DsRichTextRole.subheadline => ds.text.subheadline,
      DsRichTextRole.footnote => ds.text.footnote,
      DsRichTextRole.caption1 => ds.text.caption1,
    };
    final ink = widget.color ?? ds.color.globalForegroundPrimary;
    final accent = ds.brand.brandForegroundPrimary;

    _disposeRecognizers();
    final children = <InlineSpan>[];
    for (final span in widget.spans) {
      final isAccent = span.isAccent ?? span.onTap != null;
      TapGestureRecognizer? recognizer;
      if (span.onTap != null) {
        recognizer = TapGestureRecognizer()..onTap = span.onTap;
        _recognizers.add(recognizer);
      }
      children.add(
        TextSpan(
          text: span.text,
          recognizer: recognizer,
          style: TextStyle(
            color: isAccent ? accent : ink,
            fontWeight: span.isStrong || isAccent ? FontWeight.w600 : null,
          ),
        ),
      );
    }

    return Text.rich(
      TextSpan(
        style: base.copyWith(color: ink),
        children: children,
      ),
      textAlign: widget.align,
      maxLines: widget.maxLines,
    );
  }
}
