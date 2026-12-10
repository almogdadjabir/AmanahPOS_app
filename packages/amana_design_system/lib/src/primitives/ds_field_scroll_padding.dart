import 'package:flutter/widgets.dart';

/// How far a focused field scrolls clear of the edges: Flutter's 20, plus the
/// bottom inset. Under a floating dock that inset is the dock's height, so the
/// field is not left hidden behind the button.
EdgeInsets dsFieldScrollPadding(BuildContext context) =>
    const EdgeInsets.all(20) + EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom);
