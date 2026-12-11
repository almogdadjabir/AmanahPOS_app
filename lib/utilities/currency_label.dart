import 'package:amana_pos/l10n/app_localizations.dart';

/// The currency as the reader should see it: SDG (or no code) in the app
/// language ("SDG" / "ج.س"), any other code as it is.
///
/// Always write it after the number ("100 SDG"). In Arabic that puts it to the
/// left of the number, so never wrap the two in a left-to-right Directionality.
String currencyLabel(AppLocalizations tr, String? currency) {
  final code = currency?.trim() ?? '';
  return code.isEmpty || code == 'SDG' ? tr.shUnit : code;
}
