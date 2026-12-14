import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_format.dart';
import 'package:amana_pos/features/users/data/models/responses/user_response_dto.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_format.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

String _firstName(String name) => name.trim().split(RegExp(r'\s+')).first;

/// "Hello Hiba, you are on the team at … sign in with +249 …".
String signInStepsText(BuildContext context, String name, String phone) {
  final auth = context.read<AuthBloc>().state;
  return context.tr.tmSignSteps(
    _firstName(name),
    auth.defaultBusiness?.name?.trim() ?? 'AmanaPOS',
    ltrIsolate(formatUserPhone(phone)),
  );
}

Future<void> _openWhatsApp(
  BuildContext context,
  String phone,
  String message,
) async {
  final error = context.tr.somethingWentWrong;
  try {
    final uri = Uri.parse(
      'https://wa.me/${whatsappNumber(phone)}'
      '?text=${Uri.encodeComponent(message)}',
    );
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } catch (_) {}
  GlobalSnackBar.show(message: error, isError: true);
}

/// Sends the sign-in steps to [user] on WhatsApp (you press send there).
Future<void> sendSignInSteps(BuildContext context, UserData user) {
  final phone = user.phone?.trim() ?? '';
  return _openWhatsApp(
    context,
    phone,
    signInStepsText(context, user.displayName, phone),
  );
}

/// Shown after a new member is saved.
Future<void> showAddedSheet(
  BuildContext context, {
  required String name,
  required String phone,
}) {
  final tr = context.tr;
  final message = signInStepsText(context, name, phone);

  return showKitSheet<void>(
    context,
    title: tr.tmAdded(_firstName(name)),
    message: tr.tmNotSignedInBody,
    children: (sheetContext) {
      final ds = sheetContext.ds;
      return [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: ds.space(14),
            vertical: ds.space(12),
          ),
          decoration: ShapeDecoration(
            color: ds.color.globalBackgroundElevated,
            shape: DsShape.adaptive(
              borderRadius: BorderRadius.circular(ds.space(16)),
            ),
          ),
          child: KitText(
            message,
            size: 14,
            color: ds.color.globalForegroundSecondary,
          ),
        ),
        KitSheetButton(
          icon: PhosphorIconsRegular.whatsappLogo,
          label: tr.tmSendWhatsApp,
          onPressed: () async {
            await _openWhatsApp(sheetContext, phone, message);
            if (sheetContext.mounted) Navigator.of(sheetContext).pop();
          },
        ),
        KitSheetButton(
          label: tr.done,
          white: true,
          onPressed: () => Navigator.of(sheetContext).pop(),
        ),
      ];
    },
  );
}
