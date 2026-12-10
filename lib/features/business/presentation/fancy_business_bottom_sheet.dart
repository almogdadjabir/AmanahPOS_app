import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart' hide BusinessStatus;
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/business/presentation/bloc/business_bloc.dart';
import 'package:amana_pos/features/main_screen/data/app_feature.dart';
import 'package:amana_pos/features/main_screen/presentation/bloc/navigation_bloc.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// First run: the owner has no business yet. Full-screen, cannot be dismissed.
class FancyBusinessBottomSheet {
  static bool isShowing = false;

  static Future<void> show(BuildContext context) async {
    if (isShowing) return;

    isShowing = true;

    final business = context.read<BusinessBloc>();
    final auth = context.read<AuthBloc>();

    await Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: business),
            BlocProvider.value(value: auth),
          ],
          child: const _CreateBusinessScreen(),
        ),
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );

    isShowing = false;
  }

  static void reset() {
    isShowing = false;
  }
}

class _CreateBusinessScreen extends StatefulWidget {
  const _CreateBusinessScreen();

  @override
  State<_CreateBusinessScreen> createState() => _CreateBusinessScreenState();
}

class _CreateBusinessScreenState extends State<_CreateBusinessScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(_refresh);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  bool get _canSubmit => _nameCtrl.text.trim().isNotEmpty;

  void _submit() {
    if (!_canSubmit) return;
    FocusScope.of(context).unfocus();
    final phone = _phoneCtrl.text.trim();
    context.read<BusinessBloc>().add(
      OnAddBusiness(
        name: _nameCtrl.text.trim(),
        phone: phone.isEmpty ? null : phone,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    return PopScope(
      canPop: false,
      child: BlocListener<BusinessBloc, BusinessState>(
        listenWhen: (prev, curr) => prev.submitStatus != curr.submitStatus,
        listener: (context, state) {
          if (state.submitStatus == BusinessSubmitStatus.success) {
            context.read<AuthBloc>().add(OnLoadBusinessEvent());
            GlobalSnackBar.show(message: tr.bsSaved, isInfo: true);
            getIt<NavigationBloc>().add(
              NavigationFeatureSelected(AppFeature.business),
            );
            Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
              RouteStrings.mainScreen,
              (route) => false,
            );
          }

          if (state.submitStatus == BusinessSubmitStatus.failure) {
            GlobalSnackBar.show(
              message: state.submitError ?? tr.somethingWentWrong,
              isError: true,
              isAutoDismiss: false,
            );
          }
        },
        child: DsPage.tab(
          title: tr.obCreateTitle,
          dock: BlocSelector<BusinessBloc, BusinessState, bool>(
            selector: (s) => s.submitStatus == BusinessSubmitStatus.loading,
            builder: (context, loading) => DsDock(
              child: DsButton.primary(
                label: tr.obCreateAction,
                isLoading: loading,
                onPressed: _canSubmit ? _submit : null,
              ),
            ),
          ),
          bodyBuilder: (context, controller) => ListView(
            controller: controller,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              ds.space.md,
              DsPage.contentTop(context),
              ds.space.md,
              ds.space.xl + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              DsLargeTitle(title: tr.obCreateTitle, subtitle: tr.obCreateBody),
              DsGap.v(ds.space.xs),
              DsFormGroup(
                footer: tr.obCreateFoot,
                children: [
                  DsFormRow(
                    label: '${tr.bsName} *',
                    child: DsRowTextField(
                      controller: _nameCtrl,
                      hint: tr.bsName,
                      textCapitalization: TextCapitalization.words,
                    ),
                  ),
                  DsFormRow(
                    label: tr.bsPhone,
                    child: DsRowTextField(
                      controller: _phoneCtrl,
                      hint: tr.optional,
                      isNumeric: true,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
                      ],
                      onSubmitted: (_) => _submit(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
