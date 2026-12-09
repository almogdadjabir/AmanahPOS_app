import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Every user-facing or screen-reader string the primitives draw.
///
/// Defaults are English. The app feeds its own translations by wrapping the
/// tree in [DsStringsScope] (built from `AppLocalizations`), or uses
/// [DsStrings.arabic] directly for the Arabic locale.
@immutable
class DsStrings {
  const DsStrings({
    this.loading = 'Loading',
    this.close = 'Close',
    this.expand = 'Expand',
    this.remove = 'Remove',
    this.showPassword = 'Show password',
    this.pinCode = 'PIN code',
    this.smsCode = 'Code from SMS',
    this.digitsEntered = '{} of {} digits entered',
    this.pageOf = 'Page {} of {}',
    this.alertNegative = 'Error',
    this.alertPositive = 'Success',
    this.alertWarning = 'Warning',
    this.alertInfo = 'Information',
  });

  /// Arabic preset, for apps that do not route these through their own l10n.
  static const DsStrings arabic = DsStrings(
    loading: 'جارٍ التحميل',
    close: 'إغلاق',
    expand: 'توسيع',
    remove: 'إزالة',
    showPassword: 'إظهار كلمة المرور',
    pinCode: 'رمز PIN',
    smsCode: 'الرمز المرسل برسالة نصية',
    digitsEntered: 'تم إدخال {} من {} أرقام',
    pageOf: 'الصفحة {} من {}',
    alertNegative: 'خطأ',
    alertPositive: 'تم بنجاح',
    alertWarning: 'تحذير',
    alertInfo: 'معلومة',
  );

  final String loading;
  final String close;
  final String expand;
  final String remove;
  final String showPassword;
  final String pinCode;
  final String smsCode;
  final String digitsEntered;
  final String pageOf;
  final String alertNegative;
  final String alertPositive;
  final String alertWarning;
  final String alertInfo;

  static String fill(String template, List<Object> args) {
    var index = 0;
    return template.replaceAllMapped('{}', (_) => index < args.length ? '${args[index++]}' : '');
  }

  List<String> get _fields => [
    loading,
    close,
    expand,
    remove,
    showPassword,
    pinCode,
    smsCode,
    digitsEntered,
    pageOf,
    alertNegative,
    alertPositive,
    alertWarning,
    alertInfo,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is DsStrings && listEquals(other._fields, _fields);

  @override
  int get hashCode => Object.hashAll(_fields);
}

class DsStringsScope extends InheritedWidget {
  const DsStringsScope({required this.strings, required super.child, super.key});

  final DsStrings strings;

  static DsStrings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DsStringsScope>()?.strings ?? const DsStrings();

  @override
  bool updateShouldNotify(DsStringsScope oldWidget) => strings != oldWidget.strings;
}
