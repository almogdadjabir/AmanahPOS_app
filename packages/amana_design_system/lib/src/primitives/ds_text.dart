import 'package:flutter/widgets.dart';

import '../generated/ds_font.g.dart';
import '../generated/ds_typography.g.dart';
import '../theme/ds_context.dart';

class DsText extends StatelessWidget {
  const DsText._(
    this.data,
    this._role, {
    this.color,
    this.maxLines,
    this.align,
    this.overflow,
    this.weight,
  });

  const DsText.largeTitle(
    String data, {
    Color? color,
    int? maxLines,
    TextAlign? align,
    TextOverflow? overflow,
  }) : this._(
         data,
         _Role.largeTitle,
         color: color,
         maxLines: maxLines,
         align: align,
         overflow: overflow,
       );

  const DsText.title1(
    String data, {
    Color? color,
    int? maxLines,
    TextAlign? align,
    TextOverflow? overflow,
  }) : this._(
         data,
         _Role.title1,
         color: color,
         maxLines: maxLines,
         align: align,
         overflow: overflow,
       );

  const DsText.title2(
    String data, {
    Color? color,
    int? maxLines,
    TextAlign? align,
    TextOverflow? overflow,
  }) : this._(
         data,
         _Role.title2,
         color: color,
         maxLines: maxLines,
         align: align,
         overflow: overflow,
       );

  const DsText.title3(
    String data, {
    Color? color,
    int? maxLines,
    TextAlign? align,
    TextOverflow? overflow,
  }) : this._(
         data,
         _Role.title3,
         color: color,
         maxLines: maxLines,
         align: align,
         overflow: overflow,
       );

  const DsText.headline(
    String data, {
    Color? color,
    int? maxLines,
    TextAlign? align,
    TextOverflow? overflow,
  }) : this._(
         data,
         _Role.headline,
         color: color,
         maxLines: maxLines,
         align: align,
         overflow: overflow,
       );

  const DsText.body(
    String data, {
    Color? color,
    int? maxLines,
    TextAlign? align,
    TextOverflow? overflow,
  }) : this._(data, _Role.body, color: color, maxLines: maxLines, align: align, overflow: overflow);

  const DsText.callout(
    String data, {
    Color? color,
    int? maxLines,
    TextAlign? align,
    TextOverflow? overflow,
  }) : this._(
         data,
         _Role.callout,
         color: color,
         maxLines: maxLines,
         align: align,
         overflow: overflow,
       );

  const DsText.subheadline(
    String data, {
    Color? color,
    int? maxLines,
    TextAlign? align,
    TextOverflow? overflow,
    double? weight,
  }) : this._(
         data,
         _Role.subheadline,
         color: color,
         maxLines: maxLines,
         align: align,
         overflow: overflow,
         weight: weight,
       );

  const DsText.footnote(
    String data, {
    Color? color,
    int? maxLines,
    TextAlign? align,
    TextOverflow? overflow,
  }) : this._(
         data,
         _Role.footnote,
         color: color,
         maxLines: maxLines,
         align: align,
         overflow: overflow,
       );

  const DsText.caption1(
    String data, {
    Color? color,
    int? maxLines,
    TextAlign? align,
    TextOverflow? overflow,
  }) : this._(
         data,
         _Role.caption1,
         color: color,
         maxLines: maxLines,
         align: align,
         overflow: overflow,
       );

  const DsText.caption2(
    String data, {
    Color? color,
    int? maxLines,
    TextAlign? align,
    TextOverflow? overflow,
  }) : this._(
         data,
         _Role.caption2,
         color: color,
         maxLines: maxLines,
         align: align,
         overflow: overflow,
       );

  final String data;
  final _Role _role;
  final Color? color;
  final int? maxLines;
  final TextAlign? align;
  final TextOverflow? overflow;
  final double? weight;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    var style = _styleFor(
      ds.text,
      _role,
    ).copyWith(color: color ?? ds.color.globalForegroundPrimary);
    if (weight case final w?) {
      style = style.copyWith(fontWeight: DsFont.weight(w.round()));
    }
    return Text(data, maxLines: maxLines, textAlign: align, overflow: overflow, style: style);
  }
}

enum _Role {
  largeTitle,
  title1,
  title2,
  title3,
  headline,
  body,
  callout,
  subheadline,
  footnote,
  caption1,
  caption2,
}

TextStyle _styleFor(DsTextStyles t, _Role role) => switch (role) {
  _Role.largeTitle => t.largeTitle,
  _Role.title1 => t.title1,
  _Role.title2 => t.title2,
  _Role.title3 => t.title3,
  _Role.headline => t.headline,
  _Role.body => t.body,
  _Role.callout => t.callout,
  _Role.subheadline => t.subheadline,
  _Role.footnote => t.footnote,
  _Role.caption1 => t.caption1,
  _Role.caption2 => t.caption2,
};
