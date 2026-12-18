import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navProducts.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get navProducts;

  /// No description provided for @navSell.
  ///
  /// In en, this message translates to:
  /// **'Sell'**
  String get navSell;

  /// No description provided for @navInventory.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get navInventory;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get navReports;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navCashiers.
  ///
  /// In en, this message translates to:
  /// **'Cashiers'**
  String get navCashiers;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'No data found'**
  String get noData;

  /// No description provided for @settingsSectionManage.
  ///
  /// In en, this message translates to:
  /// **'MANAGE'**
  String get settingsSectionManage;

  /// No description provided for @settingsSectionAccount.
  ///
  /// In en, this message translates to:
  /// **'ACCOUNT & SECURITY'**
  String get settingsSectionAccount;

  /// No description provided for @settingsSectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'APPEARANCE'**
  String get settingsSectionAppearance;

  /// No description provided for @settingsSectionSupport.
  ///
  /// In en, this message translates to:
  /// **'SUPPORT'**
  String get settingsSectionSupport;

  /// No description provided for @settingsCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get settingsCategories;

  /// No description provided for @settingsCategoriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Organize products'**
  String get settingsCategoriesSubtitle;

  /// No description provided for @settingsCashiers.
  ///
  /// In en, this message translates to:
  /// **'Cashiers'**
  String get settingsCashiers;

  /// No description provided for @settingsCashiersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Staff access & shifts'**
  String get settingsCashiersSubtitle;

  /// No description provided for @settingsCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get settingsCustomers;

  /// No description provided for @settingsCustomersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Profiles & loyalty'**
  String get settingsCustomersSubtitle;

  /// No description provided for @settingsReturns.
  ///
  /// In en, this message translates to:
  /// **'Returns'**
  String get settingsReturns;

  /// No description provided for @settingsReturnsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Process customer item returns'**
  String get settingsReturnsSubtitle;

  /// No description provided for @settingsSalesHistory.
  ///
  /// In en, this message translates to:
  /// **'Sales history'**
  String get settingsSalesHistory;

  /// No description provided for @settingsSalesHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Browse and search all transactions'**
  String get settingsSalesHistorySubtitle;

  /// No description provided for @settingsSectionDevices.
  ///
  /// In en, this message translates to:
  /// **'DEVICES'**
  String get settingsSectionDevices;

  /// No description provided for @settingsAddPrinter.
  ///
  /// In en, this message translates to:
  /// **'Add Printer'**
  String get settingsAddPrinter;

  /// No description provided for @settingsPrinterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth receipt printer'**
  String get settingsPrinterSubtitle;

  /// No description provided for @printerScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt printer'**
  String get printerScreenTitle;

  /// No description provided for @printerDefaultLabel.
  ///
  /// In en, this message translates to:
  /// **'Default printer'**
  String get printerDefaultLabel;

  /// No description provided for @printerStatusNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get printerStatusNotConnected;

  /// No description provided for @printerStatusConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting...'**
  String get printerStatusConnecting;

  /// No description provided for @printerStatusConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get printerStatusConnected;

  /// No description provided for @printerStatusConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection failed'**
  String get printerStatusConnectionFailed;

  /// No description provided for @printerStatusPrinting.
  ///
  /// In en, this message translates to:
  /// **'Printing...'**
  String get printerStatusPrinting;

  /// No description provided for @printerStatusPrintSuccess.
  ///
  /// In en, this message translates to:
  /// **'Printed successfully'**
  String get printerStatusPrintSuccess;

  /// No description provided for @printerStatusPrintFailed.
  ///
  /// In en, this message translates to:
  /// **'Print failed'**
  String get printerStatusPrintFailed;

  /// No description provided for @printerConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get printerConnect;

  /// No description provided for @printerDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get printerDisconnect;

  /// No description provided for @printerTestPrint.
  ///
  /// In en, this message translates to:
  /// **'Test print'**
  String get printerTestPrint;

  /// No description provided for @printerForget.
  ///
  /// In en, this message translates to:
  /// **'Remove printer'**
  String get printerForget;

  /// No description provided for @printerForgetConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this printer?'**
  String get printerForgetConfirmTitle;

  /// No description provided for @printerForgetConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You can add it again at any time.'**
  String get printerForgetConfirmBody;

  /// No description provided for @printerAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available printers'**
  String get printerAvailable;

  /// No description provided for @printerScan.
  ///
  /// In en, this message translates to:
  /// **'Scan for printers'**
  String get printerScan;

  /// No description provided for @printerScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning...'**
  String get printerScanning;

  /// No description provided for @printerNoDevicesFound.
  ///
  /// In en, this message translates to:
  /// **'No printers found'**
  String get printerNoDevicesFound;

  /// No description provided for @printerScanHint.
  ///
  /// In en, this message translates to:
  /// **'Make sure the printer is turned on. On Android and Windows, pair it first in the system Bluetooth settings.'**
  String get printerScanHint;

  /// No description provided for @printerSavedAsDefault.
  ///
  /// In en, this message translates to:
  /// **'Saved as default printer'**
  String get printerSavedAsDefault;

  /// No description provided for @printerErrorBluetoothOff.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth is off. Turn it on and try again.'**
  String get printerErrorBluetoothOff;

  /// No description provided for @printerErrorPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth permission denied. Allow Bluetooth access in app settings.'**
  String get printerErrorPermissionDenied;

  /// No description provided for @printerErrorConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the printer. Check that it is turned on and in range.'**
  String get printerErrorConnectionFailed;

  /// No description provided for @printerErrorPrintFailed.
  ///
  /// In en, this message translates to:
  /// **'Printing failed. Check the printer and try again.'**
  String get printerErrorPrintFailed;

  /// No description provided for @printerErrorNoPrinterSaved.
  ///
  /// In en, this message translates to:
  /// **'No printer set up. Add a printer in Settings.'**
  String get printerErrorNoPrinterSaved;

  /// No description provided for @printerErrorScanFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not search for printers. Try again.'**
  String get printerErrorScanFailed;

  /// No description provided for @printerNetworkSection.
  ///
  /// In en, this message translates to:
  /// **'Network printer (LAN/WiFi)'**
  String get printerNetworkSection;

  /// No description provided for @printerAddNetwork.
  ///
  /// In en, this message translates to:
  /// **'Add network printer'**
  String get printerAddNetwork;

  /// No description provided for @printerIpAddress.
  ///
  /// In en, this message translates to:
  /// **'IP address'**
  String get printerIpAddress;

  /// No description provided for @printerPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get printerPort;

  /// No description provided for @printerNameOptional.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get printerNameOptional;

  /// No description provided for @printerInvalidIp.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid IP address.'**
  String get printerInvalidIp;

  /// No description provided for @printerNetworkHint.
  ///
  /// In en, this message translates to:
  /// **'For printers connected with a LAN cable or WiFi, like the SAM4s GIANT-100. To find the printer\'s IP address, hold the FEED button while turning the printer on - it prints a self-test page showing the IP.'**
  String get printerNetworkHint;

  /// No description provided for @printerBleLabel.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth LE'**
  String get printerBleLabel;

  /// No description provided for @printerNetworkLabel.
  ///
  /// In en, this message translates to:
  /// **'LAN/WiFi printer'**
  String get printerNetworkLabel;

  /// No description provided for @printReceipt.
  ///
  /// In en, this message translates to:
  /// **'Print receipt'**
  String get printReceipt;

  /// No description provided for @printerSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set up printer'**
  String get printerSetUp;

  /// No description provided for @settingsProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get settingsProfile;

  /// No description provided for @settingsBankakPayments.
  ///
  /// In en, this message translates to:
  /// **'Bankak Payments'**
  String get settingsBankakPayments;

  /// No description provided for @settingsPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get settingsPassword;

  /// No description provided for @settingsPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Change your account password'**
  String get settingsPasswordSubtitle;

  /// No description provided for @settingsWhatsappSupport.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp Support'**
  String get settingsWhatsappSupport;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settingsSignOut;

  /// No description provided for @currentLanguageName.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get currentLanguageName;

  /// No description provided for @languagePickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languagePickerTitle;

  /// No description provided for @languagePickerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your preferred language.'**
  String get languagePickerSubtitle;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageEnglishNative.
  ///
  /// In en, this message translates to:
  /// **'English (EN)'**
  String get languageEnglishNative;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get languageArabic;

  /// No description provided for @languageArabicNative.
  ///
  /// In en, this message translates to:
  /// **'العربية (AR)'**
  String get languageArabicNative;

  /// No description provided for @profileUpdatedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Updated successfully'**
  String get profileUpdatedSuccess;

  /// No description provided for @profileUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update'**
  String get profileUpdateFailed;

  /// No description provided for @passwordUpdatedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Password updated'**
  String get passwordUpdatedSuccess;

  /// No description provided for @passwordUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update password'**
  String get passwordUpdateFailed;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to sign out?'**
  String get logoutConfirmMessage;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @settingsAnimations.
  ///
  /// In en, this message translates to:
  /// **'Animations'**
  String get settingsAnimations;

  /// No description provided for @settingsAnimationsAutoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Off on low-memory devices'**
  String get settingsAnimationsAutoSubtitle;

  /// No description provided for @animationsAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get animationsAuto;

  /// No description provided for @animationsAlwaysOn.
  ///
  /// In en, this message translates to:
  /// **'Always on'**
  String get animationsAlwaysOn;

  /// No description provided for @animationsAlwaysOff.
  ///
  /// In en, this message translates to:
  /// **'Always off'**
  String get animationsAlwaysOff;

  /// No description provided for @loginWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get loginWelcomeTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your mobile number to receive a 6-digit verification code.'**
  String get loginSubtitle;

  /// No description provided for @loginMobileLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get loginMobileLabel;

  /// No description provided for @loginContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get loginContinue;

  /// No description provided for @loginTermsPrefix.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to our '**
  String get loginTermsPrefix;

  /// No description provided for @loginTermsLink.
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get loginTermsLink;

  /// No description provided for @loginTermsSeparator.
  ///
  /// In en, this message translates to:
  /// **' & '**
  String get loginTermsSeparator;

  /// No description provided for @loginPrivacyLink.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get loginPrivacyLink;

  /// No description provided for @otpTitle.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get otpTitle;

  /// No description provided for @otpSentPrefix.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to\n'**
  String get otpSentPrefix;

  /// No description provided for @otpChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get otpChange;

  /// No description provided for @otpResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend code in '**
  String get otpResendIn;

  /// No description provided for @otpResendButton.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get otpResendButton;

  /// No description provided for @otpVerifyButton.
  ///
  /// In en, this message translates to:
  /// **'Verify & continue'**
  String get otpVerifyButton;

  /// No description provided for @otpVerifiedButton.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get otpVerifiedButton;

  /// No description provided for @otpVerifiedSigningIn.
  ///
  /// In en, this message translates to:
  /// **'Verified — signing you in…'**
  String get otpVerifiedSigningIn;

  /// No description provided for @themePickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get themePickerTitle;

  /// No description provided for @themePickerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose how AmanaPOS looks on your device.'**
  String get themePickerSubtitle;

  /// No description provided for @themeLightSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Clean bright interface. Always on.'**
  String get themeLightSubtitle;

  /// No description provided for @themeDarkSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Easy on the eyes in low light.'**
  String get themeDarkSubtitle;

  /// No description provided for @themeSystemSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Follows your device setting automatically.'**
  String get themeSystemSubtitle;

  /// No description provided for @editProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get editProfileTitle;

  /// No description provided for @editProfileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Update your name and contact information.'**
  String get editProfileSubtitle;

  /// No description provided for @fieldFullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fieldFullName;

  /// No description provided for @fieldEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get fieldEmail;

  /// No description provided for @saveProfile.
  ///
  /// In en, this message translates to:
  /// **'Save Profile'**
  String get saveProfile;

  /// No description provided for @setPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Set Password'**
  String get setPasswordTitle;

  /// No description provided for @setPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use a strong password to protect your AmanaPOS account.'**
  String get setPasswordSubtitle;

  /// No description provided for @fieldNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get fieldNewPassword;

  /// No description provided for @fieldConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get fieldConfirmPassword;

  /// No description provided for @updatePassword.
  ///
  /// In en, this message translates to:
  /// **'Update Password'**
  String get updatePassword;

  /// No description provided for @bankakAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Bankak Account'**
  String get bankakAddTitle;

  /// No description provided for @bankakChangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Change Bankak Account'**
  String get bankakChangeTitle;

  /// No description provided for @bankakSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Used when cashier selects Bankak as payment method in POS.'**
  String get bankakSheetSubtitle;

  /// No description provided for @bankakInfoNote.
  ///
  /// In en, this message translates to:
  /// **'AmanaPOS will record Bankak sales under this account for reporting. The customer still pays through the Bankak app.'**
  String get bankakInfoNote;

  /// No description provided for @bankakAccountNumber.
  ///
  /// In en, this message translates to:
  /// **'Bankak Account Number'**
  String get bankakAccountNumber;

  /// No description provided for @bankakSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get bankakSaveChanges;

  /// No description provided for @bankakAddAccount.
  ///
  /// In en, this message translates to:
  /// **'Add Account'**
  String get bankakAddAccount;

  /// No description provided for @bankakRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get bankakRemove;

  /// No description provided for @bankakActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get bankakActive;

  /// No description provided for @bankakNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get bankakNotSet;

  /// No description provided for @bankakUsedForLabel.
  ///
  /// In en, this message translates to:
  /// **'Used for Bankak sales tracking and reports.'**
  String get bankakUsedForLabel;

  /// No description provided for @bankakPosNote.
  ///
  /// In en, this message translates to:
  /// **'When cashier chooses Bankak in POS, AmanaPOS records the sale under this account.'**
  String get bankakPosNote;

  /// No description provided for @bankakCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Bankak Payments'**
  String get bankakCardTitle;

  /// No description provided for @bankakChangeButton.
  ///
  /// In en, this message translates to:
  /// **'Change Bankak Account'**
  String get bankakChangeButton;

  /// No description provided for @bankakAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add Bankak Account'**
  String get bankakAddButton;

  /// No description provided for @bankakReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to accept Bankak sales'**
  String get bankakReadyTitle;

  /// No description provided for @bankakReadySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Accept Bankak payments in POS'**
  String get bankakReadySubtitle;

  /// No description provided for @bankakAccountPrefix.
  ///
  /// In en, this message translates to:
  /// **'Account '**
  String get bankakAccountPrefix;

  /// No description provided for @bankakNoAccountAdded.
  ///
  /// In en, this message translates to:
  /// **'No Bankak account added yet'**
  String get bankakNoAccountAdded;

  /// No description provided for @bankakUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Bankak Account'**
  String get bankakUpdateTitle;

  /// No description provided for @posTodaySales.
  ///
  /// In en, this message translates to:
  /// **'Today sales'**
  String get posTodaySales;

  /// No description provided for @posAllCategory.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get posAllCategory;

  /// No description provided for @posCategoriesExpand.
  ///
  /// In en, this message translates to:
  /// **'Show all categories'**
  String get posCategoriesExpand;

  /// No description provided for @posCategoriesCollapse.
  ///
  /// In en, this message translates to:
  /// **'Hide categories'**
  String get posCategoriesCollapse;

  /// No description provided for @posSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search · SKU · Barcode'**
  String get posSearchHint;

  /// No description provided for @posBankakNotSetup.
  ///
  /// In en, this message translates to:
  /// **'Bankak account is not set up. Go to Settings and add your account number first.'**
  String get posBankakNotSetup;

  /// No description provided for @posCashierNotAssigned.
  ///
  /// In en, this message translates to:
  /// **'You are not assigned to a shop. Contact your manager.'**
  String get posCashierNotAssigned;

  /// No description provided for @posCharge.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get posCharge;

  /// No description provided for @posScanBarcode.
  ///
  /// In en, this message translates to:
  /// **'Scan barcode'**
  String get posScanBarcode;

  /// No description provided for @bankakConfirmNote.
  ///
  /// In en, this message translates to:
  /// **'Confirm the transfer reached the account before completing the sale.'**
  String get bankakConfirmNote;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @itemRemovedUndo.
  ///
  /// In en, this message translates to:
  /// **'{name} removed'**
  String itemRemovedUndo(String name);

  /// No description provided for @posNoShopFound.
  ///
  /// In en, this message translates to:
  /// **'No shop found. Please refresh and try again.'**
  String get posNoShopFound;

  /// No description provided for @posSaleCompleted.
  ///
  /// In en, this message translates to:
  /// **'Sale completed successfully'**
  String get posSaleCompleted;

  /// No description provided for @posFailedSale.
  ///
  /// In en, this message translates to:
  /// **'Failed to complete sale'**
  String get posFailedSale;

  /// No description provided for @posBankakRequired.
  ///
  /// In en, this message translates to:
  /// **'Please add your Bankak account number in Settings.'**
  String get posBankakRequired;

  /// No description provided for @posShopMismatch.
  ///
  /// In en, this message translates to:
  /// **'You are not assigned to this shop. Contact your manager.'**
  String get posShopMismatch;

  /// No description provided for @posAccountNeedsCustomer.
  ///
  /// In en, this message translates to:
  /// **'A sale on account needs a customer.'**
  String get posAccountNeedsCustomer;

  /// No description provided for @posSplitMismatch.
  ///
  /// In en, this message translates to:
  /// **'The split no longer matches the total. Edit it.'**
  String get posSplitMismatch;

  /// No description provided for @posStockLimit.
  ///
  /// In en, this message translates to:
  /// **'Only {count} available for {name}.'**
  String posStockLimit(String count, String name);

  /// No description provided for @posSavedOfflineNote.
  ///
  /// In en, this message translates to:
  /// **'Sale saved offline. It will sync when you are back online.'**
  String get posSavedOfflineNote;

  /// No description provided for @posAddedToCart.
  ///
  /// In en, this message translates to:
  /// **'{name} added to cart'**
  String posAddedToCart(String name);

  /// No description provided for @posItemsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No longer available, removed from the cart: {names}. It was merged, discarded or deleted. Review the cart and try again.'**
  String posItemsUnavailable(String names);

  /// No description provided for @productsManagement.
  ///
  /// In en, this message translates to:
  /// **'Products Management'**
  String get productsManagement;

  /// No description provided for @addProduct.
  ///
  /// In en, this message translates to:
  /// **'Add Product'**
  String get addProduct;

  /// No description provided for @noProductsYet.
  ///
  /// In en, this message translates to:
  /// **'No products yet'**
  String get noProductsYet;

  /// No description provided for @noProductsMessage.
  ///
  /// In en, this message translates to:
  /// **'Add your first product to start building your catalog and begin selling.'**
  String get noProductsMessage;

  /// No description provided for @productStatAll.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get productStatAll;

  /// No description provided for @productStatActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get productStatActive;

  /// No description provided for @productStatOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get productStatOutOfStock;

  /// No description provided for @showList.
  ///
  /// In en, this message translates to:
  /// **'Show list'**
  String get showList;

  /// No description provided for @showGrid.
  ///
  /// In en, this message translates to:
  /// **'Show grid'**
  String get showGrid;

  /// No description provided for @newProduct.
  ///
  /// In en, this message translates to:
  /// **'New Product'**
  String get newProduct;

  /// No description provided for @editProduct.
  ///
  /// In en, this message translates to:
  /// **'Edit Product'**
  String get editProduct;

  /// No description provided for @addProductPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add product photo'**
  String get addProductPhoto;

  /// No description provided for @tapToChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Tap to change product image'**
  String get tapToChangePhoto;

  /// No description provided for @fieldProductName.
  ///
  /// In en, this message translates to:
  /// **'Product Name'**
  String get fieldProductName;

  /// No description provided for @fieldCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get fieldCategory;

  /// No description provided for @fieldUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get fieldUnit;

  /// No description provided for @fieldDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get fieldDescription;

  /// No description provided for @fieldPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get fieldPrice;

  /// No description provided for @fieldCostPrice.
  ///
  /// In en, this message translates to:
  /// **'Cost Price'**
  String get fieldCostPrice;

  /// No description provided for @fieldSku.
  ///
  /// In en, this message translates to:
  /// **'SKU'**
  String get fieldSku;

  /// No description provided for @fieldBarcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get fieldBarcode;

  /// No description provided for @fieldMinStockLevel.
  ///
  /// In en, this message translates to:
  /// **'Minimum Stock Level'**
  String get fieldMinStockLevel;

  /// No description provided for @fieldExpiryAlertDays.
  ///
  /// In en, this message translates to:
  /// **'Expiry Alert (days)'**
  String get fieldExpiryAlertDays;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// No description provided for @stockByShop.
  ///
  /// In en, this message translates to:
  /// **'Stock by Shop'**
  String get stockByShop;

  /// No description provided for @productPhotoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap to change product image'**
  String get productPhotoSubtitle;

  /// No description provided for @inventoryAlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Inventory Alerts'**
  String get inventoryAlertsTitle;

  /// No description provided for @inventoryAlertsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set when AmanaPOS should warn you about low stock or expiring batches.'**
  String get inventoryAlertsSubtitle;

  /// No description provided for @inventoryAlertsExpiryHint.
  ///
  /// In en, this message translates to:
  /// **'You will be notified when a product batch is within the set number of days from its expiry date.'**
  String get inventoryAlertsExpiryHint;

  /// No description provided for @fieldExpiryAlert.
  ///
  /// In en, this message translates to:
  /// **'Expiry Alert'**
  String get fieldExpiryAlert;

  /// No description provided for @menuCatalogTitle.
  ///
  /// In en, this message translates to:
  /// **'Menu Catalog'**
  String get menuCatalogTitle;

  /// No description provided for @productCatalogTitle.
  ///
  /// In en, this message translates to:
  /// **'Product Catalog'**
  String get productCatalogTitle;

  /// No description provided for @menuCatalogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage menu items, prices, and categories.'**
  String get menuCatalogSubtitle;

  /// No description provided for @productCatalogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage items, prices, categories, and stock availability.'**
  String get productCatalogSubtitle;

  /// No description provided for @newCategory.
  ///
  /// In en, this message translates to:
  /// **'New Category'**
  String get newCategory;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit Category'**
  String get editCategory;

  /// No description provided for @noCategoriesYet.
  ///
  /// In en, this message translates to:
  /// **'No categories yet'**
  String get noCategoriesYet;

  /// No description provided for @fieldCategoryName.
  ///
  /// In en, this message translates to:
  /// **'Category Name'**
  String get fieldCategoryName;

  /// No description provided for @createCategory.
  ///
  /// In en, this message translates to:
  /// **'Create Category'**
  String get createCategory;

  /// No description provided for @catStatTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get catStatTotal;

  /// No description provided for @catStatActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get catStatActive;

  /// No description provided for @catStatInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get catStatInactive;

  /// No description provided for @catStatSub.
  ///
  /// In en, this message translates to:
  /// **'Sub'**
  String get catStatSub;

  /// No description provided for @catAppBarProducts.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get catAppBarProducts;

  /// No description provided for @catAppBarSub.
  ///
  /// In en, this message translates to:
  /// **'Sub'**
  String get catAppBarSub;

  /// No description provided for @catAppBarStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get catAppBarStatus;

  /// No description provided for @noCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get noCategory;

  /// No description provided for @expiredBatchOne.
  ///
  /// In en, this message translates to:
  /// **'1 batch expired'**
  String get expiredBatchOne;

  /// No description provided for @expiredBatchMany.
  ///
  /// In en, this message translates to:
  /// **'{count} batches expired'**
  String expiredBatchMany(int count);

  /// No description provided for @expiringSoonCount.
  ///
  /// In en, this message translates to:
  /// **'{count} expiring soon'**
  String expiringSoonCount(Object count);

  /// No description provided for @expiringSoonMany.
  ///
  /// In en, this message translates to:
  /// **'{count} expiring soon'**
  String expiringSoonMany(Object count);

  /// No description provided for @expiringSoonBatchMany.
  ///
  /// In en, this message translates to:
  /// **'{count} expiring soon'**
  String expiringSoonBatchMany(int count);

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @stock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get stock;

  /// No description provided for @oneDay.
  ///
  /// In en, this message translates to:
  /// **'1 day'**
  String get oneDay;

  /// No description provided for @manyDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String manyDays(int count);

  /// No description provided for @productAddedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Product added successfully'**
  String get productAddedSuccessfully;

  /// No description provided for @productNameHint.
  ///
  /// In en, this message translates to:
  /// **'Pepsi 330ml'**
  String get productNameHint;

  /// No description provided for @productDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Product description'**
  String get productDescriptionHint;

  /// No description provided for @generalCategory.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get generalCategory;

  /// No description provided for @autoCreated.
  ///
  /// In en, this message translates to:
  /// **'Auto-created'**
  String get autoCreated;

  /// No description provided for @selectBranch.
  ///
  /// In en, this message translates to:
  /// **'Select branch'**
  String get selectBranch;

  /// No description provided for @businessWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Business workspace'**
  String get businessWorkspace;

  /// No description provided for @productDeletedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Product deleted successfully'**
  String get productDeletedSuccessfully;

  /// No description provided for @deleteProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Product?'**
  String get deleteProductTitle;

  /// No description provided for @deleteProductMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"? This action cannot be undone.'**
  String deleteProductMessage(String name);

  /// No description provided for @thisProduct.
  ///
  /// In en, this message translates to:
  /// **'this product'**
  String get thisProduct;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @productCategoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Product Categories'**
  String get productCategoriesTitle;

  /// No description provided for @productCategoriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Group products into simple sections for faster checkout and cleaner inventory.'**
  String get productCategoriesSubtitle;

  /// No description provided for @activeCategories.
  ///
  /// In en, this message translates to:
  /// **'Active Categories'**
  String get activeCategories;

  /// No description provided for @inactiveCategories.
  ///
  /// In en, this message translates to:
  /// **'Inactive Categories'**
  String get inactiveCategories;

  /// No description provided for @categoriesWithSubCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories With Sub Categories'**
  String get categoriesWithSubCategories;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add Category'**
  String get addCategory;

  /// No description provided for @productNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Product name is required'**
  String get productNameRequired;

  /// No description provided for @priceRequired.
  ///
  /// In en, this message translates to:
  /// **'Price is required'**
  String get priceRequired;

  /// No description provided for @enterValidPrice.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid price'**
  String get enterValidPrice;

  /// No description provided for @invalidProduct.
  ///
  /// In en, this message translates to:
  /// **'Invalid product'**
  String get invalidProduct;

  /// No description provided for @categoryMissing.
  ///
  /// In en, this message translates to:
  /// **'Category is missing'**
  String get categoryMissing;

  /// No description provided for @productUpdatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Product updated successfully'**
  String get productUpdatedSuccessfully;

  /// No description provided for @productPhoto.
  ///
  /// In en, this message translates to:
  /// **'Product photo'**
  String get productPhoto;

  /// No description provided for @tapToChangeProductImage.
  ///
  /// In en, this message translates to:
  /// **'Tap to change product image'**
  String get tapToChangeProductImage;

  /// No description provided for @locked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get locked;

  /// No description provided for @allProducts.
  ///
  /// In en, this message translates to:
  /// **'All Products'**
  String get allProducts;

  /// No description provided for @unknownCategory.
  ///
  /// In en, this message translates to:
  /// **'Unknown Category'**
  String get unknownCategory;

  /// No description provided for @product.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get product;

  /// No description provided for @noCategoriesYetMessage.
  ///
  /// In en, this message translates to:
  /// **'Create your first category to organize products.'**
  String get noCategoriesYetMessage;

  /// No description provided for @noActiveCategories.
  ///
  /// In en, this message translates to:
  /// **'No active categories'**
  String get noActiveCategories;

  /// No description provided for @noActiveCategoriesMessage.
  ///
  /// In en, this message translates to:
  /// **'No categories are currently active.'**
  String get noActiveCategoriesMessage;

  /// No description provided for @noInactiveCategories.
  ///
  /// In en, this message translates to:
  /// **'No inactive categories'**
  String get noInactiveCategories;

  /// No description provided for @noInactiveCategoriesMessage.
  ///
  /// In en, this message translates to:
  /// **'All categories are currently active.'**
  String get noInactiveCategoriesMessage;

  /// No description provided for @noSubCategoriesFound.
  ///
  /// In en, this message translates to:
  /// **'No sub categories found'**
  String get noSubCategoriesFound;

  /// No description provided for @noSubCategoriesFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No categories have sub categories yet.'**
  String get noSubCategoriesFoundMessage;

  /// No description provided for @noDescriptionAdded.
  ///
  /// In en, this message translates to:
  /// **'No description added'**
  String get noDescriptionAdded;

  /// No description provided for @subCategoryCount.
  ///
  /// In en, this message translates to:
  /// **'{count} sub'**
  String subCategoryCount(int count);

  /// No description provided for @categoryCreatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Category created successfully'**
  String get categoryCreatedSuccessfully;

  /// No description provided for @categoryNameHint.
  ///
  /// In en, this message translates to:
  /// **'Beverages'**
  String get categoryNameHint;

  /// No description provided for @categoryDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Drinks, juices, water, and hot beverages'**
  String get categoryDescriptionHint;

  /// No description provided for @createProductGroup.
  ///
  /// In en, this message translates to:
  /// **'Create product group'**
  String get createProductGroup;

  /// No description provided for @createProductGroupMessage.
  ///
  /// In en, this message translates to:
  /// **'Use categories to organize products and speed up checkout.'**
  String get createProductGroupMessage;

  /// No description provided for @categoryTipsMessage.
  ///
  /// In en, this message translates to:
  /// **'Keep category names short and clear, like Snacks, Drinks, Groceries, or Meals.'**
  String get categoryTipsMessage;

  /// No description provided for @categoryNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Category name is required'**
  String get categoryNameRequired;

  /// No description provided for @categoryUpdatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Category updated successfully'**
  String get categoryUpdatedSuccessfully;

  /// No description provided for @invalidCategory.
  ///
  /// In en, this message translates to:
  /// **'Invalid category'**
  String get invalidCategory;

  /// No description provided for @categoryDescriptionShortHint.
  ///
  /// In en, this message translates to:
  /// **'Drinks and beverages'**
  String get categoryDescriptionShortHint;

  /// No description provided for @categoryDefaultDescription.
  ///
  /// In en, this message translates to:
  /// **'Organize products under this category for faster POS usage.'**
  String get categoryDefaultDescription;

  /// No description provided for @categoryNoProductsMessage.
  ///
  /// In en, this message translates to:
  /// **'This category is ready. Add the first product here so it appears directly under this category.'**
  String get categoryNoProductsMessage;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get moreActions;

  /// No description provided for @productCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} products'**
  String productCountLabel(int count);

  /// No description provided for @categoryDeletedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Category deleted successfully'**
  String get categoryDeletedSuccessfully;

  /// No description provided for @deleteCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Category?'**
  String get deleteCategoryTitle;

  /// No description provided for @deleteCategoryMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" will be permanently deleted. This action cannot be undone.'**
  String deleteCategoryMessage(String name);

  /// No description provided for @addCashier.
  ///
  /// In en, this message translates to:
  /// **'Add Cashier'**
  String get addCashier;

  /// No description provided for @userStatTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get userStatTotal;

  /// No description provided for @userStatActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get userStatActive;

  /// No description provided for @userStatCashiers.
  ///
  /// In en, this message translates to:
  /// **'Cashiers'**
  String get userStatCashiers;

  /// No description provided for @userStatManagers.
  ///
  /// In en, this message translates to:
  /// **'Managers'**
  String get userStatManagers;

  /// No description provided for @newUser.
  ///
  /// In en, this message translates to:
  /// **'New User'**
  String get newUser;

  /// No description provided for @editUser.
  ///
  /// In en, this message translates to:
  /// **'Edit User'**
  String get editUser;

  /// No description provided for @createStaffAccount.
  ///
  /// In en, this message translates to:
  /// **'Create staff account'**
  String get createStaffAccount;

  /// No description provided for @editStaffAccount.
  ///
  /// In en, this message translates to:
  /// **'Edit staff account'**
  String get editStaffAccount;

  /// No description provided for @fieldPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get fieldPhone;

  /// No description provided for @fieldRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get fieldRole;

  /// No description provided for @fieldAssignedShop.
  ///
  /// In en, this message translates to:
  /// **'Assigned Shop'**
  String get fieldAssignedShop;

  /// No description provided for @createUser.
  ///
  /// In en, this message translates to:
  /// **'Create User'**
  String get createUser;

  /// No description provided for @userInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Account Info'**
  String get userInfoTitle;

  /// No description provided for @userInfoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Basic cashier profile and access status.'**
  String get userInfoSubtitle;

  /// No description provided for @userActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get userActivityTitle;

  /// No description provided for @userActivitySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Login and account creation details.'**
  String get userActivitySubtitle;

  /// No description provided for @userDetailPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get userDetailPhone;

  /// No description provided for @userDetailRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get userDetailRole;

  /// No description provided for @userDetailVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get userDetailVerified;

  /// No description provided for @userDetailStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get userDetailStatus;

  /// No description provided for @userDetailLastLogin.
  ///
  /// In en, this message translates to:
  /// **'Last login'**
  String get userDetailLastLogin;

  /// No description provided for @userDetailJoined.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get userDetailJoined;

  /// No description provided for @deactivateUser.
  ///
  /// In en, this message translates to:
  /// **'Deactivate User?'**
  String get deactivateUser;

  /// No description provided for @managerAccess.
  ///
  /// In en, this message translates to:
  /// **'Manager access'**
  String get managerAccess;

  /// No description provided for @shopRequired.
  ///
  /// In en, this message translates to:
  /// **'Shop required'**
  String get shopRequired;

  /// No description provided for @shopAssigned.
  ///
  /// In en, this message translates to:
  /// **'Shop assigned'**
  String get shopAssigned;

  /// No description provided for @unassignedCashier.
  ///
  /// In en, this message translates to:
  /// **'Unassigned cashier'**
  String get unassignedCashier;

  /// No description provided for @addCustomer.
  ///
  /// In en, this message translates to:
  /// **'Add Customer'**
  String get addCustomer;

  /// No description provided for @customerStatTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get customerStatTotal;

  /// No description provided for @customerStatActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get customerStatActive;

  /// No description provided for @customerStatInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get customerStatInactive;

  /// No description provided for @customerStatCredit.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get customerStatCredit;

  /// No description provided for @customerStatPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get customerStatPhone;

  /// No description provided for @fieldCustomerName.
  ///
  /// In en, this message translates to:
  /// **'Customer Name'**
  String get fieldCustomerName;

  /// No description provided for @fieldAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get fieldAddress;

  /// No description provided for @fieldNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get fieldNotes;

  /// No description provided for @fieldLoyaltyPoints.
  ///
  /// In en, this message translates to:
  /// **'Loyalty Points'**
  String get fieldLoyaltyPoints;

  /// No description provided for @createCustomer.
  ///
  /// In en, this message translates to:
  /// **'Create Customer'**
  String get createCustomer;

  /// No description provided for @customerInactiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get customerInactiveLabel;

  /// No description provided for @customerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search customers, phone, email...'**
  String get customerSearchHint;

  /// No description provided for @customerSalesPrefix.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get customerSalesPrefix;

  /// No description provided for @allUsers.
  ///
  /// In en, this message translates to:
  /// **'All Users'**
  String get allUsers;

  /// No description provided for @activeUsers.
  ///
  /// In en, this message translates to:
  /// **'Active Users'**
  String get activeUsers;

  /// No description provided for @cashiers.
  ///
  /// In en, this message translates to:
  /// **'Cashiers'**
  String get cashiers;

  /// No description provided for @managers.
  ///
  /// In en, this message translates to:
  /// **'Managers'**
  String get managers;

  /// No description provided for @addUser.
  ///
  /// In en, this message translates to:
  /// **'Add User'**
  String get addUser;

  /// No description provided for @usersManagement.
  ///
  /// In en, this message translates to:
  /// **'Users Management'**
  String get usersManagement;

  /// No description provided for @usersManagementSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage staff accounts, roles, shop access, and POS permissions.'**
  String get usersManagementSubtitle;

  /// No description provided for @noUsersYet.
  ///
  /// In en, this message translates to:
  /// **'No users yet'**
  String get noUsersYet;

  /// No description provided for @noUsersYetMessage.
  ///
  /// In en, this message translates to:
  /// **'Add your first user so your team can start using the POS.'**
  String get noUsersYetMessage;

  /// No description provided for @noActiveUsers.
  ///
  /// In en, this message translates to:
  /// **'No active users'**
  String get noActiveUsers;

  /// No description provided for @noActiveUsersMessage.
  ///
  /// In en, this message translates to:
  /// **'No users are currently active.'**
  String get noActiveUsersMessage;

  /// No description provided for @noCashiersFound.
  ///
  /// In en, this message translates to:
  /// **'No cashiers found'**
  String get noCashiersFound;

  /// No description provided for @noCashiersFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No cashier accounts are currently available.'**
  String get noCashiersFoundMessage;

  /// No description provided for @noManagersFound.
  ///
  /// In en, this message translates to:
  /// **'No managers found'**
  String get noManagersFound;

  /// No description provided for @noManagersFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No manager accounts are currently available.'**
  String get noManagersFoundMessage;

  /// No description provided for @customers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get customers;

  /// No description provided for @customersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage customer profiles, phone numbers, loyalty, and purchase history.'**
  String get customersSubtitle;

  /// No description provided for @customerUpdatedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Customer updated successfully'**
  String get customerUpdatedSuccess;

  /// No description provided for @customerUpdatedShort.
  ///
  /// In en, this message translates to:
  /// **'Customer updated'**
  String get customerUpdatedShort;

  /// No description provided for @customerCreated.
  ///
  /// In en, this message translates to:
  /// **'Customer created'**
  String get customerCreated;

  /// No description provided for @somethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get somethingWentWrong;

  /// No description provided for @noPhone.
  ///
  /// In en, this message translates to:
  /// **'No phone'**
  String get noPhone;

  /// No description provided for @customersNotFound.
  ///
  /// In en, this message translates to:
  /// **'No customers found'**
  String get customersNotFound;

  /// No description provided for @customersEmptyAll.
  ///
  /// In en, this message translates to:
  /// **'No customers yet'**
  String get customersEmptyAll;

  /// No description provided for @customersEmptyActive.
  ///
  /// In en, this message translates to:
  /// **'No active customers'**
  String get customersEmptyActive;

  /// No description provided for @customersEmptyInactive.
  ///
  /// In en, this message translates to:
  /// **'No inactive customers'**
  String get customersEmptyInactive;

  /// No description provided for @customersEmptyCredit.
  ///
  /// In en, this message translates to:
  /// **'No credit customers'**
  String get customersEmptyCredit;

  /// No description provided for @customersEmptyPhone.
  ///
  /// In en, this message translates to:
  /// **'No customers with phone'**
  String get customersEmptyPhone;

  /// No description provided for @customersEmptyAllMsg.
  ///
  /// In en, this message translates to:
  /// **'Add your first customer to track loyalty and purchases.'**
  String get customersEmptyAllMsg;

  /// No description provided for @customersEmptyActiveMsg.
  ///
  /// In en, this message translates to:
  /// **'No customers are currently active.'**
  String get customersEmptyActiveMsg;

  /// No description provided for @customersEmptyInactiveMsg.
  ///
  /// In en, this message translates to:
  /// **'All customers are currently active.'**
  String get customersEmptyInactiveMsg;

  /// No description provided for @customersEmptyCreditMsg.
  ///
  /// In en, this message translates to:
  /// **'No customers currently have credit or purchase balance.'**
  String get customersEmptyCreditMsg;

  /// No description provided for @customersEmptyPhoneMsg.
  ///
  /// In en, this message translates to:
  /// **'No customers have phone numbers yet.'**
  String get customersEmptyPhoneMsg;

  /// No description provided for @customersNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No customers found'**
  String get customersNoMatchTitle;

  /// No description provided for @customersNoMatchMsg.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches \"{query}\".'**
  String customersNoMatchMsg(String query);

  /// No description provided for @customersLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load customers'**
  String get customersLoadFailed;

  /// No description provided for @editCustomer.
  ///
  /// In en, this message translates to:
  /// **'Edit Customer'**
  String get editCustomer;

  /// No description provided for @editCustomerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Update customer details and loyalty points.'**
  String get editCustomerSubtitle;

  /// No description provided for @addCustomerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a customer profile for sales and loyalty.'**
  String get addCustomerSubtitle;

  /// No description provided for @hintCustomerAddress.
  ///
  /// In en, this message translates to:
  /// **'Customer address'**
  String get hintCustomerAddress;

  /// No description provided for @hintCustomerNotes.
  ///
  /// In en, this message translates to:
  /// **'Any customer notes'**
  String get hintCustomerNotes;

  /// No description provided for @deleteCustomerTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Customer?'**
  String get deleteCustomerTitle;

  /// No description provided for @deleteCustomerConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"?'**
  String deleteCustomerConfirm(String name);

  /// No description provided for @invalidCustomer.
  ///
  /// In en, this message translates to:
  /// **'Invalid customer'**
  String get invalidCustomer;

  /// No description provided for @loyaltyPointsSuffix.
  ///
  /// In en, this message translates to:
  /// **'{points} points'**
  String loyaltyPointsSuffix(int points);

  /// No description provided for @returnFindSale.
  ///
  /// In en, this message translates to:
  /// **'Find a sale to return'**
  String get returnFindSale;

  /// No description provided for @returnFindSaleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter a receipt number or amount above'**
  String get returnFindSaleSubtitle;

  /// No description provided for @returnSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'Search failed'**
  String get returnSearchFailed;

  /// No description provided for @returnNoSalesFound.
  ///
  /// In en, this message translates to:
  /// **'No sales found'**
  String get returnNoSalesFound;

  /// No description provided for @returnNoSalesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try a different receipt number or amount'**
  String get returnNoSalesSubtitle;

  /// No description provided for @returnAll.
  ///
  /// In en, this message translates to:
  /// **'Return all'**
  String get returnAll;

  /// No description provided for @deselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get deselectAll;

  /// No description provided for @refCopied.
  ///
  /// In en, this message translates to:
  /// **'Reference copied'**
  String get refCopied;

  /// No description provided for @shareReturnWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Share return receipt via WhatsApp'**
  String get shareReturnWhatsApp;

  /// No description provided for @salesHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales history'**
  String get salesHistoryTitle;

  /// No description provided for @allSalesLoaded.
  ///
  /// In en, this message translates to:
  /// **'All sales loaded'**
  String get allSalesLoaded;

  /// No description provided for @saleReceiptFailure.
  ///
  /// In en, this message translates to:
  /// **'Failed to generate receipt PDF'**
  String get saleReceiptFailure;

  /// No description provided for @returnItemsAction.
  ///
  /// In en, this message translates to:
  /// **'Return items from this sale'**
  String get returnItemsAction;

  /// No description provided for @salesCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load sales'**
  String get salesCouldNotLoad;

  /// No description provided for @saleComplete.
  ///
  /// In en, this message translates to:
  /// **'Sale complete!'**
  String get saleComplete;

  /// No description provided for @savedOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved offline'**
  String get savedOffline;

  /// No description provided for @saleOfflineReceiptNote.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. A final receipt number is assigned once it syncs; you can share this temporary reference now.'**
  String get saleOfflineReceiptNote;

  /// No description provided for @tapToCopy.
  ///
  /// In en, this message translates to:
  /// **'Tap to copy'**
  String get tapToCopy;

  /// No description provided for @totalPaid.
  ///
  /// In en, this message translates to:
  /// **'Total paid'**
  String get totalPaid;

  /// No description provided for @shareViaWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Share via WhatsApp'**
  String get shareViaWhatsApp;

  /// No description provided for @shareVia.
  ///
  /// In en, this message translates to:
  /// **'Share via...'**
  String get shareVia;

  /// No description provided for @newSale.
  ///
  /// In en, this message translates to:
  /// **'New sale'**
  String get newSale;

  /// No description provided for @receiptCopied.
  ///
  /// In en, this message translates to:
  /// **'Receipt number copied'**
  String get receiptCopied;

  /// No description provided for @saleSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search receipt, amount, payment...'**
  String get saleSearchHint;

  /// No description provided for @amanaPosLabel.
  ///
  /// In en, this message translates to:
  /// **'AMANAPOS'**
  String get amanaPosLabel;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @posStatusOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get posStatusOffline;

  /// No description provided for @posStatusSyncIssue.
  ///
  /// In en, this message translates to:
  /// **'Sync issue'**
  String get posStatusSyncIssue;

  /// No description provided for @posStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get posStatusPending;

  /// No description provided for @posStatusSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing'**
  String get posStatusSyncing;

  /// No description provided for @posStatusSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get posStatusSynced;

  /// No description provided for @posStatusChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get posStatusChecking;

  /// No description provided for @clearLocalDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear local data?'**
  String get clearLocalDataTitle;

  /// No description provided for @localDataCleared.
  ///
  /// In en, this message translates to:
  /// **'Local data cleared.'**
  String get localDataCleared;

  /// No description provided for @salesChipLabel.
  ///
  /// In en, this message translates to:
  /// **'SALES'**
  String get salesChipLabel;

  /// No description provided for @avgChipLabel.
  ///
  /// In en, this message translates to:
  /// **'AVG'**
  String get avgChipLabel;

  /// No description provided for @viewPendingCount.
  ///
  /// In en, this message translates to:
  /// **'View {count} pending'**
  String viewPendingCount(int count);

  /// No description provided for @loadingMore.
  ///
  /// In en, this message translates to:
  /// **'Loading more'**
  String get loadingMore;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// No description provided for @invExpiryExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get invExpiryExpired;

  /// No description provided for @invExpiryExpiringSoon.
  ///
  /// In en, this message translates to:
  /// **'Expiring Soon'**
  String get invExpiryExpiringSoon;

  /// No description provided for @invHeroExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get invHeroExport;

  /// No description provided for @invHeroScan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get invHeroScan;

  /// No description provided for @invInventoryHealth.
  ///
  /// In en, this message translates to:
  /// **'Inventory Health'**
  String get invInventoryHealth;

  /// No description provided for @invNeedsRestock.
  ///
  /// In en, this message translates to:
  /// **'Needs Restock'**
  String get invNeedsRestock;

  /// No description provided for @invInboundThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Inbound This Month'**
  String get invInboundThisMonth;

  /// No description provided for @invExpiringDays.
  ///
  /// In en, this message translates to:
  /// **'Expiring ≤30 days'**
  String get invExpiringDays;

  /// No description provided for @invQuickActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get invQuickActionsTitle;

  /// No description provided for @invReceive.
  ///
  /// In en, this message translates to:
  /// **'Receive'**
  String get invReceive;

  /// No description provided for @invStockAction.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get invStockAction;

  /// No description provided for @invVendors.
  ///
  /// In en, this message translates to:
  /// **'Vendors'**
  String get invVendors;

  /// No description provided for @invExpiry.
  ///
  /// In en, this message translates to:
  /// **'Expiry'**
  String get invExpiry;

  /// No description provided for @invHealthRingTitle.
  ///
  /// In en, this message translates to:
  /// **'Health Ring'**
  String get invHealthRingTitle;

  /// No description provided for @invHealthy.
  ///
  /// In en, this message translates to:
  /// **'Healthy'**
  String get invHealthy;

  /// No description provided for @invLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get invLow;

  /// No description provided for @invOut.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get invOut;

  /// No description provided for @invInboundVelocityTitle.
  ///
  /// In en, this message translates to:
  /// **'Inbound Velocity'**
  String get invInboundVelocityTitle;

  /// No description provided for @invExpiryTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Expiry Timeline'**
  String get invExpiryTimelineTitle;

  /// No description provided for @invRecentReceiptsTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent Receipts'**
  String get invRecentReceiptsTitle;

  /// No description provided for @invVendorBoardTitle.
  ///
  /// In en, this message translates to:
  /// **'Vendor Board'**
  String get invVendorBoardTitle;

  /// No description provided for @invRestockQueueTitle.
  ///
  /// In en, this message translates to:
  /// **'Restock Queue'**
  String get invRestockQueueTitle;

  /// No description provided for @invVendorSaved.
  ///
  /// In en, this message translates to:
  /// **'Vendor saved'**
  String get invVendorSaved;

  /// No description provided for @invVendorFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save vendor'**
  String get invVendorFailed;

  /// No description provided for @invAddFirstVendor.
  ///
  /// In en, this message translates to:
  /// **'Add your first vendor'**
  String get invAddFirstVendor;

  /// No description provided for @invSelectVendor.
  ///
  /// In en, this message translates to:
  /// **'Select vendor'**
  String get invSelectVendor;

  /// No description provided for @invAddRow.
  ///
  /// In en, this message translates to:
  /// **'Add Row'**
  String get invAddRow;

  /// No description provided for @invMovementType.
  ///
  /// In en, this message translates to:
  /// **'Movement Type'**
  String get invMovementType;

  /// No description provided for @invFieldQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get invFieldQuantity;

  /// No description provided for @invFieldReference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get invFieldReference;

  /// No description provided for @invConfirmMovement.
  ///
  /// In en, this message translates to:
  /// **'Confirm Movement'**
  String get invConfirmMovement;

  /// No description provided for @invFieldNewQuantity.
  ///
  /// In en, this message translates to:
  /// **'New Quantity'**
  String get invFieldNewQuantity;

  /// No description provided for @invFieldNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get invFieldNotes;

  /// No description provided for @invAdjustStock.
  ///
  /// In en, this message translates to:
  /// **'Adjust Stock'**
  String get invAdjustStock;

  /// No description provided for @invTransferTo.
  ///
  /// In en, this message translates to:
  /// **'Transfer To'**
  String get invTransferTo;

  /// No description provided for @invQtyToTransfer.
  ///
  /// In en, this message translates to:
  /// **'Quantity to Transfer'**
  String get invQtyToTransfer;

  /// No description provided for @invTransferStock.
  ///
  /// In en, this message translates to:
  /// **'Transfer Stock'**
  String get invTransferStock;

  /// No description provided for @invAddIn.
  ///
  /// In en, this message translates to:
  /// **'Add In'**
  String get invAddIn;

  /// No description provided for @invAdjust.
  ///
  /// In en, this message translates to:
  /// **'Adjust'**
  String get invAdjust;

  /// No description provided for @invTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get invTransfer;

  /// No description provided for @invVendorDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get invVendorDeactivate;

  /// No description provided for @bizManageLabel.
  ///
  /// In en, this message translates to:
  /// **'MANAGE'**
  String get bizManageLabel;

  /// No description provided for @bizQuickLinksLabel.
  ///
  /// In en, this message translates to:
  /// **'QUICK LINKS'**
  String get bizQuickLinksLabel;

  /// No description provided for @bizShopsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shops'**
  String get bizShopsTitle;

  /// No description provided for @live.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get live;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @bizActiveBranch.
  ///
  /// In en, this message translates to:
  /// **'Active branch'**
  String get bizActiveBranch;

  /// No description provided for @bizActiveBranches.
  ///
  /// In en, this message translates to:
  /// **'Active branches'**
  String get bizActiveBranches;

  /// No description provided for @bizProductsItem.
  ///
  /// In en, this message translates to:
  /// **'Products item'**
  String get bizProductsItem;

  /// No description provided for @bizProductsItems.
  ///
  /// In en, this message translates to:
  /// **'Products items'**
  String get bizProductsItems;

  /// No description provided for @bizUserSingular.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get bizUserSingular;

  /// No description provided for @bizUserPlural.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get bizUserPlural;

  /// No description provided for @bizReportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Browse and search all transactions'**
  String get bizReportSubtitle;

  /// No description provided for @bizCreateMyBusiness.
  ///
  /// In en, this message translates to:
  /// **'Create My Business'**
  String get bizCreateMyBusiness;

  /// No description provided for @bizAddFirstShop.
  ///
  /// In en, this message translates to:
  /// **'Add First Shop'**
  String get bizAddFirstShop;

  /// No description provided for @bizFieldBusinessName.
  ///
  /// In en, this message translates to:
  /// **'Business Name'**
  String get bizFieldBusinessName;

  /// No description provided for @bizFieldAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get bizFieldAddress;

  /// No description provided for @bizFieldPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get bizFieldPhone;

  /// No description provided for @bizFieldEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get bizFieldEmail;

  /// No description provided for @bizInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Business Information'**
  String get bizInfoTitle;

  /// No description provided for @bizInfoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Basic profile and contact details'**
  String get bizInfoSubtitle;

  /// No description provided for @bizDeactivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Deactivate Business?'**
  String get bizDeactivateTitle;

  /// No description provided for @bizFieldShopName.
  ///
  /// In en, this message translates to:
  /// **'Shop Name'**
  String get bizFieldShopName;

  /// No description provided for @shopManagement.
  ///
  /// In en, this message translates to:
  /// **'Shop Management'**
  String get shopManagement;

  /// No description provided for @shopStatTotalShops.
  ///
  /// In en, this message translates to:
  /// **'Total Shops'**
  String get shopStatTotalShops;

  /// No description provided for @shopStatActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get shopStatActive;

  /// No description provided for @shopStatInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get shopStatInactive;

  /// No description provided for @bizStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get bizStatusLabel;

  /// No description provided for @bizAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get bizAddressLabel;

  /// No description provided for @bizPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get bizPhoneLabel;

  /// No description provided for @bizEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get bizEmailLabel;

  /// No description provided for @bizShopsLabel.
  ///
  /// In en, this message translates to:
  /// **'Shops'**
  String get bizShopsLabel;

  /// No description provided for @addShop.
  ///
  /// In en, this message translates to:
  /// **'Add Shop'**
  String get addShop;

  /// No description provided for @noShopsYet.
  ///
  /// In en, this message translates to:
  /// **'No shops yet'**
  String get noShopsYet;

  /// No description provided for @firstShopMessage.
  ///
  /// In en, this message translates to:
  /// **'Add your first shop location to start managing products, sales, and cashiers.'**
  String get firstShopMessage;

  /// No description provided for @shop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get shop;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @inactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactive;

  /// No description provided for @newShop.
  ///
  /// In en, this message translates to:
  /// **'New Shop'**
  String get newShop;

  /// No description provided for @shopAddedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Shop added successfully'**
  String get shopAddedSuccessfully;

  /// No description provided for @mainBranchHint.
  ///
  /// In en, this message translates to:
  /// **'Main Branch'**
  String get mainBranchHint;

  /// No description provided for @shopNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Shop name is required'**
  String get shopNameRequired;

  /// No description provided for @nameMustBeAtLeast2Characters.
  ///
  /// In en, this message translates to:
  /// **'Name must be at least 2 characters'**
  String get nameMustBeAtLeast2Characters;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// No description provided for @khartoumCentreHint.
  ///
  /// In en, this message translates to:
  /// **'Khartoum Centre'**
  String get khartoumCentreHint;

  /// No description provided for @enterValidPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number'**
  String get enterValidPhoneNumber;

  /// No description provided for @editShop.
  ///
  /// In en, this message translates to:
  /// **'Edit shop'**
  String get editShop;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @createStaffAccountMessage.
  ///
  /// In en, this message translates to:
  /// **'Only cashier and manager accounts can be created here.'**
  String get createStaffAccountMessage;

  /// No description provided for @fullNameHint.
  ///
  /// In en, this message translates to:
  /// **'Ali Hassan'**
  String get fullNameHint;

  /// No description provided for @fullNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Full name is required'**
  String get fullNameRequired;

  /// No description provided for @invalidRoleSelected.
  ///
  /// In en, this message translates to:
  /// **'Invalid role selected'**
  String get invalidRoleSelected;

  /// No description provided for @assignCashierToShopRequired.
  ///
  /// In en, this message translates to:
  /// **'Please assign this cashier to a shop.'**
  String get assignCashierToShopRequired;

  /// No description provided for @userAddedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'User added successfully'**
  String get userAddedSuccessfully;

  /// No description provided for @autoAssignCashierToShop.
  ///
  /// In en, this message translates to:
  /// **'Will be assigned to {shopName} automatically.'**
  String autoAssignCashierToShop(String shopName);

  /// No description provided for @selectShop.
  ///
  /// In en, this message translates to:
  /// **'Select a shop'**
  String get selectShop;

  /// No description provided for @cashierShopRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Cashiers must be assigned to a shop to process sales.'**
  String get cashierShopRequiredMessage;

  /// No description provided for @cashierAssignedToShop.
  ///
  /// In en, this message translates to:
  /// **'Cashier will be assigned to {shopName}.'**
  String cashierAssignedToShop(String shopName);

  /// No description provided for @thisShop.
  ///
  /// In en, this message translates to:
  /// **'this shop'**
  String get thisShop;

  /// No description provided for @adminRoleHint.
  ///
  /// In en, this message translates to:
  /// **'Full access — can manage everything including users and settings.'**
  String get adminRoleHint;

  /// No description provided for @managerRoleHint.
  ///
  /// In en, this message translates to:
  /// **'Can view reports, manage inventory and orders.'**
  String get managerRoleHint;

  /// No description provided for @cashierRoleHint.
  ///
  /// In en, this message translates to:
  /// **'Can process sales and manage the POS terminal.'**
  String get cashierRoleHint;

  /// No description provided for @editStaffAccountMessage.
  ///
  /// In en, this message translates to:
  /// **'Only cashier and manager roles can be assigned from here.'**
  String get editStaffAccountMessage;

  /// No description provided for @adminRoleCannotBeAssigned.
  ///
  /// In en, this message translates to:
  /// **'Admin role cannot be assigned from the app'**
  String get adminRoleCannotBeAssigned;

  /// No description provided for @invalidUserSelected.
  ///
  /// In en, this message translates to:
  /// **'Invalid user selected'**
  String get invalidUserSelected;

  /// No description provided for @userUpdatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'User updated successfully'**
  String get userUpdatedSuccessfully;

  /// No description provided for @nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name is required'**
  String get nameRequired;

  /// No description provided for @unassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get unassigned;

  /// No description provided for @unassignedCashierMessage.
  ///
  /// In en, this message translates to:
  /// **'This cashier is not assigned to any shop and cannot process sales.'**
  String get unassignedCashierMessage;

  /// No description provided for @cashierAssignedToShopDetailed.
  ///
  /// In en, this message translates to:
  /// **'Assigned to {shopName}. Cashier can process sales at this shop.'**
  String cashierAssignedToShopDetailed(String shopName);

  /// No description provided for @managerAccessMessage.
  ///
  /// In en, this message translates to:
  /// **'Managers are not assigned to a single shop. They can manage business operations based on their permissions.'**
  String get managerAccessMessage;

  /// No description provided for @userDeactivatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'User deactivated successfully'**
  String get userDeactivatedSuccessfully;

  /// No description provided for @deactivateUserMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" will lose access immediately. You can reactivate them later.'**
  String deactivateUserMessage(String name);

  /// No description provided for @invalidUserId.
  ///
  /// In en, this message translates to:
  /// **'Invalid user ID'**
  String get invalidUserId;

  /// No description provided for @thisUser.
  ///
  /// In en, this message translates to:
  /// **'this user'**
  String get thisUser;

  /// No description provided for @noCashiersYet.
  ///
  /// In en, this message translates to:
  /// **'No cashiers yet'**
  String get noCashiersYet;

  /// No description provided for @noCashiersYetDescription.
  ///
  /// In en, this message translates to:
  /// **'Add your first cashier so your team can start processing sales from the POS.'**
  String get noCashiersYetDescription;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @admin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get admin;

  /// No description provided for @manager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get manager;

  /// No description provided for @cashier.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get cashier;

  /// No description provided for @deactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get deactivate;

  /// No description provided for @managerAccessHint.
  ///
  /// In en, this message translates to:
  /// **'Can manage inventory, reports and operations'**
  String get managerAccessHint;

  /// No description provided for @cashierAccessHint.
  ///
  /// In en, this message translates to:
  /// **'Can process sales and use POS terminal'**
  String get cashierAccessHint;

  /// No description provided for @adminAccessHint.
  ///
  /// In en, this message translates to:
  /// **'Can manage business settings and staff access'**
  String get adminAccessHint;

  /// No description provided for @staffAccountHint.
  ///
  /// In en, this message translates to:
  /// **'Staff account'**
  String get staffAccountHint;

  /// No description provided for @subtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotal;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @failedToLoadProducts.
  ///
  /// In en, this message translates to:
  /// **'Failed to load products'**
  String get failedToLoadProducts;

  /// No description provided for @noProductsFound.
  ///
  /// In en, this message translates to:
  /// **'No products found'**
  String get noProductsFound;

  /// No description provided for @nothingMatchesQuery.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches \"{query}\".'**
  String nothingMatchesQuery(String query);

  /// No description provided for @tryAnotherCategoryOrAddProducts.
  ///
  /// In en, this message translates to:
  /// **'Try another category or add products first.'**
  String get tryAnotherCategoryOrAddProducts;

  /// No description provided for @payment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payment;

  /// No description provided for @method.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get method;

  /// No description provided for @bankak.
  ///
  /// In en, this message translates to:
  /// **'Bankak'**
  String get bankak;

  /// No description provided for @bankTransfer.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get bankTransfer;

  /// No description provided for @cash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get cash;

  /// No description provided for @payNow.
  ///
  /// In en, this message translates to:
  /// **'Pay now'**
  String get payNow;

  /// No description provided for @bankakReadyAccount.
  ///
  /// In en, this message translates to:
  /// **'Bankak ready · Account {account}'**
  String bankakReadyAccount(String account);

  /// No description provided for @bankakAccountSetupBanner.
  ///
  /// In en, this message translates to:
  /// **'Bankak account is not set up. Tap to open settings.'**
  String get bankakAccountSetupBanner;

  /// No description provided for @bankakAccountNotSetUpMessage.
  ///
  /// In en, this message translates to:
  /// **'Bankak account is not set up. Go to Settings and add your account number first.'**
  String get bankakAccountNotSetUpMessage;

  /// No description provided for @cashierNotAssignedToShopMessage.
  ///
  /// In en, this message translates to:
  /// **'You are not assigned to a shop. Contact your manager.'**
  String get cashierNotAssignedToShopMessage;

  /// No description provided for @noShopFoundRefreshMessage.
  ///
  /// In en, this message translates to:
  /// **'No shop found. Please refresh and try again.'**
  String get noShopFoundRefreshMessage;

  /// No description provided for @clearCartQuestion.
  ///
  /// In en, this message translates to:
  /// **'Clear cart?'**
  String get clearCartQuestion;

  /// No description provided for @clearCartDescription.
  ///
  /// In en, this message translates to:
  /// **'This will remove all items from the current sale.'**
  String get clearCartDescription;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @reviewSale.
  ///
  /// In en, this message translates to:
  /// **'Review sale'**
  String get reviewSale;

  /// No description provided for @review.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get review;

  /// No description provided for @reviewCart.
  ///
  /// In en, this message translates to:
  /// **'Review cart'**
  String get reviewCart;

  /// No description provided for @cart.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get cart;

  /// No description provided for @completeSale.
  ///
  /// In en, this message translates to:
  /// **'Complete sale'**
  String get completeSale;

  /// No description provided for @completeSaleAmount.
  ///
  /// In en, this message translates to:
  /// **'Complete sale · {amount}'**
  String completeSaleAmount(String amount);

  /// No description provided for @ctReceived.
  ///
  /// In en, this message translates to:
  /// **'Amount received'**
  String get ctReceived;

  /// No description provided for @ctChange.
  ///
  /// In en, this message translates to:
  /// **'Change for customer'**
  String get ctChange;

  /// No description provided for @ctRemaining.
  ///
  /// In en, this message translates to:
  /// **'Amount remaining'**
  String get ctRemaining;

  /// No description provided for @ctExact.
  ///
  /// In en, this message translates to:
  /// **'Exact'**
  String get ctExact;

  /// No description provided for @ctPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get ctPlaceholder;

  /// No description provided for @itemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{0 items} =1{1 item} other{{count} items}}'**
  String itemCount(int count);

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @eachPrice.
  ///
  /// In en, this message translates to:
  /// **'{price} each'**
  String eachPrice(String price);

  /// No description provided for @failedToLoadSales.
  ///
  /// In en, this message translates to:
  /// **'Failed to load sales'**
  String get failedToLoadSales;

  /// No description provided for @searchReceiptAmountPaymentHint.
  ///
  /// In en, this message translates to:
  /// **'Search receipt, amount, payment...'**
  String get searchReceiptAmountPaymentHint;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @returned.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get returned;

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @allLoaded.
  ///
  /// In en, this message translates to:
  /// **'All loaded'**
  String get allLoaded;

  /// No description provided for @todaysSales.
  ///
  /// In en, this message translates to:
  /// **'Today\'s'**
  String get todaysSales;

  /// No description provided for @noMatchingSales.
  ///
  /// In en, this message translates to:
  /// **'No matching sales'**
  String get noMatchingSales;

  /// No description provided for @tryDifferentSearchTerm.
  ///
  /// In en, this message translates to:
  /// **'Try a different search term'**
  String get tryDifferentSearchTerm;

  /// No description provided for @noSalesToday.
  ///
  /// In en, this message translates to:
  /// **'No sales today'**
  String get noSalesToday;

  /// No description provided for @salesMadeTodayWillAppearHere.
  ///
  /// In en, this message translates to:
  /// **'Sales made today will appear here'**
  String get salesMadeTodayWillAppearHere;

  /// No description provided for @noPendingSales.
  ///
  /// In en, this message translates to:
  /// **'No pending sales'**
  String get noPendingSales;

  /// No description provided for @allOfflineSalesSynced.
  ///
  /// In en, this message translates to:
  /// **'All offline sales have been synced'**
  String get allOfflineSalesSynced;

  /// No description provided for @noCompletedSales.
  ///
  /// In en, this message translates to:
  /// **'No completed sales'**
  String get noCompletedSales;

  /// No description provided for @noReturnedSales.
  ///
  /// In en, this message translates to:
  /// **'No returned sales'**
  String get noReturnedSales;

  /// No description provided for @noSalesYet.
  ///
  /// In en, this message translates to:
  /// **'No sales yet'**
  String get noSalesYet;

  /// No description provided for @matchingSalesWillAppearHere.
  ///
  /// In en, this message translates to:
  /// **'Matching sales will appear here'**
  String get matchingSalesWillAppearHere;

  /// No description provided for @salesWillAppearHere.
  ///
  /// In en, this message translates to:
  /// **'Sales will appear here once you complete your first checkout'**
  String get salesWillAppearHere;

  /// No description provided for @card.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get card;

  /// No description provided for @partiallyReturned.
  ///
  /// In en, this message translates to:
  /// **'Partially returned'**
  String get partiallyReturned;

  /// No description provided for @cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// No description provided for @failed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get failed;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @todayWithTime.
  ///
  /// In en, this message translates to:
  /// **'Today {time}'**
  String todayWithTime(String time);

  /// No description provided for @yesterdayWithTime.
  ///
  /// In en, this message translates to:
  /// **'Yesterday {time}'**
  String yesterdayWithTime(String time);

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @allLoadedSales.
  ///
  /// In en, this message translates to:
  /// **'All loaded sales'**
  String get allLoadedSales;

  /// No description provided for @todaysSalesCount.
  ///
  /// In en, this message translates to:
  /// **'Today\'s sales'**
  String get todaysSalesCount;

  /// No description provided for @completedSalesCount.
  ///
  /// In en, this message translates to:
  /// **'Completed sales'**
  String get completedSalesCount;

  /// No description provided for @returnedSalesCount.
  ///
  /// In en, this message translates to:
  /// **'Returned sales'**
  String get returnedSalesCount;

  /// No description provided for @pendingSalesCount.
  ///
  /// In en, this message translates to:
  /// **'Pending sales'**
  String get pendingSalesCount;

  /// No description provided for @allLoadedRevenue.
  ///
  /// In en, this message translates to:
  /// **'All loaded revenue'**
  String get allLoadedRevenue;

  /// No description provided for @todaysRevenue.
  ///
  /// In en, this message translates to:
  /// **'Today\'s revenue'**
  String get todaysRevenue;

  /// No description provided for @completedRevenue.
  ///
  /// In en, this message translates to:
  /// **'Completed revenue'**
  String get completedRevenue;

  /// No description provided for @returnedRevenue.
  ///
  /// In en, this message translates to:
  /// **'Returned revenue'**
  String get returnedRevenue;

  /// No description provided for @pendingRevenue.
  ///
  /// In en, this message translates to:
  /// **'Pending revenue'**
  String get pendingRevenue;

  /// No description provided for @receiptNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'RECEIPT NUMBER'**
  String get receiptNumberLabel;

  /// No description provided for @temporaryReferenceLabel.
  ///
  /// In en, this message translates to:
  /// **'TEMPORARY REFERENCE'**
  String get temporaryReferenceLabel;

  /// No description provided for @salePendingSyncDescription.
  ///
  /// In en, this message translates to:
  /// **'This sale is pending sync. Returns and final receipt number are only available after the sale syncs to the server.'**
  String get salePendingSyncDescription;

  /// No description provided for @saleAlreadyRefunded.
  ///
  /// In en, this message translates to:
  /// **'This sale has already been refunded.'**
  String get saleAlreadyRefunded;

  /// No description provided for @preparingReceipt.
  ///
  /// In en, this message translates to:
  /// **'Preparing receipt...'**
  String get preparingReceipt;

  /// No description provided for @shareReceiptPdf.
  ///
  /// In en, this message translates to:
  /// **'Share receipt PDF'**
  String get shareReceiptPdf;

  /// No description provided for @receiptPdfShareHint.
  ///
  /// In en, this message translates to:
  /// **'The receipt will be shared as a PDF file. Choose WhatsApp from the share options.'**
  String get receiptPdfShareHint;

  /// No description provided for @noItemDetailsAvailable.
  ///
  /// In en, this message translates to:
  /// **'No item details available'**
  String get noItemDetailsAvailable;

  /// No description provided for @wallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get wallet;

  /// No description provided for @receipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receipt;

  /// No description provided for @amanaReceipt.
  ///
  /// In en, this message translates to:
  /// **'AmanaPOS Receipt'**
  String get amanaReceipt;

  /// No description provided for @salesReceipt.
  ///
  /// In en, this message translates to:
  /// **'Sales Receipt'**
  String get salesReceipt;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @item.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get item;

  /// No description provided for @qty.
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get qty;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @offlineSalePdfWarning.
  ///
  /// In en, this message translates to:
  /// **'Offline sale - final server confirmation may still be pending.'**
  String get offlineSalePdfWarning;

  /// No description provided for @thankYouForPurchase.
  ///
  /// In en, this message translates to:
  /// **'Thank you for your purchase.'**
  String get thankYouForPurchase;

  /// No description provided for @poweredByAmanaPOS.
  ///
  /// In en, this message translates to:
  /// **'Powered by AmanaPOS'**
  String get poweredByAmanaPOS;

  /// No description provided for @processReturn.
  ///
  /// In en, this message translates to:
  /// **'Process return'**
  String get processReturn;

  /// No description provided for @returnSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Receipt number, amount...'**
  String get returnSearchHint;

  /// No description provided for @returnSearchHelper.
  ///
  /// In en, this message translates to:
  /// **'Receipt number, amount, or customer name'**
  String get returnSearchHelper;

  /// No description provided for @pleaseTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Please try again'**
  String get pleaseTryAgain;

  /// No description provided for @returnPendingSyncCannotReturn.
  ///
  /// In en, this message translates to:
  /// **'Pending sync — cannot return yet'**
  String get returnPendingSyncCannotReturn;

  /// No description provided for @returnAlreadyProcessed.
  ///
  /// In en, this message translates to:
  /// **'Already {status}'**
  String returnAlreadyProcessed(String status);

  /// No description provided for @originalSale.
  ///
  /// In en, this message translates to:
  /// **'Original sale'**
  String get originalSale;

  /// No description provided for @tapItemsToSelect.
  ///
  /// In en, this message translates to:
  /// **'Tap items to select'**
  String get tapItemsToSelect;

  /// No description provided for @refundTotal.
  ///
  /// In en, this message translates to:
  /// **'Refund total'**
  String get refundTotal;

  /// No description provided for @items.
  ///
  /// In en, this message translates to:
  /// **'items'**
  String get items;

  /// No description provided for @selectItemsToReturn.
  ///
  /// In en, this message translates to:
  /// **'Select items to return'**
  String get selectItemsToReturn;

  /// Shows number of items selected out of total
  ///
  /// In en, this message translates to:
  /// **'{selectedCount} of {totalCount} items selected'**
  String itemsSelected(Object selectedCount, Object totalCount);

  /// No description provided for @sold.
  ///
  /// In en, this message translates to:
  /// **'sold'**
  String get sold;

  /// No description provided for @returnProcessed.
  ///
  /// In en, this message translates to:
  /// **'Return processed!'**
  String get returnProcessed;

  /// No description provided for @stockRestored.
  ///
  /// In en, this message translates to:
  /// **'Stock restored'**
  String get stockRestored;

  /// No description provided for @receiptReady.
  ///
  /// In en, this message translates to:
  /// **'Receipt ready to share'**
  String get receiptReady;

  /// No description provided for @returnReference.
  ///
  /// In en, this message translates to:
  /// **'Return reference'**
  String get returnReference;

  /// No description provided for @noReturnedItems.
  ///
  /// In en, this message translates to:
  /// **'No returned items found'**
  String get noReturnedItems;

  /// No description provided for @totalRefunded.
  ///
  /// In en, this message translates to:
  /// **'Total refunded'**
  String get totalRefunded;

  /// No description provided for @returnReceipt.
  ///
  /// In en, this message translates to:
  /// **'Return receipt'**
  String get returnReceipt;

  /// No description provided for @ref.
  ///
  /// In en, this message translates to:
  /// **'Ref'**
  String get ref;

  /// No description provided for @refund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get refund;

  /// No description provided for @original.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get original;

  /// No description provided for @cashRefund.
  ///
  /// In en, this message translates to:
  /// **'Cash refund'**
  String get cashRefund;

  /// No description provided for @settingsSynced.
  ///
  /// In en, this message translates to:
  /// **'SYNCED'**
  String get settingsSynced;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get commonActive;

  /// No description provided for @commonSetup.
  ///
  /// In en, this message translates to:
  /// **'Setup'**
  String get commonSetup;

  /// No description provided for @commonChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get commonChange;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @settingsBankakNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Not configured — add Bankak to accept sales'**
  String get settingsBankakNotConfigured;

  /// No description provided for @settingsBankakReady.
  ///
  /// In en, this message translates to:
  /// **'Account {account} · ready for POS sales'**
  String settingsBankakReady(String account);

  /// No description provided for @settingsProfileSubtitleFallback.
  ///
  /// In en, this message translates to:
  /// **'Name, email and contact details'**
  String get settingsProfileSubtitleFallback;

  /// No description provided for @settingsSignOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get settingsSignOutTitle;

  /// No description provided for @settingsSignOutMessage.
  ///
  /// In en, this message translates to:
  /// **'Make sure all your sales are synced before signing out. Offline sales that have not synced will be lost.'**
  String get settingsSignOutMessage;

  /// No description provided for @noBusinessesYet.
  ///
  /// In en, this message translates to:
  /// **'No businesses yet'**
  String get noBusinessesYet;

  /// No description provided for @createFirstBusinessToGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Create your first business to get started.'**
  String get createFirstBusinessToGetStarted;

  /// No description provided for @addBusiness.
  ///
  /// In en, this message translates to:
  /// **'Add Business'**
  String get addBusiness;

  /// No description provided for @noStockEntriesYet.
  ///
  /// In en, this message translates to:
  /// **'No stock entries yet'**
  String get noStockEntriesYet;

  /// No description provided for @addStockToStartTracking.
  ///
  /// In en, this message translates to:
  /// **'Add stock for your products to start tracking inventory.'**
  String get addStockToStartTracking;

  /// No description provided for @noHealthyStockItems.
  ///
  /// In en, this message translates to:
  /// **'No healthy stock items'**
  String get noHealthyStockItems;

  /// No description provided for @noProductsInHealthyStockState.
  ///
  /// In en, this message translates to:
  /// **'No products are currently in a healthy stock state.'**
  String get noProductsInHealthyStockState;

  /// No description provided for @noLowStockItems.
  ///
  /// In en, this message translates to:
  /// **'No low stock items'**
  String get noLowStockItems;

  /// No description provided for @noProductsLowOnStock.
  ///
  /// In en, this message translates to:
  /// **'Everything looks good. No products are currently low on stock.'**
  String get noProductsLowOnStock;

  /// No description provided for @noOutOfStockItems.
  ///
  /// In en, this message translates to:
  /// **'No out of stock items'**
  String get noOutOfStockItems;

  /// No description provided for @noProductsOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Great. No products are currently out of stock.'**
  String get noProductsOutOfStock;

  /// No description provided for @addStock.
  ///
  /// In en, this message translates to:
  /// **'Add Stock'**
  String get addStock;

  /// No description provided for @noNotificationsYet.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get noNotificationsYet;

  /// No description provided for @allCaughtUpNewNotificationsWillAppearHere.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up. New notifications will appear here.'**
  String get allCaughtUpNewNotificationsWillAppearHere;

  /// No description provided for @salesViewTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get salesViewTransactions;

  /// No description provided for @salesViewReports.
  ///
  /// In en, this message translates to:
  /// **'Reports & Statistics'**
  String get salesViewReports;

  /// No description provided for @customer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customer;

  /// No description provided for @avgSale.
  ///
  /// In en, this message translates to:
  /// **'Avg sale'**
  String get avgSale;

  /// No description provided for @refunds.
  ///
  /// In en, this message translates to:
  /// **'Refunds'**
  String get refunds;

  /// No description provided for @reportsComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Reports & Statistics are coming soon.'**
  String get reportsComingSoon;

  /// No description provided for @reportsRevenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get reportsRevenue;

  /// No description provided for @reportsGross.
  ///
  /// In en, this message translates to:
  /// **'Gross'**
  String get reportsGross;

  /// No description provided for @reportsNet.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get reportsNet;

  /// No description provided for @revenueAndSalesTrend.
  ///
  /// In en, this message translates to:
  /// **'Revenue & Sales Trend'**
  String get revenueAndSalesTrend;

  /// No description provided for @paymentMethodsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment Methods'**
  String get paymentMethodsTitle;

  /// No description provided for @peakHoursTitle.
  ///
  /// In en, this message translates to:
  /// **'Peak Hours'**
  String get peakHoursTitle;

  /// No description provided for @topProductsTitle.
  ///
  /// In en, this message translates to:
  /// **'Top Products'**
  String get topProductsTitle;

  /// No description provided for @topCategoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Top Categories'**
  String get topCategoriesTitle;

  /// No description provided for @dayOfWeekTitle.
  ///
  /// In en, this message translates to:
  /// **'Day of Week'**
  String get dayOfWeekTitle;

  /// No description provided for @selectDateRange.
  ///
  /// In en, this message translates to:
  /// **'Select date range'**
  String get selectDateRange;

  /// No description provided for @reportsNoSalesInRange.
  ///
  /// In en, this message translates to:
  /// **'No sales in this period.'**
  String get reportsNoSalesInRange;

  /// No description provided for @reportsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Failed to load report.'**
  String get reportsLoadError;

  /// No description provided for @reportsRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh report'**
  String get reportsRefresh;

  /// No description provided for @thisWeek.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get thisWeek;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get thisMonth;

  /// No description provided for @reportsNetSales.
  ///
  /// In en, this message translates to:
  /// **'Net Sales'**
  String get reportsNetSales;

  /// No description provided for @reportsSalesCount.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get reportsSalesCount;

  /// No description provided for @searchSalesHistoryHint.
  ///
  /// In en, this message translates to:
  /// **'Search by receipt or customer'**
  String get searchSalesHistoryHint;

  /// No description provided for @taxLabel.
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get taxLabel;

  /// No description provided for @taxWithRate.
  ///
  /// In en, this message translates to:
  /// **'Tax ({taxName} {taxRate}%)'**
  String taxWithRate(String taxName, String taxRate);

  /// No description provided for @taxWithRatePercent.
  ///
  /// In en, this message translates to:
  /// **'Tax ({taxRate}%)'**
  String taxWithRatePercent(String taxRate);

  /// No description provided for @totalInclTax.
  ///
  /// In en, this message translates to:
  /// **'Total (incl. {taxName} {taxRate}%)'**
  String totalInclTax(String taxName, String taxRate);

  /// No description provided for @taxIncluded.
  ///
  /// In en, this message translates to:
  /// **'Tax included'**
  String get taxIncluded;

  /// No description provided for @taxCollected.
  ///
  /// In en, this message translates to:
  /// **'Tax Collected'**
  String get taxCollected;

  /// No description provided for @taxDisabled.
  ///
  /// In en, this message translates to:
  /// **'Tax disabled'**
  String get taxDisabled;

  /// No description provided for @pricesIncludeTax.
  ///
  /// In en, this message translates to:
  /// **'Prices include tax'**
  String get pricesIncludeTax;

  /// No description provided for @pricesExcludeTax.
  ///
  /// In en, this message translates to:
  /// **'Prices exclude tax'**
  String get pricesExcludeTax;

  /// No description provided for @posRowInStock.
  ///
  /// In en, this message translates to:
  /// **'{count} in stock'**
  String posRowInStock(String count);

  /// No description provided for @posRowLowStock.
  ///
  /// In en, this message translates to:
  /// **'Low stock · {count}'**
  String posRowLowStock(String count);

  /// No description provided for @posRowOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get posRowOutOfStock;

  /// No description provided for @cashReceived.
  ///
  /// In en, this message translates to:
  /// **'Cash received'**
  String get cashReceived;

  /// No description provided for @exactAmount.
  ///
  /// In en, this message translates to:
  /// **'Exact'**
  String get exactAmount;

  /// No description provided for @changeDue.
  ///
  /// In en, this message translates to:
  /// **'Change due'**
  String get changeDue;

  /// No description provided for @posKeypad.
  ///
  /// In en, this message translates to:
  /// **'Quick sale'**
  String get posKeypad;

  /// No description provided for @posItems.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get posItems;

  /// No description provided for @posCustomAmount.
  ///
  /// In en, this message translates to:
  /// **'Custom amount'**
  String get posCustomAmount;

  /// No description provided for @posEnterAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount'**
  String get posEnterAmount;

  /// No description provided for @posAddToTicket.
  ///
  /// In en, this message translates to:
  /// **'Add to ticket'**
  String get posAddToTicket;

  /// No description provided for @posAddedToTicket.
  ///
  /// In en, this message translates to:
  /// **'Added to ticket'**
  String get posAddedToTicket;

  /// No description provided for @posAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get posAddNote;

  /// No description provided for @posNoteHint.
  ///
  /// In en, this message translates to:
  /// **'What is it for?'**
  String get posNoteHint;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInTitle;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number to receive a verification code.'**
  String get signInSubtitle;

  /// No description provided for @signInWrongCountry.
  ///
  /// In en, this message translates to:
  /// **'This number belongs to another country. Choose the right country above.'**
  String get signInWrongCountry;

  /// No description provided for @signInInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid mobile number, for example 912 345 678.'**
  String get signInInvalidNumber;

  /// No description provided for @signInNeedAccess.
  ///
  /// In en, this message translates to:
  /// **'Need access or want to register? Contact AmanaPOS support.'**
  String get signInNeedAccess;

  /// No description provided for @countryTitle.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get countryTitle;

  /// No description provided for @countrySudan.
  ///
  /// In en, this message translates to:
  /// **'Sudan'**
  String get countrySudan;

  /// No description provided for @countryUae.
  ///
  /// In en, this message translates to:
  /// **'UAE'**
  String get countryUae;

  /// No description provided for @codeTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter code'**
  String get codeTitle;

  /// No description provided for @codeSentTo.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {phone}.'**
  String codeSentTo(String phone);

  /// No description provided for @codeWrongNumber.
  ///
  /// In en, this message translates to:
  /// **'Change number'**
  String get codeWrongNumber;

  /// No description provided for @codeResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {time}'**
  String codeResendIn(String time);

  /// No description provided for @codeVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying…'**
  String get codeVerifying;

  /// No description provided for @codeVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get codeVerified;

  /// No description provided for @pinCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create a PIN code'**
  String get pinCreateTitle;

  /// No description provided for @pinCreateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose 4 digits to open the app on this phone. This is not the SMS code.'**
  String get pinCreateSubtitle;

  /// No description provided for @pinConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm your PIN'**
  String get pinConfirmTitle;

  /// No description provided for @pinConfirmSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the same 4 digits again.'**
  String get pinConfirmSubtitle;

  /// No description provided for @pinEnterTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN'**
  String get pinEnterTitle;

  /// No description provided for @pinWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back, {name}'**
  String pinWelcomeBack(String name);

  /// No description provided for @pinMismatch.
  ///
  /// In en, this message translates to:
  /// **'PINs don\'t match. Start again.'**
  String get pinMismatch;

  /// No description provided for @pinWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN. Try again.'**
  String get pinWrong;

  /// No description provided for @pinTaken.
  ///
  /// In en, this message translates to:
  /// **'This PIN is already in use. Choose another.'**
  String get pinTaken;

  /// No description provided for @pinUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get pinUnavailable;

  /// No description provided for @pinNotYou.
  ///
  /// In en, this message translates to:
  /// **'Not {name}?'**
  String pinNotYou(String name);

  /// No description provided for @pinUseDifferentAccount.
  ///
  /// In en, this message translates to:
  /// **'Use a different account'**
  String get pinUseDifferentAccount;

  /// No description provided for @pinForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot your PIN?'**
  String get pinForgot;

  /// No description provided for @pinLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts'**
  String get pinLockedTitle;

  /// No description provided for @pinLockedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try again in {time}.'**
  String pinLockedSubtitle(String time);

  /// No description provided for @pinCurrentTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter current PIN'**
  String get pinCurrentTitle;

  /// No description provided for @pinCurrentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm it\'s you before changing your PIN.'**
  String get pinCurrentSubtitle;

  /// No description provided for @pinNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New PIN'**
  String get pinNewTitle;

  /// No description provided for @pinNewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a new 4-digit PIN.'**
  String get pinNewSubtitle;

  /// No description provided for @pinConfirmNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm new PIN'**
  String get pinConfirmNewTitle;

  /// No description provided for @pinUpdated.
  ///
  /// In en, this message translates to:
  /// **'PIN updated.'**
  String get pinUpdated;

  /// No description provided for @pinBiometricFace.
  ///
  /// In en, this message translates to:
  /// **'Face ID'**
  String get pinBiometricFace;

  /// No description provided for @pinBiometricFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint'**
  String get pinBiometricFingerprint;

  /// No description provided for @pinBiometricGeneric.
  ///
  /// In en, this message translates to:
  /// **'Biometrics'**
  String get pinBiometricGeneric;

  /// No description provided for @pinBiometricReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock AmanaPOS'**
  String get pinBiometricReason;

  /// No description provided for @pinBiometricEnableTitle.
  ///
  /// In en, this message translates to:
  /// **'Use {method} to unlock?'**
  String pinBiometricEnableTitle(String method);

  /// No description provided for @pinBiometricEnableBody.
  ///
  /// In en, this message translates to:
  /// **'Unlock AmanaPOS in a glance. Your PIN still works any time.'**
  String get pinBiometricEnableBody;

  /// No description provided for @pinBiometricEnable.
  ///
  /// In en, this message translates to:
  /// **'Turn on {method}'**
  String pinBiometricEnable(String method);

  /// No description provided for @pinBiometricNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get pinBiometricNotNow;

  /// No description provided for @menuLock.
  ///
  /// In en, this message translates to:
  /// **'Lock'**
  String get menuLock;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get commonLoading;

  /// No description provided for @homeStatusLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get homeStatusLive;

  /// No description provided for @homeStatusCached.
  ///
  /// In en, this message translates to:
  /// **'Cached'**
  String get homeStatusCached;

  /// No description provided for @homeStatusOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline sales included'**
  String get homeStatusOffline;

  /// No description provided for @homeGrossSales.
  ///
  /// In en, this message translates to:
  /// **'Net sales'**
  String get homeGrossSales;

  /// No description provided for @homeStatSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get homeStatSales;

  /// No description provided for @homeStatAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get homeStatAverage;

  /// No description provided for @homeStatRefunds.
  ///
  /// In en, this message translates to:
  /// **'Refunds'**
  String get homeStatRefunds;

  /// No description provided for @homePayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get homePayments;

  /// No description provided for @homeTopSellers.
  ///
  /// In en, this message translates to:
  /// **'Top sellers'**
  String get homeTopSellers;

  /// No description provided for @homeManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get homeManage;

  /// No description provided for @homeSoldQty.
  ///
  /// In en, this message translates to:
  /// **'{qty} sold'**
  String homeSoldQty(String qty);

  /// No description provided for @homeShopsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 branch} other{{count} branches}}'**
  String homeShopsCount(int count);

  /// No description provided for @homeProductsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String homeProductsCount(int count);

  /// No description provided for @homeUsersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 user} other{{count} users}}'**
  String homeUsersCount(int count);

  /// No description provided for @homeNoSalesTitle.
  ///
  /// In en, this message translates to:
  /// **'No sales yet today'**
  String get homeNoSalesTitle;

  /// No description provided for @homeNoSalesBody.
  ///
  /// In en, this message translates to:
  /// **'Your sales will appear here after your first sale.'**
  String get homeNoSalesBody;

  /// No description provided for @homeStartSelling.
  ///
  /// In en, this message translates to:
  /// **'Start selling'**
  String get homeStartSelling;

  /// No description provided for @homePlanNone.
  ///
  /// In en, this message translates to:
  /// **'No active subscription'**
  String get homePlanNone;

  /// No description provided for @homePlanContact.
  ///
  /// In en, this message translates to:
  /// **'Contact support to activate your plan'**
  String get homePlanContact;

  /// No description provided for @homePlanFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get homePlanFree;

  /// No description provided for @homePlanPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid plan'**
  String get homePlanPaid;

  /// No description provided for @homePlanInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get homePlanInactive;

  /// No description provided for @homePlanNoExpiry.
  ///
  /// In en, this message translates to:
  /// **'No expiry'**
  String get homePlanNoExpiry;

  /// No description provided for @homePlanExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get homePlanExpired;

  /// No description provided for @homeChartSemantics.
  ///
  /// In en, this message translates to:
  /// **'Sales by hour. Busiest hour: {hour}.'**
  String homeChartSemantics(String hour);

  /// No description provided for @homeBusinessTime.
  ///
  /// In en, this message translates to:
  /// **'Times in business time ({zone})'**
  String homeBusinessTime(String zone);

  /// No description provided for @homePlanEndsOn.
  ///
  /// In en, this message translates to:
  /// **'Ends {date}'**
  String homePlanEndsOn(String date);

  /// No description provided for @homePlanDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day left} other{{count} days left}}'**
  String homePlanDaysLeft(int count);

  /// No description provided for @homePlanLimits.
  ///
  /// In en, this message translates to:
  /// **'Shops {shops} · Products {products} · Users {users}'**
  String homePlanLimits(String shops, String products, String users);

  /// No description provided for @homePlanLimitsSingle.
  ///
  /// In en, this message translates to:
  /// **'Products {products} · Users {users}'**
  String homePlanLimitsSingle(String products, String users);

  /// No description provided for @homePlanUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get homePlanUnlimited;

  /// No description provided for @homePayCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get homePayCard;

  /// No description provided for @homePayBankTransfer.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get homePayBankTransfer;

  /// No description provided for @homePayWallet.
  ///
  /// In en, this message translates to:
  /// **'Mobile wallet'**
  String get homePayWallet;

  /// No description provided for @homePayLoyalty.
  ///
  /// In en, this message translates to:
  /// **'Loyalty points'**
  String get homePayLoyalty;

  /// No description provided for @homePayCredit.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get homePayCredit;

  /// No description provided for @homePaySplit.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get homePaySplit;

  /// No description provided for @homePayOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get homePayOther;

  /// No description provided for @homePlanPriceMonthly.
  ///
  /// In en, this message translates to:
  /// **'{price} a month'**
  String homePlanPriceMonthly(String price);

  /// No description provided for @homePlanPriceYearly.
  ///
  /// In en, this message translates to:
  /// **'{price} a year'**
  String homePlanPriceYearly(String price);

  /// No description provided for @homeReportsHint.
  ///
  /// In en, this message translates to:
  /// **'All transactions'**
  String get homeReportsHint;

  /// No description provided for @pcSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search name, SKU or barcode'**
  String get pcSearchHint;

  /// No description provided for @pcCount.
  ///
  /// In en, this message translates to:
  /// **'{count} products'**
  String pcCount(String count);

  /// No description provided for @pcChipCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get pcChipCategory;

  /// No description provided for @pcInStock.
  ///
  /// In en, this message translates to:
  /// **'{qty} in stock'**
  String pcInStock(String qty);

  /// No description provided for @pcLeft.
  ///
  /// In en, this message translates to:
  /// **'{qty} left'**
  String pcLeft(String qty);

  /// No description provided for @pcOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get pcOutOfStock;

  /// No description provided for @pcSwipeStock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get pcSwipeStock;

  /// No description provided for @pcNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get pcNoMatches;

  /// No description provided for @pcNoMatchesBody.
  ///
  /// In en, this message translates to:
  /// **'Try another name, SKU or barcode.'**
  String get pcNoMatchesBody;

  /// No description provided for @pcErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load products'**
  String get pcErrorTitle;

  /// No description provided for @pcErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get pcErrorBody;

  /// No description provided for @pcAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get pcAllCategories;

  /// No description provided for @pcShowingSaved.
  ///
  /// In en, this message translates to:
  /// **'Showing saved products'**
  String get pcShowingSaved;

  /// No description provided for @pcDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String pcDeleteTitle(String name);

  /// No description provided for @pcDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This removes it from your catalog. Past sales keep their records.'**
  String get pcDeleteBody;

  /// No description provided for @pcDeleted.
  ///
  /// In en, this message translates to:
  /// **'Product deleted'**
  String get pcDeleted;

  /// No description provided for @pcUpdateStock.
  ///
  /// In en, this message translates to:
  /// **'Update stock'**
  String get pcUpdateStock;

  /// No description provided for @pcByShop.
  ///
  /// In en, this message translates to:
  /// **'By shop'**
  String get pcByShop;

  /// No description provided for @pcDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get pcDetails;

  /// No description provided for @pcUnitsShort.
  ///
  /// In en, this message translates to:
  /// **'units'**
  String get pcUnitsShort;

  /// No description provided for @pcNoStockYet.
  ///
  /// In en, this message translates to:
  /// **'No stock recorded yet'**
  String get pcNoStockYet;

  /// No description provided for @pcStockNotTracked.
  ///
  /// In en, this message translates to:
  /// **'Stock is not tracked for this product'**
  String get pcStockNotTracked;

  /// No description provided for @usAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get usAdd;

  /// No description provided for @usRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get usRemove;

  /// No description provided for @usCount.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get usCount;

  /// No description provided for @usMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get usMove;

  /// No description provided for @usHintAdd.
  ///
  /// In en, this message translates to:
  /// **'New stock arrived or was found.'**
  String get usHintAdd;

  /// No description provided for @usHintRemove.
  ///
  /// In en, this message translates to:
  /// **'Damaged, lost or used up.'**
  String get usHintRemove;

  /// No description provided for @usHintCount.
  ///
  /// In en, this message translates to:
  /// **'Type what you counted on the shelf. Stock is set to this number.'**
  String get usHintCount;

  /// No description provided for @usHintMove.
  ///
  /// In en, this message translates to:
  /// **'Send stock to another shop.'**
  String get usHintMove;

  /// No description provided for @usFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get usFrom;

  /// No description provided for @usTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get usTo;

  /// No description provided for @usAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get usAfter;

  /// No description provided for @usExpiryDate.
  ///
  /// In en, this message translates to:
  /// **'Expiry date'**
  String get usExpiryDate;

  /// No description provided for @usNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get usNote;

  /// No description provided for @usSaveAdd.
  ///
  /// In en, this message translates to:
  /// **'Add {qty}'**
  String usSaveAdd(String qty);

  /// No description provided for @usSaveRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {qty}'**
  String usSaveRemove(String qty);

  /// No description provided for @usSaveCount.
  ///
  /// In en, this message translates to:
  /// **'Set count to {qty}'**
  String usSaveCount(String qty);

  /// No description provided for @usSaveMove.
  ///
  /// In en, this message translates to:
  /// **'Move {qty}'**
  String usSaveMove(String qty);

  /// No description provided for @usSaved.
  ///
  /// In en, this message translates to:
  /// **'Stock updated'**
  String get usSaved;

  /// No description provided for @usNotEnough.
  ///
  /// In en, this message translates to:
  /// **'Not enough stock in this shop'**
  String get usNotEnough;

  /// No description provided for @usPickDifferentShop.
  ///
  /// In en, this message translates to:
  /// **'Choose two different shops'**
  String get usPickDifferentShop;

  /// No description provided for @usEnterQuantity.
  ///
  /// In en, this message translates to:
  /// **'Enter a quantity'**
  String get usEnterQuantity;

  /// No description provided for @pfTrackStock.
  ///
  /// In en, this message translates to:
  /// **'Track stock'**
  String get pfTrackStock;

  /// No description provided for @pfTrackStockHint.
  ///
  /// In en, this message translates to:
  /// **'Counts stock and warns when it runs low.'**
  String get pfTrackStockHint;

  /// No description provided for @pfTrackStockOffHint.
  ///
  /// In en, this message translates to:
  /// **'Quantity is not counted and sales are never blocked. Stored stock is kept.'**
  String get pfTrackStockOffHint;

  /// No description provided for @pfStartingStock.
  ///
  /// In en, this message translates to:
  /// **'Starting stock'**
  String get pfStartingStock;

  /// No description provided for @pfMoreDetails.
  ///
  /// In en, this message translates to:
  /// **'More details'**
  String get pfMoreDetails;

  /// No description provided for @pfFewerDetails.
  ///
  /// In en, this message translates to:
  /// **'Fewer details'**
  String get pfFewerDetails;

  /// No description provided for @pfLowStockAlert.
  ///
  /// In en, this message translates to:
  /// **'Low stock alert'**
  String get pfLowStockAlert;

  /// No description provided for @pfExpiryAlert.
  ///
  /// In en, this message translates to:
  /// **'Expiry alert'**
  String get pfExpiryAlert;

  /// No description provided for @pfExpiryDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days before'**
  String pfExpiryDays(String days);

  /// No description provided for @pfAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get pfAddPhoto;

  /// No description provided for @pfChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get pfChangePhoto;

  /// No description provided for @pfDeleteProduct.
  ///
  /// In en, this message translates to:
  /// **'Delete product'**
  String get pfDeleteProduct;

  /// No description provided for @pfCategoryNameHint.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get pfCategoryNameHint;

  /// No description provided for @pfGeneralHint.
  ///
  /// In en, this message translates to:
  /// **'Used when you pick nothing'**
  String get pfGeneralHint;

  /// No description provided for @pfEnterName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get pfEnterName;

  /// No description provided for @pfEnterPrice.
  ///
  /// In en, this message translates to:
  /// **'Enter a price'**
  String get pfEnterPrice;

  /// No description provided for @pfStockRowValue.
  ///
  /// In en, this message translates to:
  /// **'{qty} {unit}'**
  String pfStockRowValue(String qty, String unit);

  /// No description provided for @pfUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get pfUnit;

  /// No description provided for @pfBarcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get pfBarcode;

  /// No description provided for @pfCostPrice.
  ///
  /// In en, this message translates to:
  /// **'Cost price'**
  String get pfCostPrice;

  /// No description provided for @pfSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get pfSaving;

  /// No description provided for @ctCountTitle.
  ///
  /// In en, this message translates to:
  /// **'{count} categories'**
  String ctCountTitle(String count);

  /// No description provided for @ctEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create a category to group products and find them faster.'**
  String get ctEmptyBody;

  /// No description provided for @ctDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete category'**
  String get ctDelete;

  /// No description provided for @ctDeleteNote.
  ///
  /// In en, this message translates to:
  /// **'Its products stay in your catalog without a category.'**
  String get ctDeleteNote;

  /// No description provided for @ctInThis.
  ///
  /// In en, this message translates to:
  /// **'{count} products in this category'**
  String ctInThis(String count);

  /// No description provided for @ctNoProducts.
  ///
  /// In en, this message translates to:
  /// **'No products in this category'**
  String get ctNoProducts;

  /// No description provided for @ctNoProductsBody.
  ///
  /// In en, this message translates to:
  /// **'Products you add here will show up in this category.'**
  String get ctNoProductsBody;

  /// No description provided for @ctDescHint.
  ///
  /// In en, this message translates to:
  /// **'What goes in this category'**
  String get ctDescHint;

  /// No description provided for @ctEnterName.
  ///
  /// In en, this message translates to:
  /// **'Enter a category name'**
  String get ctEnterName;

  /// No description provided for @stReceive.
  ///
  /// In en, this message translates to:
  /// **'Receive stock'**
  String get stReceive;

  /// No description provided for @stReceiveHint.
  ///
  /// In en, this message translates to:
  /// **'Record a delivery'**
  String get stReceiveHint;

  /// No description provided for @stAddStock.
  ///
  /// In en, this message translates to:
  /// **'Add stock'**
  String get stAddStock;

  /// No description provided for @stAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get stAttention;

  /// No description provided for @stExpiring.
  ///
  /// In en, this message translates to:
  /// **'Expiring'**
  String get stExpiring;

  /// No description provided for @stAllGood.
  ///
  /// In en, this message translates to:
  /// **'Everything is in stock'**
  String get stAllGood;

  /// No description provided for @stAllGoodBody.
  ///
  /// In en, this message translates to:
  /// **'Low and out-of-stock products will show up here.'**
  String get stAllGoodBody;

  /// No description provided for @stVendors.
  ///
  /// In en, this message translates to:
  /// **'Vendors'**
  String get stVendors;

  /// No description provided for @stReceipts.
  ///
  /// In en, this message translates to:
  /// **'Receipts'**
  String get stReceipts;

  /// No description provided for @stExpiryReport.
  ///
  /// In en, this message translates to:
  /// **'Expiry report'**
  String get stExpiryReport;

  /// No description provided for @stMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get stMore;

  /// No description provided for @fbCategoriesErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load categories'**
  String get fbCategoriesErrorTitle;

  /// No description provided for @fbInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a number, 0 or more'**
  String get fbInvalidNumber;

  /// No description provided for @fbInvalidDays.
  ///
  /// In en, this message translates to:
  /// **'Enter whole days, 1 or more'**
  String get fbInvalidDays;

  /// No description provided for @fbCategoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get fbCategoriesTitle;

  /// No description provided for @pcAddProduct.
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get pcAddProduct;

  /// No description provided for @pcEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add your first product to start selling it.'**
  String get pcEmptyBody;

  /// No description provided for @pfNewProduct.
  ///
  /// In en, this message translates to:
  /// **'New product'**
  String get pfNewProduct;

  /// No description provided for @pfEditProduct.
  ///
  /// In en, this message translates to:
  /// **'Edit product'**
  String get pfEditProduct;

  /// No description provided for @pfName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get pfName;

  /// No description provided for @pfNewCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get pfNewCategory;

  /// No description provided for @pfEditCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get pfEditCategory;

  /// No description provided for @sessionEndedSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Your session ended. Sign in again to continue.'**
  String get sessionEndedSignInAgain;

  /// No description provided for @shUnit.
  ///
  /// In en, this message translates to:
  /// **'SDG'**
  String get shUnit;

  /// No description provided for @shTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales history'**
  String get shTitle;

  /// No description provided for @shSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search receipt, customer or phone'**
  String get shSearchHint;

  /// No description provided for @shCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sale} other{{count} sales}}'**
  String shCount(int count);

  /// No description provided for @shChipDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get shChipDate;

  /// No description provided for @shDateAny.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get shDateAny;

  /// No description provided for @shDateToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get shDateToday;

  /// No description provided for @shDateYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get shDateYesterday;

  /// No description provided for @shDateLast7.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get shDateLast7;

  /// No description provided for @shDateMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get shDateMonth;

  /// No description provided for @shDateCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom range'**
  String get shDateCustom;

  /// No description provided for @shChipPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get shChipPayment;

  /// No description provided for @shPayAll.
  ///
  /// In en, this message translates to:
  /// **'All payments'**
  String get shPayAll;

  /// No description provided for @shPayCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get shPayCash;

  /// No description provided for @shPayBankak.
  ///
  /// In en, this message translates to:
  /// **'Bankak'**
  String get shPayBankak;

  /// No description provided for @shPayCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get shPayCard;

  /// No description provided for @shChipStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get shChipStatus;

  /// No description provided for @shStatusAll.
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get shStatusAll;

  /// No description provided for @shStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get shStatusCompleted;

  /// No description provided for @shStatusPartial.
  ///
  /// In en, this message translates to:
  /// **'Partly returned'**
  String get shStatusPartial;

  /// No description provided for @shStatusReturned.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get shStatusReturned;

  /// No description provided for @shStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get shStatusCancelled;

  /// No description provided for @shChipUnsynced.
  ///
  /// In en, this message translates to:
  /// **'Not synced'**
  String get shChipUnsynced;

  /// No description provided for @shPillNotSynced.
  ///
  /// In en, this message translates to:
  /// **'Not synced'**
  String get shPillNotSynced;

  /// No description provided for @shPillSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync failed'**
  String get shPillSyncFailed;

  /// No description provided for @shPillReturned.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get shPillReturned;

  /// No description provided for @shPillPartial.
  ///
  /// In en, this message translates to:
  /// **'Partly returned'**
  String get shPillPartial;

  /// No description provided for @shItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String shItems(int count);

  /// No description provided for @shWalkIn.
  ///
  /// In en, this message translates to:
  /// **'Walk-in'**
  String get shWalkIn;

  /// No description provided for @shSwipeReturn.
  ///
  /// In en, this message translates to:
  /// **'Return'**
  String get shSwipeReturn;

  /// No description provided for @shSwipeReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get shSwipeReceipt;

  /// No description provided for @shEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No sales found'**
  String get shEmptyTitle;

  /// No description provided for @shEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Try another receipt number, customer or filter.'**
  String get shEmptyBody;

  /// No description provided for @shClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get shClearFilters;

  /// No description provided for @shErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load sales'**
  String get shErrorTitle;

  /// No description provided for @shErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get shErrorBody;

  /// No description provided for @shTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get shTryAgain;

  /// No description provided for @shWhen.
  ///
  /// In en, this message translates to:
  /// **'{day} · {time}'**
  String shWhen(String day, String time);

  /// No description provided for @shReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get shReceipt;

  /// No description provided for @shDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get shDate;

  /// No description provided for @shCashier.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get shCashier;

  /// No description provided for @shShop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get shShop;

  /// No description provided for @shCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get shCustomer;

  /// No description provided for @shPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get shPayment;

  /// No description provided for @shNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get shNote;

  /// No description provided for @shItemsHeader.
  ///
  /// In en, this message translates to:
  /// **'Items · {count}'**
  String shItemsHeader(int count);

  /// No description provided for @shSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get shSubtotal;

  /// No description provided for @shDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get shDiscount;

  /// No description provided for @shTaxIncluded.
  ///
  /// In en, this message translates to:
  /// **'Includes tax {rate}%'**
  String shTaxIncluded(String rate);

  /// No description provided for @shTax.
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get shTax;

  /// No description provided for @shTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get shTotal;

  /// No description provided for @shReturnedTotal.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get shReturnedTotal;

  /// No description provided for @shRefundPending.
  ///
  /// In en, this message translates to:
  /// **'Refund pending sync'**
  String get shRefundPending;

  /// No description provided for @shRefundRejected.
  ///
  /// In en, this message translates to:
  /// **'Refund rejected'**
  String get shRefundRejected;

  /// No description provided for @shDataDriftTitle.
  ///
  /// In en, this message translates to:
  /// **'Some numbers may be off'**
  String get shDataDriftTitle;

  /// No description provided for @shDataDriftBody.
  ///
  /// In en, this message translates to:
  /// **'This phone\'s totals do not match the server. Tap Sync now; if it stays, contact support.'**
  String get shDataDriftBody;

  /// No description provided for @shNet.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get shNet;

  /// No description provided for @shReturnsHeader.
  ///
  /// In en, this message translates to:
  /// **'Returns'**
  String get shReturnsHeader;

  /// No description provided for @shReturnItems.
  ///
  /// In en, this message translates to:
  /// **'Return items'**
  String get shReturnItems;

  /// No description provided for @shShareReceipt.
  ///
  /// In en, this message translates to:
  /// **'Share receipt'**
  String get shShareReceipt;

  /// No description provided for @shCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get shCopied;

  /// No description provided for @shLineReturned.
  ///
  /// In en, this message translates to:
  /// **'{qty} returned'**
  String shLineReturned(String qty);

  /// No description provided for @shBannerPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting to sync. You can return this sale after it syncs.'**
  String get shBannerPending;

  /// No description provided for @shBannerFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sync this sale: {reason}'**
  String shBannerFailed(String reason);

  /// No description provided for @shBannerFailedNoReason.
  ///
  /// In en, this message translates to:
  /// **'Could not sync this sale.'**
  String get shBannerFailedNoReason;

  /// No description provided for @shBankakAccount.
  ///
  /// In en, this message translates to:
  /// **'Bankak ••• {last4}'**
  String shBankakAccount(String last4);

  /// No description provided for @shReceiptFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare the receipt. Try again.'**
  String get shReceiptFailed;

  /// No description provided for @rtTitle.
  ///
  /// In en, this message translates to:
  /// **'Return items'**
  String get rtTitle;

  /// No description provided for @rtSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get rtSelectAll;

  /// No description provided for @rtClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get rtClear;

  /// No description provided for @rtItemsToReturn.
  ///
  /// In en, this message translates to:
  /// **'Items to return'**
  String get rtItemsToReturn;

  /// No description provided for @rtSold.
  ///
  /// In en, this message translates to:
  /// **'Sold {qty}'**
  String rtSold(String qty);

  /// No description provided for @rtSoldReturned.
  ///
  /// In en, this message translates to:
  /// **'Sold {qty} · Returned {returned}'**
  String rtSoldReturned(String qty, String returned);

  /// No description provided for @rtQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity to return'**
  String get rtQuantity;

  /// No description provided for @rtUpTo.
  ///
  /// In en, this message translates to:
  /// **'Up to {qty}'**
  String rtUpTo(String qty);

  /// No description provided for @rtReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get rtReason;

  /// No description provided for @rtOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get rtOptional;

  /// No description provided for @rtPayBack.
  ///
  /// In en, this message translates to:
  /// **'Pay back via'**
  String get rtPayBack;

  /// No description provided for @rtFooter.
  ///
  /// In en, this message translates to:
  /// **'The refund is counted in your reports. The server restores stock once this syncs.'**
  String get rtFooter;

  /// No description provided for @rtRefundButton.
  ///
  /// In en, this message translates to:
  /// **'Refund {amount}'**
  String rtRefundButton(String amount);

  /// No description provided for @rtPickItems.
  ///
  /// In en, this message translates to:
  /// **'Select items to return'**
  String get rtPickItems;

  /// No description provided for @rtConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Refund {amount}?'**
  String rtConfirmTitle(String amount);

  /// No description provided for @rtConfirmBodyCash.
  ///
  /// In en, this message translates to:
  /// **'Give the customer {amount} in cash. Stock is restored once this syncs.'**
  String rtConfirmBodyCash(String amount);

  /// No description provided for @rtConfirmBodyOther.
  ///
  /// In en, this message translates to:
  /// **'This only records the refund. Return {amount} to the customer by {method} yourself. Stock is restored once this syncs.'**
  String rtConfirmBodyOther(String amount, String method);

  /// No description provided for @rtConfirmGo.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get rtConfirmGo;

  /// No description provided for @rtDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Return recorded'**
  String get rtDoneTitle;

  /// No description provided for @rtDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Return saved on this phone. Stock is restored once it syncs.'**
  String get rtDoneBody;

  /// No description provided for @rtReference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get rtReference;

  /// No description provided for @rtShareWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Share on WhatsApp'**
  String get rtShareWhatsApp;

  /// No description provided for @rtFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not record the return. Try again.'**
  String get rtFailed;

  /// No description provided for @rtPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Return items'**
  String get rtPickTitle;

  /// No description provided for @rtPickSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find the sale to return from.'**
  String get rtPickSubtitle;

  /// No description provided for @rtNotSynced.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get rtNotSynced;

  /// No description provided for @rtAlreadyReturned.
  ///
  /// In en, this message translates to:
  /// **'Already returned'**
  String get rtAlreadyReturned;

  /// No description provided for @rpTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get rpTitle;

  /// No description provided for @rpToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get rpToday;

  /// No description provided for @rpYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get rpYesterday;

  /// No description provided for @rpWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get rpWeek;

  /// No description provided for @rpMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get rpMonth;

  /// No description provided for @rpCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get rpCustom;

  /// No description provided for @rpNetSales.
  ///
  /// In en, this message translates to:
  /// **'Net sales'**
  String get rpNetSales;

  /// No description provided for @rpFromSales.
  ///
  /// In en, this message translates to:
  /// **'From {count} sales · average {avg}'**
  String rpFromSales(String count, String avg);

  /// No description provided for @rpGross.
  ///
  /// In en, this message translates to:
  /// **'Gross'**
  String get rpGross;

  /// No description provided for @rpReturns.
  ///
  /// In en, this message translates to:
  /// **'Returns'**
  String get rpReturns;

  /// No description provided for @rpTax.
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get rpTax;

  /// No description provided for @rpTrendHour.
  ///
  /// In en, this message translates to:
  /// **'Sales by hour'**
  String get rpTrendHour;

  /// No description provided for @rpTrendDay.
  ///
  /// In en, this message translates to:
  /// **'Sales by day'**
  String get rpTrendDay;

  /// No description provided for @rpBusiest.
  ///
  /// In en, this message translates to:
  /// **'Busiest'**
  String get rpBusiest;

  /// No description provided for @rpPayments.
  ///
  /// In en, this message translates to:
  /// **'Payment methods'**
  String get rpPayments;

  /// No description provided for @rpTopProducts.
  ///
  /// In en, this message translates to:
  /// **'Top products'**
  String get rpTopProducts;

  /// No description provided for @rpTopCategories.
  ///
  /// In en, this message translates to:
  /// **'Top categories'**
  String get rpTopCategories;

  /// No description provided for @rpPeakHours.
  ///
  /// In en, this message translates to:
  /// **'Busiest hours'**
  String get rpPeakHours;

  /// No description provided for @rpBusiestDays.
  ///
  /// In en, this message translates to:
  /// **'Busiest days'**
  String get rpBusiestDays;

  /// No description provided for @rpSold.
  ///
  /// In en, this message translates to:
  /// **'{qty} sold'**
  String rpSold(String qty);

  /// No description provided for @rpFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get rpFrom;

  /// No description provided for @rpTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get rpTo;

  /// No description provided for @rpApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get rpApply;

  /// No description provided for @rpCustomRange.
  ///
  /// In en, this message translates to:
  /// **'Custom range'**
  String get rpCustomRange;

  /// No description provided for @rpEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No sales in this period'**
  String get rpEmptyTitle;

  /// No description provided for @rpEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Pick another range to see your numbers.'**
  String get rpEmptyBody;

  /// No description provided for @rpErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load the report'**
  String get rpErrorTitle;

  /// No description provided for @rpUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String rpUpdated(String time);

  /// No description provided for @rpOwnersOnly.
  ///
  /// In en, this message translates to:
  /// **'Reports is for owners only.'**
  String get rpOwnersOnly;

  /// No description provided for @homeSalesHistory.
  ///
  /// In en, this message translates to:
  /// **'Sales history'**
  String get homeSalesHistory;

  /// No description provided for @homeSalesHint.
  ///
  /// In en, this message translates to:
  /// **'Receipts and returns'**
  String get homeSalesHint;

  /// No description provided for @homeReportsPerformance.
  ///
  /// In en, this message translates to:
  /// **'Sales and performance'**
  String get homeReportsPerformance;

  /// No description provided for @fmOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get fmOptional;

  /// No description provided for @cuTitle.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get cuTitle;

  /// No description provided for @cuCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 customer} other{{count} customers}}'**
  String cuCount(int count);

  /// No description provided for @cuCountInactive.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 customer · inactive} other{{count} customers · inactive}}'**
  String cuCountInactive(int count);

  /// No description provided for @cuSearch.
  ///
  /// In en, this message translates to:
  /// **'Search name or phone'**
  String get cuSearch;

  /// No description provided for @cuChipActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get cuChipActive;

  /// No description provided for @cuChipInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get cuChipInactive;

  /// No description provided for @cuEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No customers yet'**
  String get cuEmptyTitle;

  /// No description provided for @cuEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Save a customer once and attach them to a sale in a tap.'**
  String get cuEmptyBody;

  /// No description provided for @cuEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Add customer'**
  String get cuEmptyAction;

  /// No description provided for @cuSwipeEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get cuSwipeEdit;

  /// No description provided for @cuSwipeDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get cuSwipeDeactivate;

  /// No description provided for @cuSwipeReactivate.
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get cuSwipeReactivate;

  /// No description provided for @cuInactiveTag.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get cuInactiveTag;

  /// No description provided for @cuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get cuEdit;

  /// No description provided for @cuCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get cuCall;

  /// No description provided for @cuWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get cuWhatsApp;

  /// No description provided for @cuEmailAction.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get cuEmailAction;

  /// No description provided for @cuTotalPurchases.
  ///
  /// In en, this message translates to:
  /// **'Total purchases'**
  String get cuTotalPurchases;

  /// No description provided for @cuLoyalty.
  ///
  /// In en, this message translates to:
  /// **'Loyalty points'**
  String get cuLoyalty;

  /// No description provided for @cuSince.
  ///
  /// In en, this message translates to:
  /// **'Customer since'**
  String get cuSince;

  /// No description provided for @cuContact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get cuContact;

  /// No description provided for @cuPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get cuPhone;

  /// No description provided for @cuEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get cuEmail;

  /// No description provided for @cuAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get cuAddress;

  /// No description provided for @cuNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get cuNotes;

  /// No description provided for @cuDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate customer'**
  String get cuDeactivate;

  /// No description provided for @cuReactivate.
  ///
  /// In en, this message translates to:
  /// **'Reactivate customer'**
  String get cuReactivate;

  /// No description provided for @cuInactiveBanner.
  ///
  /// In en, this message translates to:
  /// **'Inactive. Hidden from search when selling.'**
  String get cuInactiveBanner;

  /// No description provided for @cuNew.
  ///
  /// In en, this message translates to:
  /// **'New customer'**
  String get cuNew;

  /// No description provided for @cuEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit customer'**
  String get cuEditTitle;

  /// No description provided for @cuName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get cuName;

  /// No description provided for @cuMore.
  ///
  /// In en, this message translates to:
  /// **'More details'**
  String get cuMore;

  /// No description provided for @cuLess.
  ///
  /// In en, this message translates to:
  /// **'Fewer details'**
  String get cuLess;

  /// No description provided for @cuPhoneFoot.
  ///
  /// In en, this message translates to:
  /// **'Used to find the customer and share receipts on WhatsApp.'**
  String get cuPhoneFoot;

  /// No description provided for @cuDeactivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Deactivate {name}?'**
  String cuDeactivateTitle(String name);

  /// No description provided for @cuDeactivateBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will stop showing in the customer list. Past sales stay in history. You can reactivate any time.'**
  String cuDeactivateBody(String name);

  /// No description provided for @cuDeactivateConfirm.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get cuDeactivateConfirm;

  /// No description provided for @cuErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load customers'**
  String get cuErrorTitle;

  /// No description provided for @cuErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get cuErrorBody;

  /// No description provided for @cuSaved.
  ///
  /// In en, this message translates to:
  /// **'Customer saved'**
  String get cuSaved;

  /// No description provided for @cuDeactivated.
  ///
  /// In en, this message translates to:
  /// **'Customer deactivated'**
  String get cuDeactivated;

  /// No description provided for @cuReactivated.
  ///
  /// In en, this message translates to:
  /// **'Customer reactivated'**
  String get cuReactivated;

  /// No description provided for @tmTitle.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get tmTitle;

  /// No description provided for @tmCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person} other{{count} people}}'**
  String tmCount(int count);

  /// No description provided for @tmManagers.
  ///
  /// In en, this message translates to:
  /// **'Managers'**
  String get tmManagers;

  /// No description provided for @tmCashiers.
  ///
  /// In en, this message translates to:
  /// **'Cashiers'**
  String get tmCashiers;

  /// No description provided for @tmInvited.
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get tmInvited;

  /// No description provided for @tmInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get tmInactive;

  /// No description provided for @tmNever.
  ///
  /// In en, this message translates to:
  /// **'Never signed in'**
  String get tmNever;

  /// No description provided for @tmEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No team yet'**
  String get tmEmptyTitle;

  /// No description provided for @tmEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add cashiers and managers. Each one signs in with their own phone.'**
  String get tmEmptyBody;

  /// No description provided for @tmEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Add team member'**
  String get tmEmptyAction;

  /// No description provided for @tmSwipeDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get tmSwipeDeactivate;

  /// No description provided for @tmRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get tmRole;

  /// No description provided for @tmBranch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get tmBranch;

  /// No description provided for @tmLastSignIn.
  ///
  /// In en, this message translates to:
  /// **'Last sign-in'**
  String get tmLastSignIn;

  /// No description provided for @tmJoined.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get tmJoined;

  /// No description provided for @tmCanSignIn.
  ///
  /// In en, this message translates to:
  /// **'Can sign in'**
  String get tmCanSignIn;

  /// No description provided for @tmCanSignInFoot.
  ///
  /// In en, this message translates to:
  /// **'Turn off to block sign-in right away. Their sales stay in history.'**
  String get tmCanSignInFoot;

  /// No description provided for @tmRoleManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get tmRoleManager;

  /// No description provided for @tmRoleCashier.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get tmRoleCashier;

  /// No description provided for @tmRoleManagerDesc.
  ///
  /// In en, this message translates to:
  /// **'Sells, manages products and stock, sees reports. Cannot manage the team or billing.'**
  String get tmRoleManagerDesc;

  /// No description provided for @tmRoleCashierDesc.
  ///
  /// In en, this message translates to:
  /// **'Sells and processes returns. Sees only their own shift.'**
  String get tmRoleCashierDesc;

  /// No description provided for @tmNew.
  ///
  /// In en, this message translates to:
  /// **'New team member'**
  String get tmNew;

  /// No description provided for @tmFullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get tmFullName;

  /// No description provided for @tmPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get tmPhone;

  /// No description provided for @tmSignFoot.
  ///
  /// In en, this message translates to:
  /// **'They sign in with a code sent to this phone. There is no password or PIN to set.'**
  String get tmSignFoot;

  /// No description provided for @tmDeactivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Deactivate {name}?'**
  String tmDeactivateTitle(String name);

  /// No description provided for @tmDeactivateBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will be signed out and can no longer sign in. Their sales stay in history.'**
  String tmDeactivateBody(String name);

  /// No description provided for @tmDeactivateConfirm.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get tmDeactivateConfirm;

  /// No description provided for @tmToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tmToday;

  /// No description provided for @tmYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get tmYesterday;

  /// No description provided for @tmDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String tmDaysAgo(int count);

  /// No description provided for @tmErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load the team'**
  String get tmErrorTitle;

  /// No description provided for @tmSaved.
  ///
  /// In en, this message translates to:
  /// **'Team member saved'**
  String get tmSaved;

  /// No description provided for @tmUpdated.
  ///
  /// In en, this message translates to:
  /// **'Team member updated'**
  String get tmUpdated;

  /// No description provided for @prnAutoPrint.
  ///
  /// In en, this message translates to:
  /// **'Print receipts automatically'**
  String get prnAutoPrint;

  /// No description provided for @prnPaperWidth.
  ///
  /// In en, this message translates to:
  /// **'Paper width'**
  String get prnPaperWidth;

  /// No description provided for @prnPaperAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto ({mm} mm)'**
  String prnPaperAuto(int mm);

  /// No description provided for @prnTestReceipt.
  ///
  /// In en, this message translates to:
  /// **'Print a test receipt'**
  String get prnTestReceipt;

  /// No description provided for @prnForget.
  ///
  /// In en, this message translates to:
  /// **'Forget this printer'**
  String get prnForget;

  /// No description provided for @prnOther.
  ///
  /// In en, this message translates to:
  /// **'Other printers'**
  String get prnOther;

  /// No description provided for @prnSearchNearby.
  ///
  /// In en, this message translates to:
  /// **'Search for printers'**
  String get prnSearchNearby;

  /// No description provided for @prnSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching nearby…'**
  String get prnSearching;

  /// No description provided for @prnAddByIp.
  ///
  /// In en, this message translates to:
  /// **'Cable or Wi-Fi printer'**
  String get prnAddByIp;

  /// No description provided for @prnIpFoot.
  ///
  /// In en, this message translates to:
  /// **'To find the address: hold the FEED button while turning the printer on. It prints a page that shows it (IP). Leave the port as it is.'**
  String get prnIpFoot;

  /// No description provided for @prnNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Cable or Wi-Fi'**
  String get prnNetworkTitle;

  /// No description provided for @prnName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get prnName;

  /// No description provided for @prnNoPrinterTitle.
  ///
  /// In en, this message translates to:
  /// **'No printer yet'**
  String get prnNoPrinterTitle;

  /// No description provided for @prnNoPrinterBody.
  ///
  /// In en, this message translates to:
  /// **'Turn the printer on and keep it near this phone.'**
  String get prnNoPrinterBody;

  /// No description provided for @prnBtOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Amana cannot use Bluetooth'**
  String get prnBtOffTitle;

  /// No description provided for @prnBtOffBody.
  ///
  /// In en, this message translates to:
  /// **'Turn Bluetooth on, and allow it for Amana.'**
  String get prnBtOffBody;

  /// No description provided for @prnOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open phone settings'**
  String get prnOpenSettings;

  /// No description provided for @mrTitle.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get mrTitle;

  /// No description provided for @mrManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get mrManage;

  /// No description provided for @mrCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get mrCustomers;

  /// No description provided for @mrCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get mrCategories;

  /// No description provided for @mrSalesHistory.
  ///
  /// In en, this message translates to:
  /// **'Sales history'**
  String get mrSalesHistory;

  /// No description provided for @mrReturns.
  ///
  /// In en, this message translates to:
  /// **'Returns'**
  String get mrReturns;

  /// No description provided for @mrReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get mrReports;

  /// No description provided for @mrTeam.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get mrTeam;

  /// No description provided for @mrBusinessGroup.
  ///
  /// In en, this message translates to:
  /// **'My shop'**
  String get mrBusinessGroup;

  /// No description provided for @mrBusinessRow.
  ///
  /// In en, this message translates to:
  /// **'Shop details'**
  String get mrBusinessRow;

  /// No description provided for @mrBankak.
  ///
  /// In en, this message translates to:
  /// **'Bankak payments'**
  String get mrBankak;

  /// No description provided for @mrBankakSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get mrBankakSetUp;

  /// No description provided for @mrThisDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get mrThisDevice;

  /// No description provided for @mrPrinter.
  ///
  /// In en, this message translates to:
  /// **'Receipt printer'**
  String get mrPrinter;

  /// No description provided for @mrPrinterConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get mrPrinterConnected;

  /// No description provided for @mrPrinterNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get mrPrinterNotConnected;

  /// No description provided for @mrPrinterNotSetUp.
  ///
  /// In en, this message translates to:
  /// **'Not set up'**
  String get mrPrinterNotSetUp;

  /// No description provided for @mrSync.
  ///
  /// In en, this message translates to:
  /// **'Sent and waiting'**
  String get mrSync;

  /// No description provided for @mrSyncUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get mrSyncUpToDate;

  /// No description provided for @mrSyncWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting'**
  String mrSyncWaiting(int count);

  /// No description provided for @mrPreferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get mrPreferences;

  /// No description provided for @mrLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language · اللغة'**
  String get mrLanguage;

  /// No description provided for @mrAppearance.
  ///
  /// In en, this message translates to:
  /// **'Screen colour'**
  String get mrAppearance;

  /// No description provided for @mrThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as my phone'**
  String get mrThemeSystem;

  /// No description provided for @mrThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get mrThemeLight;

  /// No description provided for @mrThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get mrThemeDark;

  /// No description provided for @mrSecurity.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get mrSecurity;

  /// No description provided for @mrFaceId.
  ///
  /// In en, this message translates to:
  /// **'Face ID'**
  String get mrFaceId;

  /// No description provided for @mrFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint'**
  String get mrFingerprint;

  /// No description provided for @mrChangePin.
  ///
  /// In en, this message translates to:
  /// **'Change PIN code'**
  String get mrChangePin;

  /// No description provided for @mrLockNow.
  ///
  /// In en, this message translates to:
  /// **'Lock now'**
  String get mrLockNow;

  /// No description provided for @mrSupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get mrSupport;

  /// No description provided for @mrContactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get mrContactSupport;

  /// No description provided for @mrWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get mrWhatsApp;

  /// No description provided for @mrSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get mrSignOut;

  /// No description provided for @mrVersion.
  ///
  /// In en, this message translates to:
  /// **'AmanaPOS {version}'**
  String mrVersion(String version);

  /// No description provided for @mrPinOff.
  ///
  /// In en, this message translates to:
  /// **'Stop using a PIN on this phone'**
  String get mrPinOff;

  /// No description provided for @mrPinOffBody.
  ///
  /// In en, this message translates to:
  /// **'You will sign in with a code sent to your phone next time. Face ID turns off too.'**
  String get mrPinOffBody;

  /// No description provided for @mrPinOffAction.
  ///
  /// In en, this message translates to:
  /// **'Turn off PIN'**
  String get mrPinOffAction;

  /// No description provided for @mrPinOffDone.
  ///
  /// In en, this message translates to:
  /// **'PIN turned off.'**
  String get mrPinOffDone;

  /// No description provided for @mrSignOutBody.
  ///
  /// In en, this message translates to:
  /// **'You will need your phone number to sign in again.'**
  String get mrSignOutBody;

  /// No description provided for @mrSigningOut.
  ///
  /// In en, this message translates to:
  /// **'Signing out…'**
  String get mrSigningOut;

  /// No description provided for @mrRoleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get mrRoleOwner;

  /// No description provided for @mrRoleManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get mrRoleManager;

  /// No description provided for @mrRoleCashier.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get mrRoleCashier;

  /// No description provided for @prfTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get prfTitle;

  /// No description provided for @prfFullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get prfFullName;

  /// No description provided for @prfEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get prfEmail;

  /// No description provided for @prfPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get prfPhone;

  /// No description provided for @prfRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get prfRole;

  /// No description provided for @prfPhoneFoot.
  ///
  /// In en, this message translates to:
  /// **'Your phone number is how you sign in, so it cannot be changed here.'**
  String get prfPhoneFoot;

  /// No description provided for @bkTitle.
  ///
  /// In en, this message translates to:
  /// **'Bankak account'**
  String get bkTitle;

  /// No description provided for @bkAccountNumber.
  ///
  /// In en, this message translates to:
  /// **'Account number'**
  String get bkAccountNumber;

  /// No description provided for @bkAccountName.
  ///
  /// In en, this message translates to:
  /// **'Account name'**
  String get bkAccountName;

  /// No description provided for @bkFoot.
  ///
  /// In en, this message translates to:
  /// **'Customers who pay with Bankak are asked to send money to this account. The name comes from Bankak after you save.'**
  String get bkFoot;

  /// No description provided for @bkRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove account'**
  String get bkRemove;

  /// No description provided for @bsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop details'**
  String get bsTitle;

  /// No description provided for @bsName.
  ///
  /// In en, this message translates to:
  /// **'Business name'**
  String get bsName;

  /// No description provided for @bsLogo.
  ///
  /// In en, this message translates to:
  /// **'Business logo'**
  String get bsLogo;

  /// No description provided for @bsLogoHint.
  ///
  /// In en, this message translates to:
  /// **'Printed at the top of every receipt.'**
  String get bsLogoHint;

  /// No description provided for @bsPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get bsPhone;

  /// No description provided for @bsEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get bsEmail;

  /// No description provided for @bsAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get bsAddress;

  /// No description provided for @bsShops.
  ///
  /// In en, this message translates to:
  /// **'Shops'**
  String get bsShops;

  /// No description provided for @bsShopsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 shop} other{{count} shops}}'**
  String bsShopsCount(int count);

  /// No description provided for @bsTax.
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get bsTax;

  /// No description provided for @bsChargeTax.
  ///
  /// In en, this message translates to:
  /// **'Charge tax on sales'**
  String get bsChargeTax;

  /// No description provided for @bsTaxName.
  ///
  /// In en, this message translates to:
  /// **'Tax name'**
  String get bsTaxName;

  /// No description provided for @bsTaxRate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get bsTaxRate;

  /// No description provided for @bsTaxInclusive.
  ///
  /// In en, this message translates to:
  /// **'Prices already include tax'**
  String get bsTaxInclusive;

  /// No description provided for @bsTaxFootOff.
  ///
  /// In en, this message translates to:
  /// **'Applied to every sale at all shops. Receipts show the tax line.'**
  String get bsTaxFootOff;

  /// No description provided for @bsTaxFootOffSingle.
  ///
  /// In en, this message translates to:
  /// **'Applied to every sale. Receipts show the tax line.'**
  String get bsTaxFootOffSingle;

  /// No description provided for @bsAddBranch.
  ///
  /// In en, this message translates to:
  /// **'Add another branch'**
  String get bsAddBranch;

  /// No description provided for @bsTaxFootOn.
  ///
  /// In en, this message translates to:
  /// **'Off: tax is added on top of the price at checkout. On: the tax is taken out of the price you set.'**
  String get bsTaxFootOn;

  /// No description provided for @bsSaved.
  ///
  /// In en, this message translates to:
  /// **'Business saved.'**
  String get bsSaved;

  /// No description provided for @bsTaxRateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a rate from 0 to 100.'**
  String get bsTaxRateInvalid;

  /// No description provided for @shInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get shInactive;

  /// No description provided for @shAdd.
  ///
  /// In en, this message translates to:
  /// **'Add shop'**
  String get shAdd;

  /// No description provided for @shNew.
  ///
  /// In en, this message translates to:
  /// **'New shop'**
  String get shNew;

  /// No description provided for @shEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit shop'**
  String get shEdit;

  /// No description provided for @shName.
  ///
  /// In en, this message translates to:
  /// **'Shop name'**
  String get shName;

  /// No description provided for @shAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get shAddress;

  /// No description provided for @shPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get shPhone;

  /// No description provided for @shOpenForSales.
  ///
  /// In en, this message translates to:
  /// **'Open for sales'**
  String get shOpenForSales;

  /// No description provided for @shOpenFoot.
  ///
  /// In en, this message translates to:
  /// **'Turn off to hide this shop from selling and from your cashiers. Its sales stay in history.'**
  String get shOpenFoot;

  /// No description provided for @shSwipeDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get shSwipeDeactivate;

  /// No description provided for @shSwipeReactivate.
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get shSwipeReactivate;

  /// No description provided for @shSwipeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe to deactivate or reactivate.'**
  String get shSwipeHint;

  /// No description provided for @shDeactivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Deactivate {name}?'**
  String shDeactivateTitle(String name);

  /// No description provided for @shDeactivateBody.
  ///
  /// In en, this message translates to:
  /// **'Cashiers there will not be able to sell until you turn it back on. Its sales stay in history.'**
  String get shDeactivateBody;

  /// No description provided for @shDeactivateAction.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get shDeactivateAction;

  /// No description provided for @shSaved.
  ///
  /// In en, this message translates to:
  /// **'Shop saved.'**
  String get shSaved;

  /// No description provided for @shAdded.
  ///
  /// In en, this message translates to:
  /// **'Shop added.'**
  String get shAdded;

  /// No description provided for @nfTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get nfTitle;

  /// No description provided for @nfMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get nfMarkAllRead;

  /// No description provided for @nfToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get nfToday;

  /// No description provided for @nfEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get nfEarlier;

  /// No description provided for @nfEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No notifications'**
  String get nfEmptyTitle;

  /// No description provided for @nfEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Stock, expiry and account news show up here.'**
  String get nfEmptyBody;

  /// No description provided for @nfErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load notifications'**
  String get nfErrorTitle;

  /// No description provided for @nfErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get nfErrorBody;

  /// No description provided for @nfDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get nfDetailTitle;

  /// No description provided for @syTitle.
  ///
  /// In en, this message translates to:
  /// **'Sent and waiting'**
  String get syTitle;

  /// No description provided for @syWaitingLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{sale waiting} other{sales waiting}}'**
  String syWaitingLabel(int count);

  /// No description provided for @syAllDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything is sent'**
  String get syAllDoneTitle;

  /// No description provided for @syAllDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Sales are sent by themselves when there is internet.'**
  String get syAllDoneBody;

  /// No description provided for @sySyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get sySyncNow;

  /// No description provided for @sySyncing.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get sySyncing;

  /// No description provided for @syLastSynced.
  ///
  /// In en, this message translates to:
  /// **'Last sent {time}'**
  String syLastSynced(String time);

  /// No description provided for @syHeroProgress.
  ///
  /// In en, this message translates to:
  /// **'Sent {done} of {total}'**
  String syHeroProgress(int done, int total);

  /// No description provided for @syOxStateQueued.
  ///
  /// In en, this message translates to:
  /// **'Waiting its turn'**
  String get syOxStateQueued;

  /// No description provided for @syNeverSynced.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get syNeverSynced;

  /// No description provided for @syOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Sales are saved on this phone and send when you are back online.'**
  String get syOffline;

  /// No description provided for @syWaitingHeader.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get syWaitingHeader;

  /// No description provided for @syPillFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get syPillFailed;

  /// No description provided for @syPillWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get syPillWaiting;

  /// No description provided for @syItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String syItemsCount(int count);

  /// No description provided for @sySwipeRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get sySwipeRetry;

  /// No description provided for @sySwipeDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get sySwipeDelete;

  /// No description provided for @syFoot.
  ///
  /// In en, this message translates to:
  /// **'Failed sales stay here until you retry or delete them.'**
  String get syFoot;

  /// No description provided for @syDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this sale?'**
  String get syDeleteTitle;

  /// No description provided for @syDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'It has not reached the server. Deleting removes it for good and the stock is not deducted.'**
  String get syDeleteBody;

  /// No description provided for @syDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete sale'**
  String get syDeleteAction;

  /// No description provided for @syFailedFallback.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this sale.'**
  String get syFailedFallback;

  /// No description provided for @syOxSyncing.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get syOxSyncing;

  /// No description provided for @syOxServerUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Server unreachable'**
  String get syOxServerUnreachable;

  /// No description provided for @syOxNeedsLogin.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to send'**
  String get syOxNeedsLogin;

  /// No description provided for @syOxAllSynced.
  ///
  /// In en, this message translates to:
  /// **'All sent'**
  String get syOxAllSynced;

  /// No description provided for @syOxStatePending.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get syOxStatePending;

  /// No description provided for @syOxStateRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get syOxStateRejected;

  /// No description provided for @syOxStateBlocked.
  ///
  /// In en, this message translates to:
  /// **'Waiting for another item'**
  String get syOxStateBlocked;

  /// No description provided for @syOxStateInflight.
  ///
  /// In en, this message translates to:
  /// **'Sending now'**
  String get syOxStateInflight;

  /// No description provided for @syOxEntitySale.
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get syOxEntitySale;

  /// No description provided for @syOxEntityStock.
  ///
  /// In en, this message translates to:
  /// **'Stock change'**
  String get syOxEntityStock;

  /// No description provided for @syOxEntityInbound.
  ///
  /// In en, this message translates to:
  /// **'Stock received'**
  String get syOxEntityInbound;

  /// No description provided for @syOxEntityOther.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get syOxEntityOther;

  /// No description provided for @syOxOtherAccount.
  ///
  /// In en, this message translates to:
  /// **'Sign in with that account to send it.'**
  String get syOxOtherAccount;

  /// No description provided for @syOxRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get syOxRetry;

  /// No description provided for @syOxDiscard.
  ///
  /// In en, this message translates to:
  /// **'Don\'t send'**
  String get syOxDiscard;

  /// No description provided for @syOxErrorFallback.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this change.'**
  String get syOxErrorFallback;

  /// No description provided for @syOxDiscardSaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Don\'t send this sale?'**
  String get syOxDiscardSaleTitle;

  /// No description provided for @syOxDiscardSaleBody.
  ///
  /// In en, this message translates to:
  /// **'The sale stays on this phone marked as not accepted, but it will never be sent.'**
  String get syOxDiscardSaleBody;

  /// No description provided for @syOxDiscardRowTitle.
  ///
  /// In en, this message translates to:
  /// **'Don\'t send this change?'**
  String get syOxDiscardRowTitle;

  /// No description provided for @syOxDiscardRowBody.
  ///
  /// In en, this message translates to:
  /// **'It will not be sent to the server.'**
  String get syOxDiscardRowBody;

  /// No description provided for @syOxDiscardOtherAction.
  ///
  /// In en, this message translates to:
  /// **'Delete the other account\'s unsent work'**
  String get syOxDiscardOtherAction;

  /// No description provided for @syOxDiscardOtherTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the other account\'s unsent work?'**
  String get syOxDiscardOtherTitle;

  /// No description provided for @syOxDiscardOtherBody.
  ///
  /// In en, this message translates to:
  /// **'Everything that account has not sent will be removed from this phone.'**
  String get syOxDiscardOtherBody;

  /// No description provided for @syOxLogoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Unsent changes'**
  String get syOxLogoutTitle;

  /// No description provided for @syOxLogoutReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get syOxLogoutReview;

  /// No description provided for @syOxWaitsBehind.
  ///
  /// In en, this message translates to:
  /// **'Waits for {label} to be sent first'**
  String syOxWaitsBehind(String label);

  /// No description provided for @syOxUnsynced.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 not sent} other{{count} not sent}}'**
  String syOxUnsynced(int count);

  /// No description provided for @syOxLogoutBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change has} other{{count} changes have}} not reached the server. Open them to send or remove them before signing out.'**
  String syOxLogoutBody(int count);

  /// No description provided for @obCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your business'**
  String get obCreateTitle;

  /// No description provided for @obCreateBody.
  ///
  /// In en, this message translates to:
  /// **'This is the name customers see on receipts. You can change it later.'**
  String get obCreateBody;

  /// No description provided for @obCreateAction.
  ///
  /// In en, this message translates to:
  /// **'Create business'**
  String get obCreateAction;

  /// No description provided for @obCreateFoot.
  ///
  /// In en, this message translates to:
  /// **'Next you will add your first shop. Tax and team can wait.'**
  String get obCreateFoot;

  /// No description provided for @obExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Your plan has ended'**
  String get obExpiredTitle;

  /// No description provided for @obExpiredBody.
  ///
  /// In en, this message translates to:
  /// **'Renew to keep selling. Your products, sales and customers are safe.'**
  String get obExpiredBody;

  /// No description provided for @obExpiredAction.
  ///
  /// In en, this message translates to:
  /// **'Contact us to renew'**
  String get obExpiredAction;

  /// No description provided for @obExpiredSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get obExpiredSignOut;

  /// No description provided for @shpTitle.
  ///
  /// In en, this message translates to:
  /// **'Shops'**
  String get shpTitle;

  /// No description provided for @shpEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No shops yet'**
  String get shpEmptyTitle;

  /// No description provided for @shpEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A shop is where you sell. Add your first one to start.'**
  String get shpEmptyBody;

  /// No description provided for @posBarcodeNotFound.
  ///
  /// In en, this message translates to:
  /// **'No product found for barcode: {barcode}'**
  String posBarcodeNotFound(String barcode);

  /// No description provided for @ibReceived.
  ///
  /// In en, this message translates to:
  /// **'Stock received successfully'**
  String get ibReceived;

  /// No description provided for @ibQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued — will sync when online'**
  String get ibQueued;

  /// No description provided for @ibAddProduct.
  ///
  /// In en, this message translates to:
  /// **'Add at least one product'**
  String get ibAddProduct;

  /// No description provided for @ibSelectVendor.
  ///
  /// In en, this message translates to:
  /// **'Please select a vendor'**
  String get ibSelectVendor;

  /// No description provided for @ibNoProducts.
  ///
  /// In en, this message translates to:
  /// **'No products loaded'**
  String get ibNoProducts;

  /// No description provided for @ibNoVendors.
  ///
  /// In en, this message translates to:
  /// **'No vendors available'**
  String get ibNoVendors;

  /// No description provided for @ibInvoiceHint.
  ///
  /// In en, this message translates to:
  /// **'Invoice or PO number'**
  String get ibInvoiceHint;

  /// No description provided for @ibSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name, SKU, or barcode'**
  String get ibSearchHint;

  /// No description provided for @lsSwitchLocation.
  ///
  /// In en, this message translates to:
  /// **'Switch location'**
  String get lsSwitchLocation;

  /// No description provided for @exTitle.
  ///
  /// In en, this message translates to:
  /// **'Expiry alerts'**
  String get exTitle;

  /// No description provided for @exLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load expiry alerts.'**
  String get exLoadFailed;

  /// No description provided for @exEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No expiry alerts'**
  String get exEmptyTitle;

  /// No description provided for @exEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'All products are within a safe expiry window.'**
  String get exEmptyBody;

  /// No description provided for @exToday.
  ///
  /// In en, this message translates to:
  /// **'Expires today'**
  String get exToday;

  /// No description provided for @exExpiredAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Expired 1 day ago} other{Expired {count} days ago}}'**
  String exExpiredAgo(int count);

  /// No description provided for @exInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{In 1 day} other{In {count} days}}'**
  String exInDays(int count);

  /// No description provided for @mrSalesReturns.
  ///
  /// In en, this message translates to:
  /// **'Sales & returns'**
  String get mrSalesReturns;

  /// No description provided for @mrSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get mrSettings;

  /// No description provided for @mrTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get mrTheme;

  /// No description provided for @usExpiryNeedsConnection.
  ///
  /// In en, this message translates to:
  /// **'Expiry tracking needs a connection'**
  String get usExpiryNeedsConnection;

  /// No description provided for @fsTitle.
  ///
  /// In en, this message translates to:
  /// **'Setting up your business'**
  String get fsTitle;

  /// No description provided for @fsSubRequired.
  ///
  /// In en, this message translates to:
  /// **'Getting ready to download your business data.'**
  String get fsSubRequired;

  /// No description provided for @fsSubRunning.
  ///
  /// In en, this message translates to:
  /// **'We are saving your shop data on this phone once, so the app keeps working without internet.'**
  String get fsSubRunning;

  /// No description provided for @fsOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get fsOfflineTitle;

  /// No description provided for @fsOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'Internet is required only for first setup. Connect once and setup continues where it stopped.'**
  String get fsOfflineBody;

  /// No description provided for @fsServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Server not ready'**
  String get fsServerTitle;

  /// No description provided for @fsServerBody.
  ///
  /// In en, this message translates to:
  /// **'The server can\'t run first setup yet. Try again later or contact support.'**
  String get fsServerBody;

  /// No description provided for @fsRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get fsRetry;

  /// No description provided for @fsStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {index} of {count}'**
  String fsStepOf(int index, int count);

  /// No description provided for @fsRowsSaved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 record saved} other{{count} records saved}}'**
  String fsRowsSaved(int count);

  /// No description provided for @fsStepBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business and shops'**
  String get fsStepBusiness;

  /// No description provided for @fsStepCatalog.
  ///
  /// In en, this message translates to:
  /// **'Products and categories'**
  String get fsStepCatalog;

  /// No description provided for @fsStepPeople.
  ///
  /// In en, this message translates to:
  /// **'Customers, suppliers and team'**
  String get fsStepPeople;

  /// No description provided for @fsStepStock.
  ///
  /// In en, this message translates to:
  /// **'Stock and expiry dates'**
  String get fsStepStock;

  /// No description provided for @fsStepHistory.
  ///
  /// In en, this message translates to:
  /// **'Recent sales and activity'**
  String get fsStepHistory;

  /// No description provided for @fsResumeNote.
  ///
  /// In en, this message translates to:
  /// **'You can close the app safely. Setup continues from where it stopped.'**
  String get fsResumeNote;

  /// No description provided for @fsDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'All set'**
  String get fsDoneTitle;

  /// No description provided for @fsImagesDownloading.
  ///
  /// In en, this message translates to:
  /// **'Images keep downloading in the background.'**
  String get fsImagesDownloading;

  /// No description provided for @fsSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out / use another account'**
  String get fsSignOut;

  /// No description provided for @fsSubBlockedAccount.
  ///
  /// In en, this message translates to:
  /// **'Setup can\'t continue with this sign-in.'**
  String get fsSubBlockedAccount;

  /// No description provided for @fsTokenExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Session expired'**
  String get fsTokenExpiredTitle;

  /// No description provided for @fsTokenExpiredBody.
  ///
  /// In en, this message translates to:
  /// **'Your sign-in has expired. Sign out and sign in again to continue setup.'**
  String get fsTokenExpiredBody;

  /// No description provided for @fsAccountDisabledTitle.
  ///
  /// In en, this message translates to:
  /// **'Account disabled'**
  String get fsAccountDisabledTitle;

  /// No description provided for @fsAccountDisabledBody.
  ///
  /// In en, this message translates to:
  /// **'This account has been disabled. Contact the business owner or support, or sign in with another account.'**
  String get fsAccountDisabledBody;

  /// No description provided for @fsDeviceRevokedTitle.
  ///
  /// In en, this message translates to:
  /// **'Device removed'**
  String get fsDeviceRevokedTitle;

  /// No description provided for @fsDeviceRevokedBody.
  ///
  /// In en, this message translates to:
  /// **'This device was removed from the business. Sign out and sign in again, or contact the business owner.'**
  String get fsDeviceRevokedBody;

  /// No description provided for @loginRevokedPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Unsynced data kept on this device'**
  String get loginRevokedPendingTitle;

  /// No description provided for @loginRevokedPendingBody.
  ///
  /// In en, this message translates to:
  /// **'This device was signed out by the business, but {count} unsynced items stay on it. Contact the business owner before clearing this device.'**
  String loginRevokedPendingBody(int count);

  /// No description provided for @fsNoSessionTitle.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get fsNoSessionTitle;

  /// No description provided for @fsNoSessionBody.
  ///
  /// In en, this message translates to:
  /// **'There is no active session. Sign out and sign in again to continue setup.'**
  String get fsNoSessionBody;

  /// No description provided for @syOxSyncAll.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get syOxSyncAll;

  /// No description provided for @syOxServerRefused.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this yet. It is saved on this phone and will be sent again. (Code {code})'**
  String syOxServerRefused(String code);

  /// No description provided for @syOxDiscardSending.
  ///
  /// In en, this message translates to:
  /// **'This change is being sent right now, so it was not removed. Check again in a moment.'**
  String get syOxDiscardSending;

  /// No description provided for @syOxDiscardAlreadySynced.
  ///
  /// In en, this message translates to:
  /// **'This change already reached the server, so it was not removed.'**
  String get syOxDiscardAlreadySynced;

  /// No description provided for @syOxActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update this change. Please try again.'**
  String get syOxActionFailed;

  /// No description provided for @authLogoutOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Connect to the internet and sync all unsynced changes before signing out.'**
  String get authLogoutOffline;

  /// No description provided for @authLogoutUnsynced.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You have 1 unsynced change} other{You have {count} unsynced changes}} that have not been sent yet. Please sync or go online before signing out.'**
  String authLogoutUnsynced(int count);

  /// No description provided for @authLogoutFailed.
  ///
  /// In en, this message translates to:
  /// **'Logout failed. Please try again while connected to the internet.'**
  String get authLogoutFailed;

  /// No description provided for @syOxDiscardMaybeOnServer.
  ///
  /// In en, this message translates to:
  /// **'This may already be on the server. Send it first, or you may end up with it twice if you ring it up again.'**
  String get syOxDiscardMaybeOnServer;

  /// No description provided for @syOxDiscardOtherMaybeOnServer.
  ///
  /// In en, this message translates to:
  /// **'Some of these changes may already be on the server. Sign in as that account and send them first, or deleting may lead to duplicates.'**
  String get syOxDiscardOtherMaybeOnServer;

  /// No description provided for @syOxSendNow.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get syOxSendNow;

  /// No description provided for @syOxDiscardOtherScope.
  ///
  /// In en, this message translates to:
  /// **'This change belongs to another account. Use “Delete the other account\'s unsent work” instead.'**
  String get syOxDiscardOtherScope;

  /// No description provided for @syOxEntityProduct.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get syOxEntityProduct;

  /// No description provided for @syOxEntityCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get syOxEntityCategory;

  /// No description provided for @syOxEntityVendor.
  ///
  /// In en, this message translates to:
  /// **'Vendor'**
  String get syOxEntityVendor;

  /// No description provided for @syOxEditRetry.
  ///
  /// In en, this message translates to:
  /// **'Fix and send'**
  String get syOxEditRetry;

  /// No description provided for @syOxMerge.
  ///
  /// In en, this message translates to:
  /// **'Use the one I have'**
  String get syOxMerge;

  /// No description provided for @syOxMergeTitle.
  ///
  /// In en, this message translates to:
  /// **'Use the one you already have?'**
  String get syOxMergeTitle;

  /// No description provided for @syOxMergeBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” already exists. This copy\'s details are dropped and everything recorded for it on this phone moves to the existing one.'**
  String syOxMergeBody(String name);

  /// No description provided for @syOxMergeCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing else changes.} =1{1 record will point to the existing item.} other{{count} records will point to the existing item.}}'**
  String syOxMergeCount(int count);

  /// No description provided for @syOxMergeExistingFallback.
  ///
  /// In en, this message translates to:
  /// **'The existing item'**
  String get syOxMergeExistingFallback;

  /// No description provided for @syOxMergeRefused.
  ///
  /// In en, this message translates to:
  /// **'This change can no longer use the existing item. Refresh and try again.'**
  String get syOxMergeRefused;

  /// No description provided for @syOxEditNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed, so it was not sent again.'**
  String get syOxEditNotSaved;

  /// No description provided for @syOxEditGone.
  ///
  /// In en, this message translates to:
  /// **'This item is no longer on this phone.'**
  String get syOxEditGone;

  /// No description provided for @syOxDiscardCatalogCreateBody.
  ///
  /// In en, this message translates to:
  /// **'This item and its opening stock will be removed from this phone. Nothing else waits on it.'**
  String get syOxDiscardCatalogCreateBody;

  /// No description provided for @syOxDiscardBlockedByDependents.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change waits on this item (a sale, stock or a product), so it cannot be removed. Use the one you have, or fix and send.} other{{count} changes wait on this item (sales, stock or products), so it cannot be removed. Use the one you have, or fix and send.}}'**
  String syOxDiscardBlockedByDependents(int count);

  /// No description provided for @syOxDiscardHasDependents.
  ///
  /// In en, this message translates to:
  /// **'This item was not removed: other changes (sales, stock or products) wait on it. Use the one you have, or fix and send.'**
  String get syOxDiscardHasDependents;

  /// No description provided for @syOxDiscardMayBeOnServerFailure.
  ///
  /// In en, this message translates to:
  /// **'This item was not removed: it may already be on the server. Tap Send now first; once it is sent, delete it from its own list.'**
  String get syOxDiscardMayBeOnServerFailure;

  /// No description provided for @syOxRetryMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'Send without its item?'**
  String get syOxRetryMissingTitle;

  /// No description provided for @syOxRetryMissingBody.
  ///
  /// In en, this message translates to:
  /// **'A product, category or vendor this change refers to is no longer on this phone. If you send it, the server records it without that link: a sale keeps its money, but its product and stock are not updated.'**
  String get syOxRetryMissingBody;

  /// No description provided for @syOxRetryMissingConfirm.
  ///
  /// In en, this message translates to:
  /// **'Send anyway'**
  String get syOxRetryMissingConfirm;

  /// No description provided for @syOxRetryMissingHint.
  ///
  /// In en, this message translates to:
  /// **'Refers to an item that is no longer on this phone.'**
  String get syOxRetryMissingHint;

  /// No description provided for @syOxStaleHint.
  ///
  /// In en, this message translates to:
  /// **'Could not restore the saved copy. It is replaced the next time this phone updates.'**
  String get syOxStaleHint;

  /// No description provided for @syOxMergeStockAdded.
  ///
  /// In en, this message translates to:
  /// **'Its opening stock and other stock changes on this phone are added to the existing item\'s stock.'**
  String get syOxMergeStockAdded;

  /// No description provided for @syOxMergeEditsDropped.
  ///
  /// In en, this message translates to:
  /// **'Its queued edits and its photo are dropped. The existing item keeps its own details and photo.'**
  String get syOxMergeEditsDropped;

  /// No description provided for @syOxMergeTargetInactive.
  ///
  /// In en, this message translates to:
  /// **'The existing item is deleted. Sales and stock moved to it will belong to an item that the till does not show.'**
  String get syOxMergeTargetInactive;

  /// No description provided for @syOxDiscardCatalogEditBody.
  ///
  /// In en, this message translates to:
  /// **'The item goes back to how it is on the server.'**
  String get syOxDiscardCatalogEditBody;

  /// No description provided for @syOxUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Photo not sent'**
  String get syOxUploadFailed;

  /// No description provided for @invNoVendorsYet.
  ///
  /// In en, this message translates to:
  /// **'No vendors yet'**
  String get invNoVendorsYet;

  /// No description provided for @invAddVendor.
  ///
  /// In en, this message translates to:
  /// **'Add Vendor'**
  String get invAddVendor;

  /// No description provided for @invEditVendor.
  ///
  /// In en, this message translates to:
  /// **'Edit Vendor'**
  String get invEditVendor;

  /// No description provided for @invVendorNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name *'**
  String get invVendorNameLabel;

  /// No description provided for @userInvitePending.
  ///
  /// In en, this message translates to:
  /// **'Invite pending'**
  String get userInvitePending;

  /// No description provided for @userSyncPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting to sync'**
  String get userSyncPending;

  /// No description provided for @userSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Not applied'**
  String get userSyncFailed;

  /// No description provided for @userConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Change not applied'**
  String get userConflictTitle;

  /// No description provided for @userConflictBody.
  ///
  /// In en, this message translates to:
  /// **'{name} was changed on another device. Now: {current}. Your change: {yours}.'**
  String userConflictBody(String name, String current, String yours);

  /// No description provided for @userConflictApplyMine.
  ///
  /// In en, this message translates to:
  /// **'Apply mine again'**
  String get userConflictApplyMine;

  /// No description provided for @userConflictDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get userConflictDismiss;

  /// No description provided for @userPhoneExists.
  ///
  /// In en, this message translates to:
  /// **'A team member with this phone number already exists.'**
  String get userPhoneExists;

  /// No description provided for @userChangeRefused.
  ///
  /// In en, this message translates to:
  /// **'The server refused this change: {reason}'**
  String userChangeRefused(String reason);

  /// No description provided for @userChangeReactivate.
  ///
  /// In en, this message translates to:
  /// **'Reactivate member'**
  String get userChangeReactivate;

  /// No description provided for @rcNumber.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get rcNumber;

  /// No description provided for @rcDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get rcDate;

  /// No description provided for @rcCashier.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get rcCashier;

  /// No description provided for @rcCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get rcCustomer;

  /// No description provided for @rcSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get rcSubtotal;

  /// No description provided for @rcDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get rcDiscount;

  /// No description provided for @rcTax.
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get rcTax;

  /// No description provided for @rcTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get rcTotal;

  /// No description provided for @rcPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get rcPaid;

  /// No description provided for @rcRefund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get rcRefund;

  /// No description provided for @rcOwesNow.
  ///
  /// In en, this message translates to:
  /// **'Customer owes'**
  String get rcOwesNow;

  /// No description provided for @rcNotSynced.
  ///
  /// In en, this message translates to:
  /// **'Saved on this terminal, not yet synced'**
  String get rcNotSynced;

  /// No description provided for @rcThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you for shopping with us'**
  String get rcThanks;

  /// No description provided for @rcStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'PAID'**
  String get rcStatusCompleted;

  /// No description provided for @rcStatusPartialRefund.
  ///
  /// In en, this message translates to:
  /// **'PARTIAL REFUND'**
  String get rcStatusPartialRefund;

  /// No description provided for @rcStatusRefunded.
  ///
  /// In en, this message translates to:
  /// **'REFUNDED'**
  String get rcStatusRefunded;

  /// No description provided for @rcStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'CANCELLED'**
  String get rcStatusCancelled;

  /// No description provided for @rcStatusPending.
  ///
  /// In en, this message translates to:
  /// **'PENDING'**
  String get rcStatusPending;

  /// No description provided for @rcStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'FAILED'**
  String get rcStatusFailed;

  /// No description provided for @rcPayCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get rcPayCash;

  /// No description provided for @rcPayBankak.
  ///
  /// In en, this message translates to:
  /// **'Bankak'**
  String get rcPayBankak;

  /// No description provided for @rcPayCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get rcPayCard;

  /// No description provided for @rcPaySplit.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get rcPaySplit;

  /// No description provided for @rcPayCredit.
  ///
  /// In en, this message translates to:
  /// **'On account'**
  String get rcPayCredit;

  /// No description provided for @rcShareImage.
  ///
  /// In en, this message translates to:
  /// **'Share as image'**
  String get rcShareImage;

  /// No description provided for @rcSharePdf.
  ///
  /// In en, this message translates to:
  /// **'Share as PDF'**
  String get rcSharePdf;

  /// No description provided for @rcPrint.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get rcPrint;

  /// No description provided for @rcLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the receipt'**
  String get rcLoadFailed;

  /// No description provided for @rcTaxNamed.
  ///
  /// In en, this message translates to:
  /// **'Tax ({name} {rate}%)'**
  String rcTaxNamed(String name, String rate);

  /// No description provided for @rcTaxRated.
  ///
  /// In en, this message translates to:
  /// **'Tax ({rate}%)'**
  String rcTaxRated(String rate);

  /// No description provided for @rcTaxInclNamed.
  ///
  /// In en, this message translates to:
  /// **'Incl. {name} {rate}%'**
  String rcTaxInclNamed(String name, String rate);

  /// No description provided for @rcTaxInclRated.
  ///
  /// In en, this message translates to:
  /// **'Tax incl. {rate}%'**
  String rcTaxInclRated(String rate);

  /// No description provided for @rcLineDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount −{amount}'**
  String rcLineDiscount(String amount);

  /// No description provided for @rcReturnedQty.
  ///
  /// In en, this message translates to:
  /// **'Returned {qty}'**
  String rcReturnedQty(String qty);

  /// No description provided for @sfTitle.
  ///
  /// In en, this message translates to:
  /// **'Shifts'**
  String get sfTitle;

  /// No description provided for @sfChipOpen.
  ///
  /// In en, this message translates to:
  /// **'Shift {time}'**
  String sfChipOpen(String time);

  /// No description provided for @sfChipNone.
  ///
  /// In en, this message translates to:
  /// **'No shift'**
  String get sfChipNone;

  /// No description provided for @sfChipNeedsCount.
  ///
  /// In en, this message translates to:
  /// **'Needs count'**
  String get sfChipNeedsCount;

  /// No description provided for @sfCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current shift'**
  String get sfCurrent;

  /// No description provided for @sfExpected.
  ///
  /// In en, this message translates to:
  /// **'Cash that should be in the drawer'**
  String get sfExpected;

  /// No description provided for @sfOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening cash'**
  String get sfOpening;

  /// No description provided for @sfCashSales.
  ///
  /// In en, this message translates to:
  /// **'Cash sales'**
  String get sfCashSales;

  /// No description provided for @sfDebtPayments.
  ///
  /// In en, this message translates to:
  /// **'Debt payments (cash)'**
  String get sfDebtPayments;

  /// No description provided for @sfPayIns.
  ///
  /// In en, this message translates to:
  /// **'Pay in'**
  String get sfPayIns;

  /// No description provided for @sfRefunds.
  ///
  /// In en, this message translates to:
  /// **'Refunds and cancels (cash)'**
  String get sfRefunds;

  /// No description provided for @sfPayOuts.
  ///
  /// In en, this message translates to:
  /// **'Pay out'**
  String get sfPayOuts;

  /// No description provided for @sfOther.
  ///
  /// In en, this message translates to:
  /// **'Also taken, not in the drawer: {list}'**
  String sfOther(String list);

  /// No description provided for @sfOpenedBy.
  ///
  /// In en, this message translates to:
  /// **'Open since {time} · opened by {name}'**
  String sfOpenedBy(String time, String name);

  /// No description provided for @sfOpenedAuto.
  ///
  /// In en, this message translates to:
  /// **'Open since {time} · started automatically'**
  String sfOpenedAuto(String time);

  /// No description provided for @sfSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get sfSales;

  /// No description provided for @sfTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get sfTotal;

  /// No description provided for @sfDrawerOff.
  ///
  /// In en, this message translates to:
  /// **'Cash drawer tracking is off. Counting and pay in/out are not used.'**
  String get sfDrawerOff;

  /// No description provided for @sfActOpen.
  ///
  /// In en, this message translates to:
  /// **'Open shift'**
  String get sfActOpen;

  /// No description provided for @sfActClose.
  ///
  /// In en, this message translates to:
  /// **'Close shift'**
  String get sfActClose;

  /// No description provided for @sfActCount.
  ///
  /// In en, this message translates to:
  /// **'Enter count'**
  String get sfActCount;

  /// No description provided for @sfActPayIn.
  ///
  /// In en, this message translates to:
  /// **'Pay in'**
  String get sfActPayIn;

  /// No description provided for @sfActPayOut.
  ///
  /// In en, this message translates to:
  /// **'Pay out'**
  String get sfActPayOut;

  /// No description provided for @sfHistory.
  ///
  /// In en, this message translates to:
  /// **'Earlier shifts'**
  String get sfHistory;

  /// No description provided for @sfHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No earlier shifts yet.'**
  String get sfHistoryEmpty;

  /// No description provided for @sfShowMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get sfShowMore;

  /// No description provided for @sfNeedsCountBanner.
  ///
  /// In en, this message translates to:
  /// **'Shifts waiting for a cash count: {count}'**
  String sfNeedsCountBanner(int count);

  /// No description provided for @sfOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Shifts are off'**
  String get sfOffTitle;

  /// No description provided for @sfOffHelp.
  ///
  /// In en, this message translates to:
  /// **'The owner can turn shifts on in the dashboard. Sales work the same either way.'**
  String get sfOffHelp;

  /// No description provided for @sfNoShiftTitle.
  ///
  /// In en, this message translates to:
  /// **'No shift is open'**
  String get sfNoShiftTitle;

  /// No description provided for @sfNoShiftHelp.
  ///
  /// In en, this message translates to:
  /// **'You can keep selling. Sales made now are not part of a shift.'**
  String get sfNoShiftHelp;

  /// No description provided for @sfWOpen.
  ///
  /// In en, this message translates to:
  /// **'Open shift'**
  String get sfWOpen;

  /// No description provided for @sfWClose.
  ///
  /// In en, this message translates to:
  /// **'Close shift'**
  String get sfWClose;

  /// No description provided for @sfWCount.
  ///
  /// In en, this message translates to:
  /// **'Enter the cash count'**
  String get sfWCount;

  /// No description provided for @sfWPayIn.
  ///
  /// In en, this message translates to:
  /// **'Pay in'**
  String get sfWPayIn;

  /// No description provided for @sfWPayOut.
  ///
  /// In en, this message translates to:
  /// **'Pay out'**
  String get sfWPayOut;

  /// No description provided for @sfLOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening cash'**
  String get sfLOpening;

  /// No description provided for @sfLCounted.
  ///
  /// In en, this message translates to:
  /// **'Counted cash'**
  String get sfLCounted;

  /// No description provided for @sfLExpected.
  ///
  /// In en, this message translates to:
  /// **'Should be'**
  String get sfLExpected;

  /// No description provided for @sfLAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get sfLAmount;

  /// No description provided for @sfLReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get sfLReason;

  /// No description provided for @sfLNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get sfLNote;

  /// No description provided for @sfCarryHint.
  ///
  /// In en, this message translates to:
  /// **'Carried over from the last count. Change it if the drawer is different.'**
  String get sfCarryHint;

  /// No description provided for @sfOverNote.
  ///
  /// In en, this message translates to:
  /// **'This is more than the drawer should hold. You can continue.'**
  String get sfOverNote;

  /// No description provided for @sfDiffEven.
  ///
  /// In en, this message translates to:
  /// **'Exact'**
  String get sfDiffEven;

  /// No description provided for @sfDiffShort.
  ///
  /// In en, this message translates to:
  /// **'Short {amount}'**
  String sfDiffShort(String amount);

  /// No description provided for @sfDiffOver.
  ///
  /// In en, this message translates to:
  /// **'Over {amount}'**
  String sfDiffOver(String amount);

  /// No description provided for @sfOriginAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get sfOriginAuto;

  /// No description provided for @sfOriginManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get sfOriginManual;

  /// No description provided for @sfBtnSaveCount.
  ///
  /// In en, this message translates to:
  /// **'Save count'**
  String get sfBtnSaveCount;

  /// No description provided for @sfDoneOpen.
  ///
  /// In en, this message translates to:
  /// **'Shift opened'**
  String get sfDoneOpen;

  /// No description provided for @sfDoneClose.
  ///
  /// In en, this message translates to:
  /// **'Shift closed'**
  String get sfDoneClose;

  /// No description provided for @sfDoneCount.
  ///
  /// In en, this message translates to:
  /// **'Count saved'**
  String get sfDoneCount;

  /// No description provided for @sfDonePayIn.
  ///
  /// In en, this message translates to:
  /// **'Pay in saved'**
  String get sfDonePayIn;

  /// No description provided for @sfDonePayOut.
  ///
  /// In en, this message translates to:
  /// **'Pay out saved'**
  String get sfDonePayOut;

  /// No description provided for @sfErrNoSession.
  ///
  /// In en, this message translates to:
  /// **'Sign in first.'**
  String get sfErrNoSession;

  /// No description provided for @sfErrNoShop.
  ///
  /// In en, this message translates to:
  /// **'Pick a shop first.'**
  String get sfErrNoShop;

  /// No description provided for @sfErrNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to do this. Ask the owner.'**
  String get sfErrNotAllowed;

  /// No description provided for @sfErrDisabled.
  ///
  /// In en, this message translates to:
  /// **'Shifts are turned off.'**
  String get sfErrDisabled;

  /// No description provided for @sfErrDrawerOff.
  ///
  /// In en, this message translates to:
  /// **'The cash drawer is turned off.'**
  String get sfErrDrawerOff;

  /// No description provided for @sfErrAlreadyOpen.
  ///
  /// In en, this message translates to:
  /// **'A shift is already open.'**
  String get sfErrAlreadyOpen;

  /// No description provided for @sfErrNotOpen.
  ///
  /// In en, this message translates to:
  /// **'No shift is open.'**
  String get sfErrNotOpen;

  /// No description provided for @sfErrNotFound.
  ///
  /// In en, this message translates to:
  /// **'That shift no longer exists.'**
  String get sfErrNotFound;

  /// No description provided for @sfErrNotCountable.
  ///
  /// In en, this message translates to:
  /// **'This shift already has a count.'**
  String get sfErrNotCountable;

  /// No description provided for @sfErrAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount, like 250.00.'**
  String get sfErrAmount;

  /// No description provided for @sfErrReason.
  ///
  /// In en, this message translates to:
  /// **'Write a short reason.'**
  String get sfErrReason;

  /// No description provided for @sfErrSave.
  ///
  /// In en, this message translates to:
  /// **'It could not be saved. Try again.'**
  String get sfErrSave;

  /// No description provided for @sfLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the shifts.'**
  String get sfLoadFailed;

  /// No description provided for @sfTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get sfTryAgain;

  /// No description provided for @spOption.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get spOption;

  /// No description provided for @spTitle.
  ///
  /// In en, this message translates to:
  /// **'Split payment'**
  String get spTitle;

  /// No description provided for @spTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get spTotal;

  /// No description provided for @spLeft.
  ///
  /// In en, this message translates to:
  /// **'Remaining to allocate'**
  String get spLeft;

  /// No description provided for @spPaid.
  ///
  /// In en, this message translates to:
  /// **'Full amount allocated'**
  String get spPaid;

  /// No description provided for @spOver.
  ///
  /// In en, this message translates to:
  /// **'Over by'**
  String get spOver;

  /// No description provided for @spInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the amounts'**
  String get spInvalid;

  /// No description provided for @spFillRest.
  ///
  /// In en, this message translates to:
  /// **'Fill rest'**
  String get spFillRest;

  /// No description provided for @spConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm split'**
  String get spConfirm;

  /// No description provided for @spEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get spEdit;

  /// No description provided for @spBankakSetup.
  ///
  /// In en, this message translates to:
  /// **'Set up your Bankak account first'**
  String get spBankakSetup;

  /// No description provided for @spMismatch.
  ///
  /// In en, this message translates to:
  /// **'The cart changed. Edit the split.'**
  String get spMismatch;

  /// No description provided for @dtAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get dtAccount;

  /// No description provided for @dtOnAccount.
  ///
  /// In en, this message translates to:
  /// **'On account'**
  String get dtOnAccount;

  /// No description provided for @dtCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get dtCustomer;

  /// No description provided for @dtAddOptional.
  ///
  /// In en, this message translates to:
  /// **'Add (optional)'**
  String get dtAddOptional;

  /// No description provided for @dtChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get dtChange;

  /// No description provided for @dtClear.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get dtClear;

  /// No description provided for @dtSearch.
  ///
  /// In en, this message translates to:
  /// **'Search name or phone'**
  String get dtSearch;

  /// No description provided for @dtNewCustomer.
  ///
  /// In en, this message translates to:
  /// **'New customer'**
  String get dtNewCustomer;

  /// No description provided for @dtNoCustomers.
  ///
  /// In en, this message translates to:
  /// **'No customers found.'**
  String get dtNoCustomers;

  /// No description provided for @dtOwesNowAfter.
  ///
  /// In en, this message translates to:
  /// **'Owes {now} now. After this sale: {after}.'**
  String dtOwesNowAfter(String now, String after);

  /// No description provided for @dtChargeAccount.
  ///
  /// In en, this message translates to:
  /// **'Put {amount} on account'**
  String dtChargeAccount(String amount);

  /// No description provided for @dtNeedCustomer.
  ///
  /// In en, this message translates to:
  /// **'Add a customer first'**
  String get dtNeedCustomer;

  /// No description provided for @dtOwesNow.
  ///
  /// In en, this message translates to:
  /// **'Owes now'**
  String get dtOwesNow;

  /// No description provided for @dtFromPhone.
  ///
  /// In en, this message translates to:
  /// **'Based on the records on this phone. Sales and payments from other devices count after they sync.'**
  String get dtFromPhone;

  /// No description provided for @dtReceive.
  ///
  /// In en, this message translates to:
  /// **'Receive payment'**
  String get dtReceive;

  /// No description provided for @dtWriteOff.
  ///
  /// In en, this message translates to:
  /// **'Write off'**
  String get dtWriteOff;

  /// No description provided for @dtAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get dtAmount;

  /// No description provided for @dtFull.
  ///
  /// In en, this message translates to:
  /// **'Full {amount}'**
  String dtFull(String amount);

  /// No description provided for @dtHalf.
  ///
  /// In en, this message translates to:
  /// **'Half {amount}'**
  String dtHalf(String amount);

  /// No description provided for @dtNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get dtNote;

  /// No description provided for @dtNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Why (optional)'**
  String get dtNoteHint;

  /// No description provided for @dtPaidWith.
  ///
  /// In en, this message translates to:
  /// **'Paid with'**
  String get dtPaidWith;

  /// No description provided for @dtAfterZero.
  ///
  /// In en, this message translates to:
  /// **'Nothing will be left to pay.'**
  String get dtAfterZero;

  /// No description provided for @dtAfterLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} will still be owed.'**
  String dtAfterLeft(String amount);

  /// No description provided for @dtOverBalance.
  ///
  /// In en, this message translates to:
  /// **'More than the customer owes ({amount}).'**
  String dtOverBalance(String amount);

  /// No description provided for @dtBtnReceive.
  ///
  /// In en, this message translates to:
  /// **'Receive {amount}'**
  String dtBtnReceive(String amount);

  /// No description provided for @dtBtnWriteOff.
  ///
  /// In en, this message translates to:
  /// **'Write off {amount}'**
  String dtBtnWriteOff(String amount);

  /// No description provided for @dtDoneReceived.
  ///
  /// In en, this message translates to:
  /// **'Received {amount}'**
  String dtDoneReceived(String amount);

  /// No description provided for @dtDoneWrittenOff.
  ///
  /// In en, this message translates to:
  /// **'Written off {amount}'**
  String dtDoneWrittenOff(String amount);

  /// No description provided for @dtLedgerSale.
  ///
  /// In en, this message translates to:
  /// **'Sale on account'**
  String get dtLedgerSale;

  /// No description provided for @dtLedgerPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment · {method}'**
  String dtLedgerPayment(String method);

  /// No description provided for @dtLedgerWriteOff.
  ///
  /// In en, this message translates to:
  /// **'Write-off'**
  String get dtLedgerWriteOff;

  /// No description provided for @dtRejected.
  ///
  /// In en, this message translates to:
  /// **'Not accepted by the server'**
  String get dtRejected;

  /// No description provided for @dtHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get dtHistory;

  /// No description provided for @dtLedgerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No debt records yet.'**
  String get dtLedgerEmpty;

  /// No description provided for @dtDebtsTitle.
  ///
  /// In en, this message translates to:
  /// **'Debts'**
  String get dtDebtsTitle;

  /// No description provided for @dtTotalOwed.
  ///
  /// In en, this message translates to:
  /// **'Total owed'**
  String get dtTotalOwed;

  /// No description provided for @dtCustomersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} customers'**
  String dtCustomersCount(String count);

  /// No description provided for @dtNoDebts.
  ///
  /// In en, this message translates to:
  /// **'Nobody owes anything.'**
  String get dtNoDebts;

  /// No description provided for @dtErrNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Only an owner or manager can write off a debt.'**
  String get dtErrNotAllowed;

  /// No description provided for @dtErrExceeds.
  ///
  /// In en, this message translates to:
  /// **'More than the customer owes.'**
  String get dtErrExceeds;

  /// No description provided for @dtErrNothing.
  ///
  /// In en, this message translates to:
  /// **'This customer owes nothing.'**
  String get dtErrNothing;

  /// No description provided for @dtErrAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero.'**
  String get dtErrAmount;

  /// No description provided for @dtErrSave.
  ///
  /// In en, this message translates to:
  /// **'It could not be saved. Try again.'**
  String get dtErrSave;

  /// No description provided for @dtStillOwes.
  ///
  /// In en, this message translates to:
  /// **'{name} still owes {amount}.'**
  String dtStillOwes(String name, String amount);

  /// No description provided for @dcDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get dcDiscount;

  /// No description provided for @dcAddDiscount.
  ///
  /// In en, this message translates to:
  /// **'Add discount'**
  String get dcAddDiscount;

  /// No description provided for @dcLineTitle.
  ///
  /// In en, this message translates to:
  /// **'Discount for this line'**
  String get dcLineTitle;

  /// No description provided for @dcSaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Discount for the whole sale'**
  String get dcSaleTitle;

  /// No description provided for @dcPercent.
  ///
  /// In en, this message translates to:
  /// **'Percent'**
  String get dcPercent;

  /// No description provided for @dcAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get dcAmount;

  /// No description provided for @dcPercentOff.
  ///
  /// In en, this message translates to:
  /// **'Percent off'**
  String get dcPercentOff;

  /// No description provided for @dcAmountOff.
  ///
  /// In en, this message translates to:
  /// **'Amount off'**
  String get dcAmountOff;

  /// No description provided for @dcNewTotal.
  ///
  /// In en, this message translates to:
  /// **'New total {amount}'**
  String dcNewTotal(String amount);

  /// No description provided for @dcApplyPercent.
  ///
  /// In en, this message translates to:
  /// **'Apply {value}% off'**
  String dcApplyPercent(String value);

  /// No description provided for @dcApplyAmount.
  ///
  /// In en, this message translates to:
  /// **'Apply {amount} off'**
  String dcApplyAmount(String amount);

  /// No description provided for @dcRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove discount'**
  String get dcRemove;

  /// No description provided for @dcChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get dcChange;

  /// No description provided for @dcLineDiscounts.
  ///
  /// In en, this message translates to:
  /// **'Line discounts'**
  String get dcLineDiscounts;

  /// No description provided for @dcSaleDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get dcSaleDiscount;

  /// No description provided for @dcErrNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a number above zero.'**
  String get dcErrNumber;

  /// No description provided for @dcErrPercent.
  ///
  /// In en, this message translates to:
  /// **'A percent cannot be more than 100.'**
  String get dcErrPercent;

  /// No description provided for @dcErrAmount.
  ///
  /// In en, this message translates to:
  /// **'The discount cannot be more than {amount}.'**
  String dcErrAmount(String amount);

  /// No description provided for @dcLineSub.
  ///
  /// In en, this message translates to:
  /// **'{name} · {qty} × {price}'**
  String dcLineSub(String name, String qty, String price);

  /// No description provided for @scTitle.
  ///
  /// In en, this message translates to:
  /// **'Stock count'**
  String get scTitle;

  /// No description provided for @scEntry.
  ///
  /// In en, this message translates to:
  /// **'Stock count'**
  String get scEntry;

  /// No description provided for @scEntrySub.
  ///
  /// In en, this message translates to:
  /// **'Count the shelf and fix the differences'**
  String get scEntrySub;

  /// No description provided for @scSearch.
  ///
  /// In en, this message translates to:
  /// **'Scan a barcode or type a name'**
  String get scSearch;

  /// No description provided for @scAddAll.
  ///
  /// In en, this message translates to:
  /// **'Add all products'**
  String get scAddAll;

  /// No description provided for @scCounted.
  ///
  /// In en, this message translates to:
  /// **'{n} counted'**
  String scCounted(String n);

  /// No description provided for @scDiffs.
  ///
  /// In en, this message translates to:
  /// **'{n} with a difference'**
  String scDiffs(String n);

  /// No description provided for @scSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get scSystem;

  /// No description provided for @scQtyHint.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get scQtyHint;

  /// No description provided for @scCountedCol.
  ///
  /// In en, this message translates to:
  /// **'Counted'**
  String get scCountedCol;

  /// No description provided for @scMatches.
  ///
  /// In en, this message translates to:
  /// **'Matches'**
  String get scMatches;

  /// No description provided for @scNotCounted.
  ///
  /// In en, this message translates to:
  /// **'Not counted yet'**
  String get scNotCounted;

  /// No description provided for @scNotTracked.
  ///
  /// In en, this message translates to:
  /// **'This product does not track stock.'**
  String get scNotTracked;

  /// No description provided for @scEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Start counting'**
  String get scEmptyTitle;

  /// No description provided for @scEmptySub.
  ///
  /// In en, this message translates to:
  /// **'Scan a product, or press “Add all products” to go through the whole shelf.'**
  String get scEmptySub;

  /// No description provided for @scApply.
  ///
  /// In en, this message translates to:
  /// **'Apply {n} differences'**
  String scApply(String n);

  /// No description provided for @scApplyOne.
  ///
  /// In en, this message translates to:
  /// **'Apply 1 difference'**
  String get scApplyOne;

  /// No description provided for @scApplyNone.
  ///
  /// In en, this message translates to:
  /// **'Apply differences'**
  String get scApplyNone;

  /// No description provided for @scConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Apply the count?'**
  String get scConfirmTitle;

  /// No description provided for @scConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'These stock changes will be recorded. You can correct any of them later with Change stock.'**
  String get scConfirmBody;

  /// No description provided for @scProducts.
  ///
  /// In en, this message translates to:
  /// **'Products that change'**
  String get scProducts;

  /// No description provided for @scAdded.
  ///
  /// In en, this message translates to:
  /// **'Items added'**
  String get scAdded;

  /// No description provided for @scTakenOff.
  ///
  /// In en, this message translates to:
  /// **'Items taken off'**
  String get scTakenOff;

  /// No description provided for @scBack.
  ///
  /// In en, this message translates to:
  /// **'Back to counting'**
  String get scBack;

  /// No description provided for @scDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Count applied'**
  String get scDoneTitle;

  /// No description provided for @scDoneBody.
  ///
  /// In en, this message translates to:
  /// **'{changed} updated. {matched} matched the system.'**
  String scDoneBody(String changed, String matched);

  /// No description provided for @scDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Throw away the count?'**
  String get scDiscardTitle;

  /// No description provided for @scDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'What you counted so far will be lost.'**
  String get scDiscardBody;

  /// No description provided for @scDiscard.
  ///
  /// In en, this message translates to:
  /// **'Throw away'**
  String get scDiscard;

  /// No description provided for @scKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep counting'**
  String get scKeep;

  /// No description provided for @scErrSave.
  ///
  /// In en, this message translates to:
  /// **'The count could not be saved. Try again.'**
  String get scErrSave;

  /// No description provided for @scErrNegative.
  ///
  /// In en, this message translates to:
  /// **'A count cannot be negative.'**
  String get scErrNegative;

  /// No description provided for @scOff.
  ///
  /// In en, this message translates to:
  /// **'Stock count is switched off for this business.'**
  String get scOff;

  /// No description provided for @plTitle.
  ///
  /// In en, this message translates to:
  /// **'Link a POS'**
  String get plTitle;

  /// No description provided for @plRowValue.
  ///
  /// In en, this message translates to:
  /// **'Link a desktop till'**
  String get plRowValue;

  /// No description provided for @plIntro.
  ///
  /// In en, this message translates to:
  /// **'Link a desktop till to this business'**
  String get plIntro;

  /// No description provided for @plIntroSub.
  ///
  /// In en, this message translates to:
  /// **'The desktop asks for a 6-digit code. This phone makes it.'**
  String get plIntroSub;

  /// No description provided for @plStep1.
  ///
  /// In en, this message translates to:
  /// **'Open the desktop app and choose Link to a business.'**
  String get plStep1;

  /// No description provided for @plStep2.
  ///
  /// In en, this message translates to:
  /// **'Scan the QR it shows, or tap Show code.'**
  String get plStep2;

  /// No description provided for @plStep3.
  ///
  /// In en, this message translates to:
  /// **'Type the 6 digits on the desktop.'**
  String get plStep3;

  /// No description provided for @plScan.
  ///
  /// In en, this message translates to:
  /// **'Scan the desktop QR'**
  String get plScan;

  /// No description provided for @plShow.
  ///
  /// In en, this message translates to:
  /// **'Show code'**
  String get plShow;

  /// No description provided for @plNotDesktopQr.
  ///
  /// In en, this message translates to:
  /// **'This is not a desktop QR.'**
  String get plNotDesktopQr;

  /// No description provided for @plExpiresIn.
  ///
  /// In en, this message translates to:
  /// **'Expires in {time}'**
  String plExpiresIn(String time);

  /// No description provided for @plWaiting.
  ///
  /// In en, this message translates to:
  /// **'Type this code on the desktop. Waiting for it…'**
  String get plWaiting;

  /// No description provided for @plNewCode.
  ///
  /// In en, this message translates to:
  /// **'New code'**
  String get plNewCode;

  /// No description provided for @plChoosing.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get plChoosing;

  /// No description provided for @plChoosingBody.
  ///
  /// In en, this message translates to:
  /// **'{name} is choosing how to link. Keep this screen open.'**
  String plChoosingBody(String name);

  /// No description provided for @plDeviceFallback.
  ///
  /// In en, this message translates to:
  /// **'A desktop till'**
  String get plDeviceFallback;

  /// No description provided for @plLinked.
  ///
  /// In en, this message translates to:
  /// **'{name} is linked'**
  String plLinked(String name);

  /// No description provided for @plLinkedBody.
  ///
  /// In en, this message translates to:
  /// **'You can see it in the dashboard under Devices.'**
  String get plLinkedBody;

  /// No description provided for @plLinkAnother.
  ///
  /// In en, this message translates to:
  /// **'Link another'**
  String get plLinkAnother;

  /// No description provided for @plExpired.
  ///
  /// In en, this message translates to:
  /// **'This code expired. Make a new one.'**
  String get plExpired;

  /// No description provided for @plReplaced.
  ///
  /// In en, this message translates to:
  /// **'A newer code replaced this one. Make a new one if you need it.'**
  String get plReplaced;

  /// No description provided for @plTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many codes'**
  String get plTooMany;

  /// No description provided for @plTooManyBody.
  ///
  /// In en, this message translates to:
  /// **'You made 10 codes in the last hour. Try again in a little while.'**
  String get plTooManyBody;

  /// No description provided for @plOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet'**
  String get plOffline;

  /// No description provided for @plOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'Linking a POS needs a connection. Connect and try again.'**
  String get plOfflineBody;

  /// No description provided for @plTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get plTryAgain;

  /// No description provided for @plForbidden.
  ///
  /// In en, this message translates to:
  /// **'Only owners and managers can link a POS.'**
  String get plForbidden;

  /// No description provided for @plError.
  ///
  /// In en, this message translates to:
  /// **'The code could not be made. Try again.'**
  String get plError;

  /// No description provided for @oaTitle.
  ///
  /// In en, this message translates to:
  /// **'Owner approval'**
  String get oaTitle;

  /// No description provided for @oaAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask the owner to type their PIN {what}.'**
  String oaAsk(String what);

  /// No description provided for @oaWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN. {n} tries left.'**
  String oaWrong(int n);

  /// No description provided for @oaLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait {s} seconds.'**
  String oaLocked(int s);

  /// No description provided for @oaNoOwner.
  ///
  /// In en, this message translates to:
  /// **'No owner PIN is saved on this phone. The owner needs to sign in here once and set a PIN.'**
  String get oaNoOwner;

  /// No description provided for @oaOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get oaOk;

  /// No description provided for @oaWhatDiscount.
  ///
  /// In en, this message translates to:
  /// **'to give a discount'**
  String get oaWhatDiscount;

  /// No description provided for @oaWhatReturn.
  ///
  /// In en, this message translates to:
  /// **'to return items'**
  String get oaWhatReturn;

  /// No description provided for @oaWhatCancel.
  ///
  /// In en, this message translates to:
  /// **'to cancel this sale'**
  String get oaWhatCancel;

  /// No description provided for @oaWhatStock.
  ///
  /// In en, this message translates to:
  /// **'to change stock'**
  String get oaWhatStock;

  /// No description provided for @oaWhatCount.
  ///
  /// In en, this message translates to:
  /// **'to apply the stock count'**
  String get oaWhatCount;

  /// No description provided for @cnBtn.
  ///
  /// In en, this message translates to:
  /// **'Cancel sale'**
  String get cnBtn;

  /// No description provided for @cnTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this sale?'**
  String get cnTitle;

  /// No description provided for @cnReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get cnReceipt;

  /// No description provided for @cnAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get cnAmount;

  /// No description provided for @cnBody.
  ///
  /// In en, this message translates to:
  /// **'Items go back to stock. No money moves: give back what the customer paid yourself. This cannot be undone.'**
  String get cnBody;

  /// No description provided for @cnReason.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get cnReason;

  /// No description provided for @cnReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Customer changed their mind'**
  String get cnReasonHint;

  /// No description provided for @cnKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep sale'**
  String get cnKeep;

  /// No description provided for @cnConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel sale'**
  String get cnConfirm;

  /// No description provided for @cnCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cnCancelled;

  /// No description provided for @cnReasonLine.
  ///
  /// In en, this message translates to:
  /// **'Reason: {r}'**
  String cnReasonLine(String r);

  /// No description provided for @cnWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting to sync. Stock returns when it does.'**
  String get cnWaiting;

  /// No description provided for @cnHasRefund.
  ///
  /// In en, this message translates to:
  /// **'This sale has a refund, so it cannot be cancelled.'**
  String get cnHasRefund;

  /// No description provided for @cnDone.
  ///
  /// In en, this message translates to:
  /// **'Sale cancelled'**
  String get cnDone;

  /// No description provided for @cnErr.
  ///
  /// In en, this message translates to:
  /// **'The sale could not be cancelled. Try again.'**
  String get cnErr;

  /// No description provided for @cnGone.
  ///
  /// In en, this message translates to:
  /// **'This sale can no longer be cancelled.'**
  String get cnGone;

  /// No description provided for @loginEnterPassword.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password.'**
  String get loginEnterPassword;

  /// No description provided for @loginInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid phone number or password.'**
  String get loginInvalidCredentials;

  /// No description provided for @otpInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'Invalid code. Please try again.'**
  String get otpInvalidCode;

  /// No description provided for @otpResendFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not resend the code. Please try again.'**
  String get otpResendFailed;

  /// No description provided for @errorGenericTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGenericTryAgain;

  /// No description provided for @registrationTitle.
  ///
  /// In en, this message translates to:
  /// **'Registration'**
  String get registrationTitle;

  /// No description provided for @ibxReceiptHistory.
  ///
  /// In en, this message translates to:
  /// **'Receipt history'**
  String get ibxReceiptHistory;

  /// No description provided for @ibxReceiptHistorySub.
  ///
  /// In en, this message translates to:
  /// **'Review recent inbound stock receipts'**
  String get ibxReceiptHistorySub;

  /// No description provided for @ibxReceiveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not receive the stock. Please try again.'**
  String get ibxReceiveFailed;

  /// No description provided for @ibxTitle.
  ///
  /// In en, this message translates to:
  /// **'Inbound receiving'**
  String get ibxTitle;

  /// No description provided for @ibxSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Receive stock and review receipt history'**
  String get ibxSubtitle;

  /// No description provided for @ibxTabReceive.
  ///
  /// In en, this message translates to:
  /// **'Receive stock'**
  String get ibxTabReceive;

  /// No description provided for @ibxTabHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get ibxTabHistory;

  /// No description provided for @ibxVendorLabel.
  ///
  /// In en, this message translates to:
  /// **'Vendor *'**
  String get ibxVendorLabel;

  /// No description provided for @ibxVendorRequired.
  ///
  /// In en, this message translates to:
  /// **'Vendor is required'**
  String get ibxVendorRequired;

  /// No description provided for @ibxReferenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Reference *'**
  String get ibxReferenceLabel;

  /// No description provided for @ibxReferenceRequired.
  ///
  /// In en, this message translates to:
  /// **'Reference is required'**
  String get ibxReferenceRequired;

  /// No description provided for @ibxNotesOptional.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get ibxNotesOptional;

  /// No description provided for @ibxProducts.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get ibxProducts;

  /// No description provided for @ibxSubmitting.
  ///
  /// In en, this message translates to:
  /// **'Submitting...'**
  String get ibxSubmitting;

  /// No description provided for @ibxItemN.
  ///
  /// In en, this message translates to:
  /// **'Item {n}'**
  String ibxItemN(String n);

  /// No description provided for @ibxSelectProduct.
  ///
  /// In en, this message translates to:
  /// **'Select product...'**
  String get ibxSelectProduct;

  /// No description provided for @ibxQtyLabel.
  ///
  /// In en, this message translates to:
  /// **'Qty *'**
  String get ibxQtyLabel;

  /// No description provided for @ibxRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get ibxRequired;

  /// No description provided for @ibxCostLabel.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get ibxCostLabel;

  /// No description provided for @ibxExpiryLabel.
  ///
  /// In en, this message translates to:
  /// **'Expiry'**
  String get ibxExpiryLabel;

  /// No description provided for @ibxBatchLabel.
  ///
  /// In en, this message translates to:
  /// **'Batch #'**
  String get ibxBatchLabel;

  /// No description provided for @ibxPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Select product'**
  String get ibxPickerTitle;

  /// No description provided for @ibxShowingN.
  ///
  /// In en, this message translates to:
  /// **'Showing {count} products'**
  String ibxShowingN(String count);

  /// No description provided for @ibxResultsN.
  ///
  /// In en, this message translates to:
  /// **'{count} results'**
  String ibxResultsN(String count);

  /// No description provided for @ibxSearchMore.
  ///
  /// In en, this message translates to:
  /// **'Search to find more'**
  String get ibxSearchMore;

  /// No description provided for @ibxNoProductsFound.
  ///
  /// In en, this message translates to:
  /// **'No products found'**
  String get ibxNoProductsFound;

  /// No description provided for @ibxUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Unnamed product'**
  String get ibxUnnamed;

  /// No description provided for @ibxSku.
  ///
  /// In en, this message translates to:
  /// **'SKU: {sku}'**
  String ibxSku(String sku);

  /// No description provided for @ibxBarcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode: {code}'**
  String ibxBarcode(String code);

  /// No description provided for @ibxNoHistory.
  ///
  /// In en, this message translates to:
  /// **'No inbound transactions yet'**
  String get ibxNoHistory;

  /// No description provided for @ibxItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String ibxItems(int count);

  /// No description provided for @ibxQty.
  ///
  /// In en, this message translates to:
  /// **'Qty: {qty}'**
  String ibxQty(String qty);

  /// No description provided for @erxTitle.
  ///
  /// In en, this message translates to:
  /// **'Expiry report'**
  String get erxTitle;

  /// No description provided for @erxEmpty.
  ///
  /// In en, this message translates to:
  /// **'No items found'**
  String get erxEmpty;

  /// No description provided for @erxBatch.
  ///
  /// In en, this message translates to:
  /// **'Batch: {batch}'**
  String erxBatch(String batch);

  /// No description provided for @erxQtyExpiry.
  ///
  /// In en, this message translates to:
  /// **'Qty: {qty} · {date}'**
  String erxQtyExpiry(String qty, String date);

  /// No description provided for @erxExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get erxExpired;

  /// No description provided for @erxDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count}d left'**
  String erxDaysLeft(String count);

  /// No description provided for @erxSoon.
  ///
  /// In en, this message translates to:
  /// **'Expiring soon'**
  String get erxSoon;

  /// No description provided for @erxAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get erxAll;

  /// No description provided for @errNoInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Please check your network and try again.'**
  String get errNoInternet;

  /// No description provided for @errTimeout.
  ///
  /// In en, this message translates to:
  /// **'The connection timed out. Please try again.'**
  String get errTimeout;

  /// No description provided for @errForbidden.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to do this.'**
  String get errForbidden;

  /// No description provided for @errSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get errSessionExpired;

  /// No description provided for @errNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find what you were looking for.'**
  String get errNotFound;

  /// No description provided for @errConflict.
  ///
  /// In en, this message translates to:
  /// **'That action conflicts with existing data. Please refresh and try again.'**
  String get errConflict;

  /// No description provided for @errTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment and try again.'**
  String get errTooMany;

  /// No description provided for @errServerTrouble.
  ///
  /// In en, this message translates to:
  /// **'The server is having trouble right now. Please try again shortly.'**
  String get errServerTrouble;

  /// No description provided for @skCount.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get skCount;

  /// No description provided for @skAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get skAll;

  /// No description provided for @skAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get skAdd;

  /// No description provided for @skOut.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get skOut;

  /// No description provided for @skLowMin.
  ///
  /// In en, this message translates to:
  /// **'Low · min {n}'**
  String skLowMin(String n);

  /// No description provided for @skInStock.
  ///
  /// In en, this message translates to:
  /// **'in stock'**
  String get skInStock;

  /// No description provided for @skExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired {n} days ago'**
  String skExpired(String n);

  /// No description provided for @skExpiresIn.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Expires in 1 day} other{Expires in {n} days}}'**
  String skExpiresIn(int n);

  /// No description provided for @skExpiresToday.
  ///
  /// In en, this message translates to:
  /// **'Expires today'**
  String get skExpiresToday;

  /// No description provided for @skUnits.
  ///
  /// In en, this message translates to:
  /// **'{n, select, 1{1 unit} other{{n} units}}'**
  String skUnits(String n);

  /// No description provided for @skAllStockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything is stocked'**
  String get skAllStockedTitle;

  /// No description provided for @skAllStockedBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing is low or out right now. Search or open All to see every product.'**
  String get skAllStockedBody;

  /// No description provided for @skNothingExpiring.
  ///
  /// In en, this message translates to:
  /// **'Nothing is close to expiring.'**
  String get skNothingExpiring;

  /// No description provided for @skOpenExpiryReport.
  ///
  /// In en, this message translates to:
  /// **'Open full expiry report'**
  String get skOpenExpiryReport;

  /// No description provided for @skNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No product matches your search.'**
  String get skNoMatch;

  /// No description provided for @skNoProducts.
  ///
  /// In en, this message translates to:
  /// **'No products track stock yet.'**
  String get skNoProducts;

  /// No description provided for @skRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently added'**
  String get skRecent;

  /// No description provided for @skLowOrOut.
  ///
  /// In en, this message translates to:
  /// **'Low or out of stock'**
  String get skLowOrOut;

  /// No description provided for @skAddedVisit.
  ///
  /// In en, this message translates to:
  /// **'Added in this visit'**
  String get skAddedVisit;

  /// No description provided for @skAddedBanner.
  ///
  /// In en, this message translates to:
  /// **'Added {n} to {name}'**
  String skAddedBanner(String n, String name);

  /// No description provided for @skUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get skUndo;

  /// No description provided for @skDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get skDone;

  /// No description provided for @skProductsAdded.
  ///
  /// In en, this message translates to:
  /// **'{n} products added'**
  String skProductsAdded(String n);

  /// No description provided for @skProductAdded.
  ///
  /// In en, this message translates to:
  /// **'1 product added'**
  String get skProductAdded;

  /// No description provided for @skUnitsTotal.
  ///
  /// In en, this message translates to:
  /// **'{n} units in total'**
  String skUnitsTotal(String n);

  /// No description provided for @skFilterCounted.
  ///
  /// In en, this message translates to:
  /// **'Counted'**
  String get skFilterCounted;

  /// No description provided for @skFilterNotCounted.
  ///
  /// In en, this message translates to:
  /// **'Not counted'**
  String get skFilterNotCounted;

  /// No description provided for @skFilterDifferent.
  ///
  /// In en, this message translates to:
  /// **'Different'**
  String get skFilterDifferent;

  /// No description provided for @skCountNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet.'**
  String get skCountNone;

  /// No description provided for @xrTitle.
  ///
  /// In en, this message translates to:
  /// **'Expiry'**
  String get xrTitle;

  /// No description provided for @xrHeadlineWeek.
  ///
  /// In en, this message translates to:
  /// **'Expires in the next 7 days'**
  String get xrHeadlineWeek;

  /// No description provided for @xrAtCost.
  ///
  /// In en, this message translates to:
  /// **'at cost'**
  String get xrAtCost;

  /// No description provided for @xrBatchesUnits.
  ///
  /// In en, this message translates to:
  /// **'{b} batches, {u} units.'**
  String xrBatchesUnits(String b, String u);

  /// No description provided for @xrExpiredSummary.
  ///
  /// In en, this message translates to:
  /// **'{b} batches ({u} units) already expired.'**
  String xrExpiredSummary(String b, String u);

  /// No description provided for @xrNothingWeek.
  ///
  /// In en, this message translates to:
  /// **'Nothing expires in the next 7 days.'**
  String get xrNothingWeek;

  /// No description provided for @xrRange14.
  ///
  /// In en, this message translates to:
  /// **'2 weeks'**
  String get xrRange14;

  /// No description provided for @xrRange30.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get xrRange30;

  /// No description provided for @xrRange90.
  ///
  /// In en, this message translates to:
  /// **'90 days'**
  String get xrRange90;

  /// No description provided for @xrExpiringIn.
  ///
  /// In en, this message translates to:
  /// **'expiring in {n} days'**
  String xrExpiringIn(String n);

  /// No description provided for @xrLegendExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get xrLegendExpired;

  /// No description provided for @xrLegendWeek.
  ///
  /// In en, this message translates to:
  /// **'Within 7 days'**
  String get xrLegendWeek;

  /// No description provided for @xrLegendLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get xrLegendLater;

  /// No description provided for @xrEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get xrEarlier;

  /// No description provided for @xrToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get xrToday;

  /// No description provided for @xrPlusDays.
  ///
  /// In en, this message translates to:
  /// **'+{n} d'**
  String xrPlusDays(String n);

  /// No description provided for @xrScrubHint.
  ///
  /// In en, this message translates to:
  /// **'Drag across the chart. The list shows that day.'**
  String get xrScrubHint;

  /// No description provided for @xrBatchesCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 batch} other{{n} batches}}'**
  String xrBatchesCount(int n);

  /// No description provided for @xrNoBatchesBar.
  ///
  /// In en, this message translates to:
  /// **'No batches in this period.'**
  String get xrNoBatchesBar;

  /// No description provided for @xrChartSemantics.
  ///
  /// In en, this message translates to:
  /// **'Expiry chart. {summary}'**
  String xrChartSemantics(String summary);

  /// No description provided for @xrWhatFirst.
  ///
  /// In en, this message translates to:
  /// **'What to do first'**
  String get xrWhatFirst;

  /// No description provided for @xrTipRemove.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Remove 1 expired batch} other{Remove {n} expired batches}}'**
  String xrTipRemove(int n);

  /// No description provided for @xrTipRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'before they are sold by mistake.'**
  String get xrTipRemoveBody;

  /// No description provided for @xrUnitsCost.
  ///
  /// In en, this message translates to:
  /// **'{u} units, {c}'**
  String xrUnitsCost(String u, String c);

  /// No description provided for @xrTipWont.
  ///
  /// In en, this message translates to:
  /// **'{name} will not sell out in time.'**
  String xrTipWont(String name);

  /// No description provided for @xrTipWontBody.
  ///
  /// In en, this message translates to:
  /// **'{qty} units, {days} days left, you sell about {rate} a day.'**
  String xrTipWontBody(String qty, String days, String rate);

  /// No description provided for @xrTipWontNoSales.
  ///
  /// In en, this message translates to:
  /// **'{qty} units, {days} days left, no sales in the last 30 days.'**
  String xrTipWontNoSales(String qty, String days);

  /// No description provided for @xrTipWontLoss.
  ///
  /// In en, this message translates to:
  /// **'About {n} units will expire'**
  String xrTipWontLoss(String n);

  /// No description provided for @xrTipsNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing needs action right now.'**
  String get xrTipsNone;

  /// No description provided for @xrByCategory.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get xrByCategory;

  /// No description provided for @xrCatSubCost.
  ///
  /// In en, this message translates to:
  /// **'Cost of batches expired or expiring in the next {n} days'**
  String xrCatSubCost(String n);

  /// No description provided for @xrCatSubUnits.
  ///
  /// In en, this message translates to:
  /// **'Units of batches expired or expiring in the next {n} days'**
  String xrCatSubUnits(String n);

  /// No description provided for @xrOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get xrOther;

  /// No description provided for @xrNoCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get xrNoCategory;

  /// No description provided for @xrForecastTitle.
  ///
  /// In en, this message translates to:
  /// **'Will it sell in time?'**
  String get xrForecastTitle;

  /// No description provided for @xrForecastSub.
  ///
  /// In en, this message translates to:
  /// **'Stock against your sales of the last 30 days'**
  String get xrForecastSub;

  /// No description provided for @xrForecastRow.
  ///
  /// In en, this message translates to:
  /// **'{qty} units, {days} days left'**
  String xrForecastRow(String qty, String days);

  /// No description provided for @xrWillSellExpire.
  ///
  /// In en, this message translates to:
  /// **'{s} will sell, {e} will expire'**
  String xrWillSellExpire(String s, String e);

  /// No description provided for @xrAllWillSell.
  ///
  /// In en, this message translates to:
  /// **'All will sell'**
  String get xrAllWillSell;

  /// No description provided for @xrNoSalesNote.
  ///
  /// In en, this message translates to:
  /// **'No sales in the last 30 days'**
  String get xrNoSalesNote;

  /// No description provided for @xrForecastEmpty.
  ///
  /// In en, this message translates to:
  /// **'No batches are about to expire.'**
  String get xrForecastEmpty;

  /// No description provided for @xrSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all batches'**
  String get xrSeeAll;

  /// No description provided for @xrAllBatches.
  ///
  /// In en, this message translates to:
  /// **'All batches'**
  String get xrAllBatches;

  /// No description provided for @xrFilterExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get xrFilterExpired;

  /// No description provided for @xrFilterWeek.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get xrFilterWeek;

  /// No description provided for @xrFilterMonth.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get xrFilterMonth;

  /// No description provided for @xrDoFirst.
  ///
  /// In en, this message translates to:
  /// **'Do first'**
  String get xrDoFirst;

  /// No description provided for @xrShowMore.
  ///
  /// In en, this message translates to:
  /// **'Show {n} more'**
  String xrShowMore(String n);

  /// No description provided for @xrLeftSelling.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Expires today · you sell {rate} a day} =1{1 day left · you sell {rate} a day} other{{days} days left · you sell {rate} a day}}'**
  String xrLeftSelling(int days, String rate);

  /// No description provided for @xrLeftNoSales.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Expires today · no sales in 30 days} =1{1 day left · no sales in 30 days} other{{days} days left · no sales in 30 days}}'**
  String xrLeftNoSales(int days);

  /// No description provided for @xrOfWillExpire.
  ///
  /// In en, this message translates to:
  /// **'of {qty} will expire'**
  String xrOfWillExpire(String qty);

  /// No description provided for @xrWeekPart.
  ///
  /// In en, this message translates to:
  /// **'{value} of it in the next 7 days'**
  String xrWeekPart(String value);

  /// No description provided for @xrExpiringTitle.
  ///
  /// In en, this message translates to:
  /// **'Expiring in {n} days'**
  String xrExpiringTitle(String n);

  /// No description provided for @xrRemoveWhy.
  ///
  /// In en, this message translates to:
  /// **'Before they are sold by mistake'**
  String get xrRemoveWhy;

  /// No description provided for @xrCatNext.
  ///
  /// In en, this message translates to:
  /// **'next {n} days, {unit}'**
  String xrCatNext(String n, String unit);

  /// No description provided for @usExpiryNone.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get usExpiryNone;

  /// No description provided for @usNotFollowed.
  ///
  /// In en, this message translates to:
  /// **'These units will not be followed'**
  String get usNotFollowed;

  /// No description provided for @usNotFollowedShort.
  ///
  /// In en, this message translates to:
  /// **'Not followed for expiry'**
  String get usNotFollowedShort;

  /// No description provided for @usNewBatch.
  ///
  /// In en, this message translates to:
  /// **'Makes a new batch of {n}'**
  String usNewBatch(String n);

  /// No description provided for @usNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get usNone;

  /// No description provided for @usWeek.
  ///
  /// In en, this message translates to:
  /// **'1 week'**
  String get usWeek;

  /// No description provided for @usMonth.
  ///
  /// In en, this message translates to:
  /// **'1 month'**
  String get usMonth;

  /// No description provided for @us6Months.
  ///
  /// In en, this message translates to:
  /// **'6 months'**
  String get us6Months;

  /// No description provided for @usPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick date…'**
  String get usPickDate;

  /// No description provided for @usOnShelf.
  ///
  /// In en, this message translates to:
  /// **'On the shelf now'**
  String get usOnShelf;

  /// No description provided for @usNoDated.
  ///
  /// In en, this message translates to:
  /// **'No dated stock yet'**
  String get usNoDated;

  /// No description provided for @usOldestFirst.
  ///
  /// In en, this message translates to:
  /// **'oldest first'**
  String get usOldestFirst;

  /// No description provided for @usExpiredUnits.
  ///
  /// In en, this message translates to:
  /// **'{n, select, 1{1 unit has expired} other{{n} units have expired}}'**
  String usExpiredUnits(String n);

  /// No description provided for @usFill.
  ///
  /// In en, this message translates to:
  /// **'Fill {n}'**
  String usFill(String n);

  /// No description provided for @usTakeOff.
  ///
  /// In en, this message translates to:
  /// **'Take them off the shelf'**
  String get usTakeOff;

  /// No description provided for @usComesOut.
  ///
  /// In en, this message translates to:
  /// **'Comes out of'**
  String get usComesOut;

  /// No description provided for @usNoDateStock.
  ///
  /// In en, this message translates to:
  /// **'Without a date'**
  String get usNoDateStock;

  /// No description provided for @pcSoonest.
  ///
  /// In en, this message translates to:
  /// **'Soonest {date}'**
  String pcSoonest(String date);

  /// No description provided for @pcExpiredUnits.
  ///
  /// In en, this message translates to:
  /// **'{n, select, 1{1 unit expired} other{{n} units expired}}'**
  String pcExpiredUnits(String n);

  /// No description provided for @pcBatchesTitle.
  ///
  /// In en, this message translates to:
  /// **'Batches'**
  String get pcBatchesTitle;

  /// No description provided for @xrSecWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get xrSecWeek;

  /// No description provided for @xrSecMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get xrSecMonth;

  /// No description provided for @xrNoneExpired.
  ///
  /// In en, this message translates to:
  /// **'Nothing expired on the shelf'**
  String get xrNoneExpired;

  /// No description provided for @xrWorkedOut.
  ///
  /// In en, this message translates to:
  /// **'Worked out from your stock: the oldest is sold first.'**
  String get xrWorkedOut;

  /// No description provided for @xrRemoveAsk.
  ///
  /// In en, this message translates to:
  /// **'Remove {n} × {name} from stock?'**
  String xrRemoveAsk(String n, String name);

  /// No description provided for @xrRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed {n}'**
  String xrRemoved(String n);

  /// No description provided for @xrDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get xrDetails;

  /// No description provided for @xrUnitsWord.
  ///
  /// In en, this message translates to:
  /// **'units'**
  String get xrUnitsWord;

  /// No description provided for @xrBatchOn.
  ///
  /// In en, this message translates to:
  /// **'Batch {date}'**
  String xrBatchOn(String date);

  /// No description provided for @xrNoBatches.
  ///
  /// In en, this message translates to:
  /// **'No batches match.'**
  String get xrNoBatches;

  /// No description provided for @rpPeriodToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get rpPeriodToday;

  /// No description provided for @rpPeriodYesterday.
  ///
  /// In en, this message translates to:
  /// **'yesterday'**
  String get rpPeriodYesterday;

  /// No description provided for @rpPeriodWeek.
  ///
  /// In en, this message translates to:
  /// **'this week'**
  String get rpPeriodWeek;

  /// No description provided for @rpPeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'this month'**
  String get rpPeriodMonth;

  /// No description provided for @rpPeriodRange.
  ///
  /// In en, this message translates to:
  /// **'in this range'**
  String get rpPeriodRange;

  /// No description provided for @rpHeadNet.
  ///
  /// In en, this message translates to:
  /// **'Net sales {period}'**
  String rpHeadNet(String period);

  /// No description provided for @rpHeadCount.
  ///
  /// In en, this message translates to:
  /// **'Sales {period}'**
  String rpHeadCount(String period);

  /// No description provided for @rpVsYesterday.
  ///
  /// In en, this message translates to:
  /// **'vs yesterday'**
  String get rpVsYesterday;

  /// No description provided for @rpVsDayBefore.
  ///
  /// In en, this message translates to:
  /// **'vs the day before'**
  String get rpVsDayBefore;

  /// No description provided for @rpVsLastWeek.
  ///
  /// In en, this message translates to:
  /// **'vs last week'**
  String get rpVsLastWeek;

  /// No description provided for @rpVsLastMonth.
  ///
  /// In en, this message translates to:
  /// **'vs last month'**
  String get rpVsLastMonth;

  /// No description provided for @rpVsPrevious.
  ///
  /// In en, this message translates to:
  /// **'vs the previous period'**
  String get rpVsPrevious;

  /// No description provided for @rpSalesWord.
  ///
  /// In en, this message translates to:
  /// **'sales'**
  String get rpSalesWord;

  /// No description provided for @rpSalesOnly.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sale} other{{count} sales}}'**
  String rpSalesOnly(int count);

  /// No description provided for @rpLegendThis.
  ///
  /// In en, this message translates to:
  /// **'This period'**
  String get rpLegendThis;

  /// No description provided for @rpLegendLast.
  ///
  /// In en, this message translates to:
  /// **'Last period'**
  String get rpLegendLast;

  /// No description provided for @rpChartSemantics.
  ///
  /// In en, this message translates to:
  /// **'Sales chart. {value}'**
  String rpChartSemantics(String value);

  /// No description provided for @rpStoodOut.
  ///
  /// In en, this message translates to:
  /// **'What stood out'**
  String get rpStoodOut;

  /// No description provided for @rpInsBestDayLead.
  ///
  /// In en, this message translates to:
  /// **'{day} was your best day'**
  String rpInsBestDayLead(String day);

  /// No description provided for @rpInsBestDayRest.
  ///
  /// In en, this message translates to:
  /// **', {pct}% above a usual day.'**
  String rpInsBestDayRest(String pct);

  /// No description provided for @rpInsRefundsUp.
  ///
  /// In en, this message translates to:
  /// **'Returns rose {pct}%'**
  String rpInsRefundsUp(String pct);

  /// No description provided for @rpInsRefundsDown.
  ///
  /// In en, this message translates to:
  /// **'Returns fell {pct}%'**
  String rpInsRefundsDown(String pct);

  /// No description provided for @rpInsRefundsNew.
  ///
  /// In en, this message translates to:
  /// **'Returns appeared'**
  String get rpInsRefundsNew;

  /// No description provided for @rpInsRefundsMoney.
  ///
  /// In en, this message translates to:
  /// **': {amount} from {count} returns.'**
  String rpInsRefundsMoney(String amount, String count);

  /// No description provided for @rpInsRefundsCount.
  ///
  /// In en, this message translates to:
  /// **': {count} returns.'**
  String rpInsRefundsCount(String count);

  /// No description provided for @rpInsPeakLead.
  ///
  /// In en, this message translates to:
  /// **'Busiest hours: {from} to {to}'**
  String rpInsPeakLead(String from, String to);

  /// No description provided for @rpInsPeakRest.
  ///
  /// In en, this message translates to:
  /// **'. They brought {pct}% of the sales.'**
  String rpInsPeakRest(String pct);

  /// No description provided for @rpWhereMoney.
  ///
  /// In en, this message translates to:
  /// **'Where the money came from'**
  String get rpWhereMoney;

  /// No description provided for @rpWhereSales.
  ///
  /// In en, this message translates to:
  /// **'How the sales were paid'**
  String get rpWhereSales;

  /// No description provided for @rpPaySub.
  ///
  /// In en, this message translates to:
  /// **'{net} net · {gross} gross'**
  String rpPaySub(String net, String gross);

  /// No description provided for @rpBestSellers.
  ///
  /// In en, this message translates to:
  /// **'Best sellers'**
  String get rpBestSellers;

  /// No description provided for @rpBySales.
  ///
  /// In en, this message translates to:
  /// **'By sales value'**
  String get rpBySales;

  /// No description provided for @rpByQty.
  ///
  /// In en, this message translates to:
  /// **'By quantity'**
  String get rpByQty;

  /// No description provided for @rpSeeAllProducts.
  ///
  /// In en, this message translates to:
  /// **'See all products'**
  String get rpSeeAllProducts;

  /// No description provided for @rpAllProducts.
  ///
  /// In en, this message translates to:
  /// **'All products'**
  String get rpAllProducts;

  /// No description provided for @rpSearchProducts.
  ///
  /// In en, this message translates to:
  /// **'Search products'**
  String get rpSearchProducts;

  /// No description provided for @rpSortValue.
  ///
  /// In en, this message translates to:
  /// **'By value'**
  String get rpSortValue;

  /// No description provided for @rpSortQty.
  ///
  /// In en, this message translates to:
  /// **'By quantity'**
  String get rpSortQty;

  /// No description provided for @rpSlowMovers.
  ///
  /// In en, this message translates to:
  /// **'Slow movers'**
  String get rpSlowMovers;

  /// No description provided for @rpSlowNote.
  ///
  /// In en, this message translates to:
  /// **'The lowest sellers among the products that sold.'**
  String get rpSlowNote;

  /// No description provided for @rpNoProductMatch.
  ///
  /// In en, this message translates to:
  /// **'No product matches'**
  String get rpNoProductMatch;

  /// No description provided for @rpPeakSub.
  ///
  /// In en, this message translates to:
  /// **'Peak: {from} to {to}, {pct}% of sales'**
  String rpPeakSub(String from, String to, String pct);

  /// No description provided for @rpBusiestDaySub.
  ///
  /// In en, this message translates to:
  /// **'Busiest day: {day}'**
  String rpBusiestDaySub(String day);

  /// No description provided for @rpUpdatedOffline.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}, offline'**
  String rpUpdatedOffline(String time);

  /// No description provided for @rsTitle.
  ///
  /// In en, this message translates to:
  /// **'Share report'**
  String get rsTitle;

  /// No description provided for @rsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare the report. Try again.'**
  String get rsFailed;

  /// No description provided for @rsCountVariance.
  ///
  /// In en, this message translates to:
  /// **'Count differences'**
  String get rsCountVariance;

  /// No description provided for @rsMoreLines.
  ///
  /// In en, this message translates to:
  /// **'+{n} more'**
  String rsMoreLines(String n);

  /// No description provided for @sfShareSummary.
  ///
  /// In en, this message translates to:
  /// **'Share summary'**
  String get sfShareSummary;

  /// No description provided for @nfUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get nfUnread;

  /// No description provided for @nfYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get nfYesterday;

  /// No description provided for @nfRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get nfRead;

  /// No description provided for @imgNewImageSelected.
  ///
  /// In en, this message translates to:
  /// **'New image selected'**
  String get imgNewImageSelected;

  /// No description provided for @imgCurrentImage.
  ///
  /// In en, this message translates to:
  /// **'Current image'**
  String get imgCurrentImage;

  /// No description provided for @imgChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get imgChange;

  /// No description provided for @imgRemoveImage.
  ///
  /// In en, this message translates to:
  /// **'Remove image'**
  String get imgRemoveImage;

  /// No description provided for @imgChooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get imgChooseFromGallery;

  /// No description provided for @imgTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get imgTakePhoto;

  /// No description provided for @imgCameraPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Camera permission is required to take a photo.'**
  String get imgCameraPermissionRequired;

  /// No description provided for @imgPhotoPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Photo permission is required to choose an image.'**
  String get imgPhotoPermissionRequired;

  /// No description provided for @imgCameraAccessNeededTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera Access Needed'**
  String get imgCameraAccessNeededTitle;

  /// No description provided for @imgPhotoAccessNeededTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo Access Needed'**
  String get imgPhotoAccessNeededTitle;

  /// No description provided for @imgCameraAccessNeededMessage.
  ///
  /// In en, this message translates to:
  /// **'Please enable camera access in Settings so you can take product and category photos.'**
  String get imgCameraAccessNeededMessage;

  /// No description provided for @imgPhotoAccessNeededMessage.
  ///
  /// In en, this message translates to:
  /// **'Please enable photo access in Settings so you can upload product and category images.'**
  String get imgPhotoAccessNeededMessage;

  /// No description provided for @imgPickerFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open image picker. Please try again.'**
  String get imgPickerFailed;

  /// No description provided for @scanTorch.
  ///
  /// In en, this message translates to:
  /// **'Torch'**
  String get scanTorch;

  /// No description provided for @scanPermissionNeededTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera permission needed'**
  String get scanPermissionNeededTitle;

  /// No description provided for @scanPermissionNeededMessage.
  ///
  /// In en, this message translates to:
  /// **'Please allow camera permission to scan product barcodes.'**
  String get scanPermissionNeededMessage;

  /// No description provided for @scanAllowCamera.
  ///
  /// In en, this message translates to:
  /// **'Allow Camera'**
  String get scanAllowCamera;

  /// No description provided for @scanPermissionDisabledTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera permission disabled'**
  String get scanPermissionDisabledTitle;

  /// No description provided for @scanPermissionDisabledMessage.
  ///
  /// In en, this message translates to:
  /// **'Open settings and enable camera permission for AmanaPOS.'**
  String get scanPermissionDisabledMessage;

  /// No description provided for @scanRestrictedTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera restricted'**
  String get scanRestrictedTitle;

  /// No description provided for @scanRestrictedMessage.
  ///
  /// In en, this message translates to:
  /// **'Camera access is restricted on this device.'**
  String get scanRestrictedMessage;

  /// No description provided for @scanPlaceBarcodeHint.
  ///
  /// In en, this message translates to:
  /// **'Place the barcode inside the frame'**
  String get scanPlaceBarcodeHint;

  /// No description provided for @bsLogoChange.
  ///
  /// In en, this message translates to:
  /// **'Change logo'**
  String get bsLogoChange;

  /// No description provided for @bsLogoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add logo'**
  String get bsLogoAdd;

  /// No description provided for @bkRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Bankak sales will stop showing this account.'**
  String get bkRemoveBody;

  /// No description provided for @mrShopRowHint.
  ///
  /// In en, this message translates to:
  /// **'Name, logo and tax'**
  String get mrShopRowHint;

  /// No description provided for @mrBankakHint.
  ///
  /// In en, this message translates to:
  /// **'Where customers send money'**
  String get mrBankakHint;

  /// No description provided for @mrOpenWith.
  ///
  /// In en, this message translates to:
  /// **'Open with {kind}'**
  String mrOpenWith(String kind);

  /// No description provided for @mrOpenWithHint.
  ///
  /// In en, this message translates to:
  /// **'No need to type your PIN'**
  String get mrOpenWithHint;

  /// No description provided for @syHeroHelp.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 needs your help} other{{count} need your help}}'**
  String syHeroHelp(int count);

  /// No description provided for @syHeroHelpBody.
  ///
  /// In en, this message translates to:
  /// **'Read why below, then choose what to do.'**
  String get syHeroHelpBody;

  /// No description provided for @syHeroWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting to be sent'**
  String syHeroWaiting(int count);

  /// No description provided for @syHeroSafe.
  ///
  /// In en, this message translates to:
  /// **'They are safe on this phone.'**
  String get syHeroSafe;

  /// No description provided for @syHeroOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet. They are safe on this phone.'**
  String get syHeroOffline;

  /// No description provided for @syHeroSendingBody.
  ///
  /// In en, this message translates to:
  /// **'You can keep selling.'**
  String get syHeroSendingBody;

  /// No description provided for @syHeroSignInBody.
  ///
  /// In en, this message translates to:
  /// **'Your unsent work is safe on this phone.'**
  String get syHeroSignInBody;

  /// No description provided for @syHeroOtherAccount.
  ///
  /// In en, this message translates to:
  /// **'Another account still has unsent work.'**
  String get syHeroOtherAccount;

  /// No description provided for @syGroupHelp.
  ///
  /// In en, this message translates to:
  /// **'Needs your help'**
  String get syGroupHelp;

  /// No description provided for @syGroupPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos not sent'**
  String get syGroupPhotos;

  /// No description provided for @syGroupOtherAccount.
  ///
  /// In en, this message translates to:
  /// **'From another account'**
  String get syGroupOtherAccount;

  /// No description provided for @syNothingRemovedFoot.
  ///
  /// In en, this message translates to:
  /// **'Nothing is removed unless you choose it and confirm.'**
  String get syNothingRemovedFoot;

  /// No description provided for @prnMine.
  ///
  /// In en, this message translates to:
  /// **'My printer'**
  String get prnMine;

  /// No description provided for @prnReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to print'**
  String get prnReady;

  /// No description provided for @prnOffHint.
  ///
  /// In en, this message translates to:
  /// **'Turn the printer on, then tap Connect.'**
  String get prnOffHint;

  /// No description provided for @prnNearby.
  ///
  /// In en, this message translates to:
  /// **'Printers nearby'**
  String get prnNearby;

  /// No description provided for @prnTapConnect.
  ///
  /// In en, this message translates to:
  /// **'Tap Connect next to your printer.'**
  String get prnTapConnect;

  /// No description provided for @prnFindMine.
  ///
  /// In en, this message translates to:
  /// **'Find my printer'**
  String get prnFindMine;

  /// No description provided for @prnCableHint.
  ///
  /// In en, this message translates to:
  /// **'For printers that do not use Bluetooth'**
  String get prnCableHint;

  /// No description provided for @prnAddress.
  ///
  /// In en, this message translates to:
  /// **'Printer address'**
  String get prnAddress;

  /// No description provided for @prnPleaseWait.
  ///
  /// In en, this message translates to:
  /// **'Please wait'**
  String get prnPleaseWait;

  /// No description provided for @shNoSalesTitle.
  ///
  /// In en, this message translates to:
  /// **'No sales yet'**
  String get shNoSalesTitle;

  /// No description provided for @shNoSalesBody.
  ///
  /// In en, this message translates to:
  /// **'Sales you make will show here.'**
  String get shNoSalesBody;

  /// No description provided for @rtWhy.
  ///
  /// In en, this message translates to:
  /// **'Why? (optional)'**
  String get rtWhy;

  /// No description provided for @rtDamaged.
  ///
  /// In en, this message translates to:
  /// **'Damaged'**
  String get rtDamaged;

  /// No description provided for @rtWrongItem.
  ///
  /// In en, this message translates to:
  /// **'Wrong item'**
  String get rtWrongItem;

  /// No description provided for @rtChangedMind.
  ///
  /// In en, this message translates to:
  /// **'Changed mind'**
  String get rtChangedMind;

  /// No description provided for @rtOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get rtOther;

  /// No description provided for @rtMoneyBack.
  ///
  /// In en, this message translates to:
  /// **'Money goes back'**
  String get rtMoneyBack;

  /// No description provided for @rtCashDrawer.
  ///
  /// In en, this message translates to:
  /// **'Cash drawer'**
  String get rtCashDrawer;

  /// No description provided for @cuChipAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get cuChipAll;

  /// No description provided for @cuOwesChip.
  ///
  /// In en, this message translates to:
  /// **'Owes · {count}'**
  String cuOwesChip(int count);

  /// No description provided for @cuOwesTitle.
  ///
  /// In en, this message translates to:
  /// **'Customers owe you'**
  String get cuOwesTitle;

  /// No description provided for @cuOwesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 customer} other{{count} customers}} · from this phone\'s records'**
  String cuOwesCount(int count);

  /// No description provided for @cuOwesTag.
  ///
  /// In en, this message translates to:
  /// **'owes'**
  String get cuOwesTag;

  /// No description provided for @cuOwesDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Owes since today} =1{Owes for 1 day} other{Owes for {count} days}}'**
  String cuOwesDays(int count);

  /// No description provided for @cuOwesNowDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Owes now · since today} =1{Owes now · 1 day} other{Owes now · {count} days}}'**
  String cuOwesNowDays(int count);

  /// No description provided for @cuReminder.
  ///
  /// In en, this message translates to:
  /// **'Send reminder on WhatsApp'**
  String get cuReminder;

  /// No description provided for @cuReminderText.
  ///
  /// In en, this message translates to:
  /// **'Hello {name}, your balance at {shop} is {amount}. Thank you.'**
  String cuReminderText(String name, String shop, String amount);

  /// No description provided for @cuBought.
  ///
  /// In en, this message translates to:
  /// **'Bought in total'**
  String get cuBought;

  /// No description provided for @cuLastVisit.
  ///
  /// In en, this message translates to:
  /// **'Last visit'**
  String get cuLastVisit;

  /// No description provided for @cuPurchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get cuPurchases;

  /// No description provided for @cuSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get cuSeeAll;

  /// No description provided for @cuPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get cuPayments;

  /// No description provided for @cuPaidCash.
  ///
  /// In en, this message translates to:
  /// **'Paid in cash'**
  String get cuPaidCash;

  /// No description provided for @cuPaidBankak.
  ///
  /// In en, this message translates to:
  /// **'Paid by Bankak'**
  String get cuPaidBankak;

  /// No description provided for @cuByUser.
  ///
  /// In en, this message translates to:
  /// **'{date} · by {name}'**
  String cuByUser(String date, String name);

  /// No description provided for @cuDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get cuDetails;

  /// No description provided for @cuNewSale.
  ///
  /// In en, this message translates to:
  /// **'New sale for {name}'**
  String cuNewSale(String name);

  /// No description provided for @cuNoPurchases.
  ///
  /// In en, this message translates to:
  /// **'No purchases yet'**
  String get cuNoPurchases;

  /// No description provided for @cuNoPurchasesBody.
  ///
  /// In en, this message translates to:
  /// **'Sales you make for {name} show here.'**
  String cuNoPurchasesBody(String name);

  /// No description provided for @cuSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save this customer to the server.'**
  String get cuSaveFailed;

  /// No description provided for @cuTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get cuTryAgain;

  /// No description provided for @cuDuplicate.
  ///
  /// In en, this message translates to:
  /// **'{name} already has this number.'**
  String cuDuplicate(String name);

  /// No description provided for @cuOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get cuOpen;

  /// No description provided for @cuDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get cuDiscardTitle;

  /// No description provided for @cuDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'What you typed will be lost.'**
  String get cuDiscardBody;

  /// No description provided for @cuDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get cuDiscard;

  /// No description provided for @cuKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get cuKeepEditing;

  /// No description provided for @rpDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get rpDay;

  /// No description provided for @rpWeekShort.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get rpWeekShort;

  /// No description provided for @rpMonthShort.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get rpMonthShort;

  /// No description provided for @rpEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get rpEarlier;

  /// No description provided for @rpLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get rpLater;

  /// No description provided for @rpTodayDate.
  ///
  /// In en, this message translates to:
  /// **'Today, {date}'**
  String rpTodayDate(Object date);

  /// No description provided for @rpYesterdayDate.
  ///
  /// In en, this message translates to:
  /// **'Yesterday, {date}'**
  String rpYesterdayDate(Object date);

  /// No description provided for @rpVsWeekBefore.
  ///
  /// In en, this message translates to:
  /// **'vs the week before'**
  String get rpVsWeekBefore;

  /// No description provided for @rpVsMonthBefore.
  ///
  /// In en, this message translates to:
  /// **'vs the month before'**
  String get rpVsMonthBefore;

  /// No description provided for @rpVsYesterdayBy.
  ///
  /// In en, this message translates to:
  /// **'vs yesterday by {time}'**
  String rpVsYesterdayBy(Object time);

  /// No description provided for @rpNetSalesCount.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get rpNetSalesCount;

  /// No description provided for @rpMoney.
  ///
  /// In en, this message translates to:
  /// **'The money'**
  String get rpMoney;

  /// No description provided for @rpSalesLine.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get rpSalesLine;

  /// No description provided for @rpReturnsLine.
  ///
  /// In en, this message translates to:
  /// **'Returns'**
  String get rpReturnsLine;

  /// No description provided for @rpNetLine.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get rpNetLine;

  /// No description provided for @rpTaxIncluded.
  ///
  /// In en, this message translates to:
  /// **'Tax collected: {amount}'**
  String rpTaxIncluded(Object amount);

  /// No description provided for @rpPayNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'Method not recorded'**
  String get rpPayNotRecorded;

  /// No description provided for @rpMoreThan.
  ///
  /// In en, this message translates to:
  /// **'{amount} more'**
  String rpMoreThan(Object amount);

  /// No description provided for @rpLessThan.
  ///
  /// In en, this message translates to:
  /// **'{amount} less'**
  String rpLessThan(Object amount);

  /// No description provided for @rpNegativeExplain.
  ///
  /// In en, this message translates to:
  /// **'Returns exceeded sales by {amount} during this period.'**
  String rpNegativeExplain(Object amount);

  /// No description provided for @rpReceived.
  ///
  /// In en, this message translates to:
  /// **'Received from sales'**
  String get rpReceived;

  /// No description provided for @rpRefundedLine.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get rpRefundedLine;

  /// No description provided for @rpNetMovement.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get rpNetMovement;

  /// No description provided for @rpPayShareNote.
  ///
  /// In en, this message translates to:
  /// **'Share of what customers paid for sales, before refunds'**
  String get rpPayShareNote;

  /// No description provided for @rpAvgNote.
  ///
  /// In en, this message translates to:
  /// **'Average per sale before returns'**
  String get rpAvgNote;

  /// No description provided for @rpOnAccountNote.
  ///
  /// In en, this message translates to:
  /// **'On account is credit given, not money collected'**
  String get rpOnAccountNote;

  /// No description provided for @rpPayDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'How this figure adds up'**
  String get rpPayDetailTitle;

  /// No description provided for @rpSeeTheSales.
  ///
  /// In en, this message translates to:
  /// **'See the sales'**
  String get rpSeeTheSales;

  /// No description provided for @rpSeeTheReturns.
  ///
  /// In en, this message translates to:
  /// **'See the returns'**
  String get rpSeeTheReturns;

  /// No description provided for @rpProfitTitle.
  ///
  /// In en, this message translates to:
  /// **'Gross profit'**
  String get rpProfitTitle;

  /// No description provided for @rpProfitSub.
  ///
  /// In en, this message translates to:
  /// **'Sales minus what the goods cost you. Not the shop\'s net profit.'**
  String get rpProfitSub;

  /// No description provided for @rpProfitSalesLine.
  ///
  /// In en, this message translates to:
  /// **'Sales with a known cost'**
  String get rpProfitSalesLine;

  /// No description provided for @rpCostOfGoods.
  ///
  /// In en, this message translates to:
  /// **'Cost of goods sold'**
  String get rpCostOfGoods;

  /// No description provided for @rpMarginLine.
  ///
  /// In en, this message translates to:
  /// **'Profit margin'**
  String get rpMarginLine;

  /// No description provided for @rpProfitCoverage.
  ///
  /// In en, this message translates to:
  /// **'Cost is known for {pct}% of sales. The rest is not counted, not assumed free.'**
  String rpProfitCoverage(Object pct);

  /// No description provided for @rpCollectTitle.
  ///
  /// In en, this message translates to:
  /// **'Money collected'**
  String get rpCollectTitle;

  /// No description provided for @rpCollectSub.
  ///
  /// In en, this message translates to:
  /// **'What actually came in, apart from credit'**
  String get rpCollectSub;

  /// No description provided for @rpCollectSales.
  ///
  /// In en, this message translates to:
  /// **'Paid for sales, after returns'**
  String get rpCollectSales;

  /// No description provided for @rpCollectRepay.
  ///
  /// In en, this message translates to:
  /// **'Debt repayments'**
  String get rpCollectRepay;

  /// No description provided for @rpCollectTotal.
  ///
  /// In en, this message translates to:
  /// **'Total collected'**
  String get rpCollectTotal;

  /// No description provided for @rpCollectCredit.
  ///
  /// In en, this message translates to:
  /// **'Sold on credit'**
  String get rpCollectCredit;

  /// No description provided for @rpCollectWriteOff.
  ///
  /// In en, this message translates to:
  /// **'Debt written off'**
  String get rpCollectWriteOff;

  /// No description provided for @rpCollectOwed.
  ///
  /// In en, this message translates to:
  /// **'Owed to you now'**
  String get rpCollectOwed;

  /// No description provided for @rpCollectOwedNote.
  ///
  /// In en, this message translates to:
  /// **'Today\'s balance, not the balance at the end of this period.'**
  String get rpCollectOwedNote;

  /// No description provided for @rpCollectRepayCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 repayment} other{{count} repayments}}'**
  String rpCollectRepayCount(int count);

  /// No description provided for @rpUnsoldNever.
  ///
  /// In en, this message translates to:
  /// **'Never sold'**
  String get rpUnsoldNever;

  /// No description provided for @rpUnsoldDays.
  ///
  /// In en, this message translates to:
  /// **'Last sold {days, plural, =1{1 day} other{{days} days}} ago'**
  String rpUnsoldDays(int days);

  /// No description provided for @rpUnsoldNoTrack.
  ///
  /// In en, this message translates to:
  /// **'Stock not tracked'**
  String get rpUnsoldNoTrack;

  /// No description provided for @rpUnsoldOut.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get rpUnsoldOut;

  /// No description provided for @rpUnsoldStock.
  ///
  /// In en, this message translates to:
  /// **'In stock: {qty}'**
  String rpUnsoldStock(Object qty);

  /// No description provided for @rpUnsoldValue.
  ///
  /// In en, this message translates to:
  /// **'worth {amount} at cost'**
  String rpUnsoldValue(Object amount);

  /// No description provided for @rpStockTitle.
  ///
  /// In en, this message translates to:
  /// **'Stock to watch'**
  String get rpStockTitle;

  /// No description provided for @rpStockNow.
  ///
  /// In en, this message translates to:
  /// **'Right now, not for the days above'**
  String get rpStockNow;

  /// No description provided for @rpStockNeeds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 product is low or out} other{{count} products are low or out}}'**
  String rpStockNeeds(int count);

  /// No description provided for @rpStockOut.
  ///
  /// In en, this message translates to:
  /// **'{count} out of stock'**
  String rpStockOut(int count);

  /// No description provided for @rpStockNegative.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 product has a count below zero} other{{count} products have a count below zero}}'**
  String rpStockNegative(int count);

  /// No description provided for @rpHowPaid.
  ///
  /// In en, this message translates to:
  /// **'How customers paid'**
  String get rpHowPaid;

  /// No description provided for @rpNoSalesYet.
  ///
  /// In en, this message translates to:
  /// **'No sales yet today'**
  String get rpNoSalesYet;

  /// No description provided for @rpYesterdaySold.
  ///
  /// In en, this message translates to:
  /// **'Yesterday you sold {amount} in {count, plural, =1{1 sale} other{{count} sales}}.'**
  String rpYesterdaySold(Object amount, int count);

  /// No description provided for @rpSeeYesterday.
  ///
  /// In en, this message translates to:
  /// **'See yesterday'**
  String get rpSeeYesterday;

  /// No description provided for @rpUncategorized.
  ///
  /// In en, this message translates to:
  /// **'Uncategorized'**
  String get rpUncategorized;

  /// No description provided for @rpSoldNothing.
  ///
  /// In en, this message translates to:
  /// **'Sold nothing'**
  String get rpSoldNothing;

  /// No description provided for @rpNothingUnsold.
  ///
  /// In en, this message translates to:
  /// **'Every product sold something'**
  String get rpNothingUnsold;

  /// No description provided for @rpSeeAllCount.
  ///
  /// In en, this message translates to:
  /// **'See all {count} products'**
  String rpSeeAllCount(Object count);

  /// No description provided for @rpReadErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Could not read your sales on this phone.'**
  String get rpReadErrorBody;

  /// No description provided for @rpLastSynced.
  ///
  /// In en, this message translates to:
  /// **'Last synced {time}'**
  String rpLastSynced(Object time);

  /// No description provided for @rpWaitingUpload.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change waiting to upload} other{{count} changes waiting to upload}}'**
  String rpWaitingUpload(int count);

  /// No description provided for @rpLast7.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get rpLast7;

  /// No description provided for @rpLastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get rpLastMonth;

  /// No description provided for @rpFromOneSale.
  ///
  /// In en, this message translates to:
  /// **'From 1 sale · average {avg}'**
  String rpFromOneSale(String avg);

  /// No description provided for @caAddProducts.
  ///
  /// In en, this message translates to:
  /// **'Add products'**
  String get caAddProducts;

  /// No description provided for @caAddTo.
  ///
  /// In en, this message translates to:
  /// **'Add to {name}'**
  String caAddTo(String name);

  /// No description provided for @caNewProduct.
  ///
  /// In en, this message translates to:
  /// **'New product'**
  String get caNewProduct;

  /// No description provided for @caInCategory.
  ///
  /// In en, this message translates to:
  /// **'In {category}'**
  String caInCategory(String category);

  /// No description provided for @caNoCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get caNoCategory;

  /// No description provided for @caMoveHere.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Move 1 product here} other{Move {count} products here}}'**
  String caMoveHere(int count);

  /// No description provided for @caMoved.
  ///
  /// In en, this message translates to:
  /// **'Products moved'**
  String get caMoved;

  /// No description provided for @caNothingToAdd.
  ///
  /// In en, this message translates to:
  /// **'No other products'**
  String get caNothingToAdd;

  /// No description provided for @caEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No products yet'**
  String get caEmptyTitle;

  /// No description provided for @caEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Move products you already have, or make a new one.'**
  String get caEmptyBody;

  /// No description provided for @caAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get caAbout;

  /// No description provided for @caDeleteAsk.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String caDeleteAsk(String name);

  /// No description provided for @caDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{It has 1 product. Choose where it goes.} other{It has {count} products. Choose where they go.}}'**
  String caDeleteBody(int count);

  /// No description provided for @caMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move them to'**
  String get caMoveTo;

  /// No description provided for @caMoveDelete.
  ///
  /// In en, this message translates to:
  /// **'Move and delete'**
  String get caMoveDelete;

  /// No description provided for @caDeleteKeep.
  ///
  /// In en, this message translates to:
  /// **'Delete, keep them without a category'**
  String get caDeleteKeep;

  /// No description provided for @tmPhoneLocked.
  ///
  /// In en, this message translates to:
  /// **'The phone number is how they sign in. It cannot be changed: add a new member instead.'**
  String get tmPhoneLocked;

  /// No description provided for @tmNotSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Has not signed in yet'**
  String get tmNotSignedIn;

  /// No description provided for @tmNotSignedInBody.
  ///
  /// In en, this message translates to:
  /// **'Send them how to sign in.'**
  String get tmNotSignedInBody;

  /// No description provided for @tmSendSteps.
  ///
  /// In en, this message translates to:
  /// **'Send sign-in steps'**
  String get tmSendSteps;

  /// No description provided for @tmSignSteps.
  ///
  /// In en, this message translates to:
  /// **'Hello {name}, you are on the team at {shop}. Open the Amana app and sign in with {phone}. A code will be sent to this number.'**
  String tmSignSteps(String name, String shop, String phone);

  /// No description provided for @tmDeactivateFoot.
  ///
  /// In en, this message translates to:
  /// **'They are signed out and cannot sign in. Their sales stay in history.'**
  String get tmDeactivateFoot;

  /// No description provided for @tmAddFoot.
  ///
  /// In en, this message translates to:
  /// **'They sign in with a code sent to this phone. No password to set.'**
  String get tmAddFoot;

  /// No description provided for @tmAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} is added'**
  String tmAdded(String name);

  /// No description provided for @tmSendWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Send on WhatsApp'**
  String get tmSendWhatsApp;

  /// No description provided for @tlTitle.
  ///
  /// In en, this message translates to:
  /// **'Desktop tills'**
  String get tlTitle;

  /// No description provided for @tlCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 linked} other{{count} linked}}'**
  String tlCount(int count);

  /// No description provided for @tlLink.
  ///
  /// In en, this message translates to:
  /// **'Link a till'**
  String get tlLink;

  /// No description provided for @tlShiftOpen.
  ///
  /// In en, this message translates to:
  /// **'Shift open'**
  String get tlShiftOpen;

  /// No description provided for @tlSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced {ago}'**
  String tlSynced(String ago);

  /// No description provided for @tlNotSyncedDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Not synced for 1 day} other{Not synced for {count} days}}'**
  String tlNotSyncedDays(int count);

  /// No description provided for @tlNeverSynced.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get tlNeverSynced;

  /// No description provided for @tlAgoNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get tlAgoNow;

  /// No description provided for @tlAgoMin.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 min ago} other{{n} min ago}}'**
  String tlAgoMin(int n);

  /// No description provided for @tlAgoHour.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 h ago} other{{n} h ago}}'**
  String tlAgoHour(int n);

  /// No description provided for @tlSales24.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sale in 24 h} other{{count} sales in 24 h}}'**
  String tlSales24(int count);

  /// No description provided for @tlStep1.
  ///
  /// In en, this message translates to:
  /// **'Open Amana POS on the computer'**
  String get tlStep1;

  /// No description provided for @tlStep2.
  ///
  /// In en, this message translates to:
  /// **'Open “Link to dashboard” there'**
  String get tlStep2;

  /// No description provided for @tlStep3.
  ///
  /// In en, this message translates to:
  /// **'Press “Link a till” below and type the code into it'**
  String get tlStep3;

  /// No description provided for @tlSalesDay.
  ///
  /// In en, this message translates to:
  /// **'Sales, last 24 h'**
  String get tlSalesDay;

  /// No description provided for @tlLastSale.
  ///
  /// In en, this message translates to:
  /// **'Last sale'**
  String get tlLastSale;

  /// No description provided for @tlShift.
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get tlShift;

  /// No description provided for @tlOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get tlOpen;

  /// No description provided for @tlClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get tlClosed;

  /// No description provided for @tlLinkedBy.
  ///
  /// In en, this message translates to:
  /// **'Linked by'**
  String get tlLinkedBy;

  /// No description provided for @tlLinkedOn.
  ///
  /// In en, this message translates to:
  /// **'Linked on'**
  String get tlLinkedOn;

  /// No description provided for @tlVersion.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get tlVersion;

  /// No description provided for @tlRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get tlRename;

  /// No description provided for @tlRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove this till'**
  String get tlRemove;

  /// No description provided for @tlOwnerOnly.
  ///
  /// In en, this message translates to:
  /// **'Owner only.'**
  String get tlOwnerOnly;

  /// No description provided for @tlRemoveAsk.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String tlRemoveAsk(String name);

  /// No description provided for @tlRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Its next sync is refused and it is signed out. {last} Sales it has not sent yet may be lost. Sales already sent stay in your reports.'**
  String tlRemoveBody(String last);

  /// No description provided for @tlLastSynced.
  ///
  /// In en, this message translates to:
  /// **'It last synced {ago}.'**
  String tlLastSynced(String ago);

  /// No description provided for @tlRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove till'**
  String get tlRemoveConfirm;

  /// No description provided for @tlRemoved.
  ///
  /// In en, this message translates to:
  /// **'Till removed'**
  String get tlRemoved;

  /// No description provided for @tlRenamed.
  ///
  /// In en, this message translates to:
  /// **'Till renamed'**
  String get tlRenamed;

  /// No description provided for @tlFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change the till. Try again.'**
  String get tlFailed;

  /// No description provided for @tlLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the tills'**
  String get tlLoadError;

  /// No description provided for @tlOffline.
  ///
  /// In en, this message translates to:
  /// **'Linked tills need a connection. Connect and try again.'**
  String get tlOffline;

  /// No description provided for @tlCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Type this code on the computer'**
  String get tlCodeTitle;

  /// No description provided for @tlCodeSub.
  ///
  /// In en, this message translates to:
  /// **'In the “Link to dashboard” window, under the picture'**
  String get tlCodeSub;

  /// No description provided for @tlCodeTyped.
  ///
  /// In en, this message translates to:
  /// **'Code typed'**
  String get tlCodeTyped;

  /// No description provided for @tlConnected.
  ///
  /// In en, this message translates to:
  /// **'Computer connected'**
  String get tlConnected;

  /// No description provided for @tlNamedConnected.
  ///
  /// In en, this message translates to:
  /// **'{name} connected'**
  String tlNamedConnected(String name);

  /// No description provided for @tlFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish the setup on the computer'**
  String get tlFinish;

  /// No description provided for @tlStepLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked'**
  String get tlStepLinked;

  /// No description provided for @tlKeepOpen.
  ///
  /// In en, this message translates to:
  /// **'Keep this screen open'**
  String get tlKeepOpen;

  /// No description provided for @tlLinkedSub.
  ///
  /// In en, this message translates to:
  /// **'It now sells with your products and stock.'**
  String get tlLinkedSub;

  /// No description provided for @tlJustLinked.
  ///
  /// In en, this message translates to:
  /// **'Just linked'**
  String get tlJustLinked;

  /// No description provided for @caSearch.
  ///
  /// In en, this message translates to:
  /// **'Search products'**
  String get caSearch;

  /// No description provided for @nfUnreadCount.
  ///
  /// In en, this message translates to:
  /// **'{count} unread'**
  String nfUnreadCount(int count);

  /// No description provided for @nfOpenProduct.
  ///
  /// In en, this message translates to:
  /// **'Open product'**
  String get nfOpenProduct;

  /// No description provided for @nfReviewExpiring.
  ///
  /// In en, this message translates to:
  /// **'Review expiring items'**
  String get nfReviewExpiring;

  /// No description provided for @nfAllRead.
  ///
  /// In en, this message translates to:
  /// **'All read'**
  String get nfAllRead;

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'AmanaPOS'**
  String get appName;

  /// No description provided for @exitAppTitle.
  ///
  /// In en, this message translates to:
  /// **'Close AmanaPOS?'**
  String get exitAppTitle;

  /// No description provided for @fxPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Today’s {currency} rate'**
  String fxPromptTitle(String currency);

  /// No description provided for @fxLastYesterday.
  ///
  /// In en, this message translates to:
  /// **'Last confirmed yesterday at {rate}'**
  String fxLastYesterday(String rate);

  /// No description provided for @fxLastOn.
  ///
  /// In en, this message translates to:
  /// **'Last confirmed {date} at {rate}'**
  String fxLastOn(String date, String rate);

  /// No description provided for @fxLastNone.
  ///
  /// In en, this message translates to:
  /// **'No rate confirmed yet'**
  String get fxLastNone;

  /// No description provided for @fxPer.
  ///
  /// In en, this message translates to:
  /// **'1 {currencyLong} ='**
  String fxPer(String currencyLong);

  /// No description provided for @fxChangeUpYesterday.
  ///
  /// In en, this message translates to:
  /// **'{pct}% higher than yesterday'**
  String fxChangeUpYesterday(String pct);

  /// No description provided for @fxChangeDownYesterday.
  ///
  /// In en, this message translates to:
  /// **'{pct}% lower than yesterday'**
  String fxChangeDownYesterday(String pct);

  /// No description provided for @fxChangeUpLast.
  ///
  /// In en, this message translates to:
  /// **'{pct}% higher than the last rate'**
  String fxChangeUpLast(String pct);

  /// No description provided for @fxChangeDownLast.
  ///
  /// In en, this message translates to:
  /// **'{pct}% lower than the last rate'**
  String fxChangeDownLast(String pct);

  /// No description provided for @fxChangeSame.
  ///
  /// In en, this message translates to:
  /// **'Same as the last rate'**
  String get fxChangeSame;

  /// No description provided for @fxRateTooHigh.
  ///
  /// In en, this message translates to:
  /// **'That rate looks too high. Please check it.'**
  String get fxRateTooHigh;

  /// No description provided for @fxRateBad.
  ///
  /// In en, this message translates to:
  /// **'Enter a rate above 0.'**
  String get fxRateBad;

  /// No description provided for @fxWhatChanges.
  ///
  /// In en, this message translates to:
  /// **'What changes'**
  String get fxWhatChanges;

  /// No description provided for @fxProductsNewPrice.
  ///
  /// In en, this message translates to:
  /// **'Products with a new price'**
  String get fxProductsNewPrice;

  /// No description provided for @fxStockValue.
  ///
  /// In en, this message translates to:
  /// **'Stock cost value ({local})'**
  String fxStockValue(String local);

  /// No description provided for @fxLeaveOut.
  ///
  /// In en, this message translates to:
  /// **'Leave some out this time'**
  String get fxLeaveOut;

  /// No description provided for @fxNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get fxNone;

  /// No description provided for @fxLeftOut.
  ///
  /// In en, this message translates to:
  /// **'{count} left out'**
  String fxLeftOut(String count);

  /// No description provided for @fxApply.
  ///
  /// In en, this message translates to:
  /// **'Apply new prices'**
  String get fxApply;

  /// No description provided for @fxNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get fxNotNow;

  /// No description provided for @fxApplied.
  ///
  /// In en, this message translates to:
  /// **'Prices updated for {count} products'**
  String fxApplied(String count);

  /// No description provided for @fxLeaveOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave out'**
  String get fxLeaveOutTitle;

  /// No description provided for @fxDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get fxDone;

  /// No description provided for @fxDoneLeft.
  ///
  /// In en, this message translates to:
  /// **'Done · {count} left out'**
  String fxDoneLeft(String count);

  /// No description provided for @fxLeaveOutIntro.
  ///
  /// In en, this message translates to:
  /// **'These keep their current price this time only. Tomorrow they follow the rate again.'**
  String get fxLeaveOutIntro;

  /// No description provided for @fxTabCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get fxTabCategories;

  /// No description provided for @fxTabProducts.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get fxTabProducts;

  /// No description provided for @fxProductsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} products'**
  String fxProductsCount(String count);

  /// No description provided for @fxNeverFollows.
  ///
  /// In en, this message translates to:
  /// **'Never follows the rate (set in the category)'**
  String get fxNeverFollows;

  /// No description provided for @fxNewerTitle.
  ///
  /// In en, this message translates to:
  /// **'A newer rate was used'**
  String get fxNewerTitle;

  /// No description provided for @fxNewerBody.
  ///
  /// In en, this message translates to:
  /// **'Another device confirmed {rate} while this phone was offline. Your prices now follow {rate}.'**
  String fxNewerBody(String rate);

  /// No description provided for @fxRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Rate not saved'**
  String get fxRejectedTitle;

  /// No description provided for @fxRejNotEnabled.
  ///
  /// In en, this message translates to:
  /// **'Dollar pricing is turned off.'**
  String get fxRejNotEnabled;

  /// No description provided for @fxRejForbidden.
  ///
  /// In en, this message translates to:
  /// **'Only owners and managers can set the rate.'**
  String get fxRejForbidden;

  /// No description provided for @fxRejCurrency.
  ///
  /// In en, this message translates to:
  /// **'The pricing currency was changed.'**
  String get fxRejCurrency;

  /// No description provided for @fxRejInvalid.
  ///
  /// In en, this message translates to:
  /// **'That rate was not valid. Please check it and try again.'**
  String get fxRejInvalid;

  /// No description provided for @fxDismiss.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get fxDismiss;

  /// No description provided for @fxFollow.
  ///
  /// In en, this message translates to:
  /// **'Price follows the {currency}'**
  String fxFollow(String currency);

  /// No description provided for @fxFollowHelp.
  ///
  /// In en, this message translates to:
  /// **'Price moves when you confirm the daily rate'**
  String get fxFollowHelp;

  /// No description provided for @fxCostIn.
  ///
  /// In en, this message translates to:
  /// **'Cost in {currencyLongPlural}'**
  String fxCostIn(String currencyLongPlural);

  /// No description provided for @fxProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get fxProfit;

  /// No description provided for @fxProfitSetOn.
  ///
  /// In en, this message translates to:
  /// **'Profit {pct}% is set on this product.'**
  String fxProfitSetOn(String pct);

  /// No description provided for @fxProfitFromCategory.
  ///
  /// In en, this message translates to:
  /// **'Using {pct}% from the category “{name}”. Type a number here to use a different one for this product.'**
  String fxProfitFromCategory(String pct, String name);

  /// No description provided for @fxProfitFromShop.
  ///
  /// In en, this message translates to:
  /// **'Using {pct}% from the shop setting. Type a number here to use a different one for this product.'**
  String fxProfitFromShop(String pct);

  /// No description provided for @fxProfitSame.
  ///
  /// In en, this message translates to:
  /// **'Same as {name}'**
  String fxProfitSame(String name);

  /// No description provided for @fxProfitSameShop.
  ///
  /// In en, this message translates to:
  /// **'Same as shop'**
  String get fxProfitSameShop;

  /// No description provided for @fxSelling.
  ///
  /// In en, this message translates to:
  /// **'Selling price'**
  String get fxSelling;

  /// No description provided for @fxCostPriceLbl.
  ///
  /// In en, this message translates to:
  /// **'Cost price'**
  String get fxCostPriceLbl;

  /// No description provided for @fxCalc.
  ///
  /// In en, this message translates to:
  /// **'Worked out from today’s rate, {rate}. To type a price yourself, turn the switch off.'**
  String fxCalc(String rate);

  /// No description provided for @fxManual.
  ///
  /// In en, this message translates to:
  /// **'This price stays until you change it. It does not move with the {currency}.'**
  String fxManual(String currency);

  /// No description provided for @fxNoRate.
  ///
  /// In en, this message translates to:
  /// **'No {currency} rate has been confirmed yet. Confirm today’s rate and this price fills in.'**
  String fxNoRate(String currency);

  /// No description provided for @fxNoRateNew.
  ///
  /// In en, this message translates to:
  /// **'Confirm today’s rate first, then add a product that follows the {currency}.'**
  String fxNoRateNew(String currency);

  /// No description provided for @fxSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'{currencyTitle} pricing'**
  String fxSectionTitle(String currencyTitle, String currency);

  /// No description provided for @fxCatShopDefault.
  ///
  /// In en, this message translates to:
  /// **'Same as shop ({pct}%)'**
  String fxCatShopDefault(String pct);

  /// No description provided for @fxCatHelp.
  ///
  /// In en, this message translates to:
  /// **'Applies to every product here that follows the {currency}, unless the product has its own profit.'**
  String fxCatHelp(String currency);

  /// No description provided for @fxDontFollow.
  ///
  /// In en, this message translates to:
  /// **'Don’t follow the rate'**
  String get fxDontFollow;

  /// No description provided for @fxDontFollowHelp.
  ///
  /// In en, this message translates to:
  /// **'Products here keep the price you typed, whatever the {currency} does'**
  String fxDontFollowHelp(String currency);

  /// No description provided for @fxNotUsed.
  ///
  /// In en, this message translates to:
  /// **'Not used'**
  String get fxNotUsed;

  /// No description provided for @fxSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Price in {currencies}'**
  String fxSettingsTitle(String currencies);

  /// No description provided for @fxOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get fxOn;

  /// No description provided for @fxOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get fxOff;

  /// No description provided for @fxToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get fxToday;

  /// No description provided for @fxRateRow.
  ///
  /// In en, this message translates to:
  /// **'{currencyTitle} rate'**
  String fxRateRow(String currencyTitle, String currency);

  /// No description provided for @fxConfirmedBy.
  ///
  /// In en, this message translates to:
  /// **'Confirmed today {time} by {name}'**
  String fxConfirmedBy(String time, String name);

  /// No description provided for @fxConfirmedToday.
  ///
  /// In en, this message translates to:
  /// **'Confirmed today {time}'**
  String fxConfirmedToday(String time);

  /// No description provided for @fxConfirmedOn.
  ///
  /// In en, this message translates to:
  /// **'Confirmed {date}'**
  String fxConfirmedOn(String date);

  /// No description provided for @fxNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed yet'**
  String get fxNotConfirmed;

  /// No description provided for @fxHistory.
  ///
  /// In en, this message translates to:
  /// **'Rate history'**
  String get fxHistory;

  /// No description provided for @fxRules.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get fxRules;

  /// No description provided for @fxMoneyYouPriceIn.
  ///
  /// In en, this message translates to:
  /// **'Money you price in'**
  String get fxMoneyYouPriceIn;

  /// No description provided for @fxUsualProfit.
  ///
  /// In en, this message translates to:
  /// **'Usual profit'**
  String get fxUsualProfit;

  /// No description provided for @fxRoundTo.
  ///
  /// In en, this message translates to:
  /// **'Round to'**
  String get fxRoundTo;

  /// No description provided for @fxRounding.
  ///
  /// In en, this message translates to:
  /// **'Rounding'**
  String get fxRounding;

  /// No description provided for @fxNearest.
  ///
  /// In en, this message translates to:
  /// **'Nearest'**
  String get fxNearest;

  /// No description provided for @fxUp.
  ///
  /// In en, this message translates to:
  /// **'Up'**
  String get fxUp;

  /// No description provided for @fxOffNote.
  ///
  /// In en, this message translates to:
  /// **'Prices stay exactly as they are and you can type them again. If you turn this on later, nothing changes until you confirm the next rate.'**
  String get fxOffNote;

  /// No description provided for @fxChangeNote.
  ///
  /// In en, this message translates to:
  /// **'Changing profit or rounding reprices every product that follows the {currency}.'**
  String fxChangeNote(String currency);

  /// No description provided for @fxCouldNotSave.
  ///
  /// In en, this message translates to:
  /// **'Could not save'**
  String get fxCouldNotSave;

  /// No description provided for @fxPickCurrency.
  ///
  /// In en, this message translates to:
  /// **'Choose a currency'**
  String get fxPickCurrency;

  /// No description provided for @fxHistTitle.
  ///
  /// In en, this message translates to:
  /// **'Rate history'**
  String get fxHistTitle;

  /// No description provided for @fxStatusApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied'**
  String get fxStatusApplied;

  /// No description provided for @fxStatusReplaced.
  ///
  /// In en, this message translates to:
  /// **'Replaced by newer'**
  String get fxStatusReplaced;

  /// No description provided for @fxStatusNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Not saved'**
  String get fxStatusNotSaved;

  /// No description provided for @fxStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting to send'**
  String get fxStatusPending;

  /// No description provided for @fxHistProducts.
  ///
  /// In en, this message translates to:
  /// **'products'**
  String get fxHistProducts;

  /// No description provided for @fxFromPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get fxFromPhone;

  /// No description provided for @fxFromDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get fxFromDashboard;

  /// No description provided for @fxHistFoot.
  ///
  /// In en, this message translates to:
  /// **'Not saved: dollar pricing was off, or the person was not allowed to set the rate.'**
  String get fxHistFoot;

  /// No description provided for @fxHistEmpty.
  ///
  /// In en, this message translates to:
  /// **'No rates yet'**
  String get fxHistEmpty;

  /// No description provided for @fxHistToday.
  ///
  /// In en, this message translates to:
  /// **'Today {time}'**
  String fxHistToday(String time);

  /// No description provided for @fxHistYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday {time}'**
  String fxHistYesterday(String time);

  /// No description provided for @lsGroup.
  ///
  /// In en, this message translates to:
  /// **'Selling by weight'**
  String get lsGroup;

  /// No description provided for @lsSettingTitle.
  ///
  /// In en, this message translates to:
  /// **'Sell by weight and amount'**
  String get lsSettingTitle;

  /// No description provided for @lsSettingHint.
  ///
  /// In en, this message translates to:
  /// **'Products measured in kg can be sold by weight or for a set amount'**
  String get lsSettingHint;

  /// No description provided for @lsPackTitle.
  ///
  /// In en, this message translates to:
  /// **'Price from the sack'**
  String get lsPackTitle;

  /// No description provided for @lsPackSize.
  ///
  /// In en, this message translates to:
  /// **'Sack size'**
  String get lsPackSize;

  /// No description provided for @lsPackCost.
  ///
  /// In en, this message translates to:
  /// **'Sack cost'**
  String get lsPackCost;

  /// No description provided for @lsPackProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get lsPackProfit;

  /// No description provided for @lsPackFooter.
  ///
  /// In en, this message translates to:
  /// **'Fill in the sack size, what you paid and your profit. The price and cost per kg are set for you.'**
  String get lsPackFooter;

  /// No description provided for @lsExamples.
  ///
  /// In en, this message translates to:
  /// **'What it means'**
  String get lsExamples;

  /// No description provided for @lsExKg.
  ///
  /// In en, this message translates to:
  /// **'1 kg'**
  String get lsExKg;

  /// No description provided for @lsExHalfKg.
  ///
  /// In en, this message translates to:
  /// **'Half a kg'**
  String get lsExHalfKg;

  /// No description provided for @lsEx15g.
  ///
  /// In en, this message translates to:
  /// **'15 g'**
  String get lsEx15g;

  /// No description provided for @lsExBuys.
  ///
  /// In en, this message translates to:
  /// **'For {amount}'**
  String lsExBuys(String amount);

  /// No description provided for @lsExProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit per sack'**
  String get lsExProfit;

  /// No description provided for @lsUnitG.
  ///
  /// In en, this message translates to:
  /// **'g'**
  String get lsUnitG;

  /// No description provided for @lsUnitKg.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get lsUnitKg;

  /// No description provided for @lsByAmount.
  ///
  /// In en, this message translates to:
  /// **'By amount'**
  String get lsByAmount;

  /// No description provided for @lsByWeight.
  ///
  /// In en, this message translates to:
  /// **'By weight'**
  String get lsByWeight;

  /// No description provided for @lsPaidLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount the customer pays'**
  String get lsPaidLabel;

  /// No description provided for @lsWeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Weight the customer asks for'**
  String get lsWeightLabel;

  /// No description provided for @lsPutOnScale.
  ///
  /// In en, this message translates to:
  /// **'Put on the scale'**
  String get lsPutOnScale;

  /// No description provided for @lsAskCustomer.
  ///
  /// In en, this message translates to:
  /// **'Ask the customer for'**
  String get lsAskCustomer;

  /// No description provided for @lsPricePerKg.
  ///
  /// In en, this message translates to:
  /// **'Per kg {price}'**
  String lsPricePerKg(String price);

  /// No description provided for @lsAddToCart.
  ///
  /// In en, this message translates to:
  /// **'Add to cart'**
  String get lsAddToCart;

  /// No description provided for @lsAddToCartAmt.
  ///
  /// In en, this message translates to:
  /// **'Add to cart · {amount}'**
  String lsAddToCartAmt(String amount);

  /// No description provided for @lsUpdateAmt.
  ///
  /// In en, this message translates to:
  /// **'Update · {amount}'**
  String lsUpdateAmt(String amount);

  /// No description provided for @lsNoPrice.
  ///
  /// In en, this message translates to:
  /// **'Set a price per kg for this product first'**
  String get lsNoPrice;

  /// No description provided for @lsOnlyLeft.
  ///
  /// In en, this message translates to:
  /// **'Only {kg} left'**
  String lsOnlyLeft(String kg);

  /// No description provided for @lsChipQuarter.
  ///
  /// In en, this message translates to:
  /// **'Quarter kg'**
  String get lsChipQuarter;

  /// No description provided for @lsChipHalf.
  ///
  /// In en, this message translates to:
  /// **'Half kg'**
  String get lsChipHalf;

  /// No description provided for @lsChipKg.
  ///
  /// In en, this message translates to:
  /// **'1 kg'**
  String get lsChipKg;

  /// No description provided for @lsChip50.
  ///
  /// In en, this message translates to:
  /// **'50 g'**
  String get lsChip50;

  /// No description provided for @lsChip100.
  ///
  /// In en, this message translates to:
  /// **'100 g'**
  String get lsChip100;

  /// No description provided for @lsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get lsEdit;

  /// No description provided for @lsTapToEdit.
  ///
  /// In en, this message translates to:
  /// **'Tap to change'**
  String get lsTapToEdit;

  /// No description provided for @lsSoldByWeight.
  ///
  /// In en, this message translates to:
  /// **'Sold by weight'**
  String get lsSoldByWeight;

  /// No description provided for @lsSoldByWeightHint.
  ///
  /// In en, this message translates to:
  /// **'Price is per kg. Sell by weight or for a set amount.'**
  String get lsSoldByWeightHint;

  /// No description provided for @lsPriceKgLabel.
  ///
  /// In en, this message translates to:
  /// **'Price per kg'**
  String get lsPriceKgLabel;

  /// No description provided for @p3LookupFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check this category'**
  String get p3LookupFailedTitle;

  /// No description provided for @p3LookupFailedBody.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t read the products in \"{name}\", so nothing was deleted. Try again.'**
  String p3LookupFailedBody(String name);

  /// No description provided for @p3DiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get p3DiscardTitle;

  /// No description provided for @p3DiscardBody.
  ///
  /// In en, this message translates to:
  /// **'What you entered has not been saved.'**
  String get p3DiscardBody;

  /// No description provided for @p3ContinueEditing.
  ///
  /// In en, this message translates to:
  /// **'Continue editing'**
  String get p3ContinueEditing;

  /// No description provided for @p3DiscardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get p3DiscardChanges;

  /// No description provided for @p3MatchCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 matching product} other{{count} matching products}}'**
  String p3MatchCount(int count);

  /// No description provided for @p3InactiveCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 inactive product} other{{count} inactive products}}'**
  String p3InactiveCount(int count);

  /// No description provided for @p3NoMatchingProducts.
  ///
  /// In en, this message translates to:
  /// **'No matching products'**
  String get p3NoMatchingProducts;

  /// No description provided for @p3ClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get p3ClearFilters;

  /// No description provided for @p3MoveNotice.
  ///
  /// In en, this message translates to:
  /// **'A product belongs to one category. Selecting it here moves it out of its current one.'**
  String get p3MoveNotice;

  /// No description provided for @p3MoveFailed.
  ///
  /// In en, this message translates to:
  /// **'No product was moved. Try again.'**
  String get p3MoveFailed;

  /// No description provided for @p3CostAndProfit.
  ///
  /// In en, this message translates to:
  /// **'Cost and profit'**
  String get p3CostAndProfit;

  /// No description provided for @p3Cost.
  ///
  /// In en, this message translates to:
  /// **'Purchase cost'**
  String get p3Cost;

  /// No description provided for @p3ExpectedProfit.
  ///
  /// In en, this message translates to:
  /// **'Expected profit per unit'**
  String get p3ExpectedProfit;

  /// No description provided for @p3Margin.
  ///
  /// In en, this message translates to:
  /// **'Profit margin'**
  String get p3Margin;

  /// No description provided for @p3Markup.
  ///
  /// In en, this message translates to:
  /// **'Markup on cost'**
  String get p3Markup;

  /// No description provided for @p3BelowCost.
  ///
  /// In en, this message translates to:
  /// **'The selling price is below the cost.'**
  String get p3BelowCost;

  /// No description provided for @p3ProfitNote.
  ///
  /// In en, this message translates to:
  /// **'Estimated from today\'s prices. Real profit changes with discounts and with the cost at the time of sale.'**
  String get p3ProfitNote;

  /// No description provided for @p3FxRoundNearest.
  ///
  /// In en, this message translates to:
  /// **'The price is rounded to the nearest {step}.'**
  String p3FxRoundNearest(String step);

  /// No description provided for @p3FxRoundUp.
  ///
  /// In en, this message translates to:
  /// **'The price is rounded up to the next {step}.'**
  String p3FxRoundUp(String step);

  /// No description provided for @p3Pricing.
  ///
  /// In en, this message translates to:
  /// **'Pricing'**
  String get p3Pricing;

  /// No description provided for @p3PricingManual.
  ///
  /// In en, this message translates to:
  /// **'Typed by hand'**
  String get p3PricingManual;

  /// No description provided for @p3PricingLinked.
  ///
  /// In en, this message translates to:
  /// **'Follows the dollar'**
  String get p3PricingLinked;

  /// No description provided for @p3CostForeign.
  ///
  /// In en, this message translates to:
  /// **'Cost in dollars'**
  String get p3CostForeign;

  /// No description provided for @p3Products.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No products} =1{1 product} other{{count} products}}'**
  String p3Products(int count);

  /// No description provided for @p3Stock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get p3Stock;

  /// No description provided for @p3StockAll.
  ///
  /// In en, this message translates to:
  /// **'All stock levels'**
  String get p3StockAll;

  /// No description provided for @p3StockLow.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get p3StockLow;

  /// No description provided for @p3StockOut.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get p3StockOut;

  /// No description provided for @p3StockUntracked.
  ///
  /// In en, this message translates to:
  /// **'Not tracked'**
  String get p3StockUntracked;

  /// No description provided for @p3Sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get p3Sort;

  /// No description provided for @p3SortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get p3SortName;

  /// No description provided for @p3SortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get p3SortNewest;

  /// No description provided for @p3SortPriceLow.
  ///
  /// In en, this message translates to:
  /// **'Price: low to high'**
  String get p3SortPriceLow;

  /// No description provided for @p3SortPriceHigh.
  ///
  /// In en, this message translates to:
  /// **'Price: high to low'**
  String get p3SortPriceHigh;

  /// No description provided for @p3SortStockLow.
  ///
  /// In en, this message translates to:
  /// **'Lowest stock first'**
  String get p3SortStockLow;

  /// No description provided for @p3CategorySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search categories'**
  String get p3CategorySearchHint;

  /// No description provided for @p3NoMatchingCategories.
  ///
  /// In en, this message translates to:
  /// **'No matching categories'**
  String get p3NoMatchingCategories;

  /// No description provided for @p3NoMatchingCategoriesBody.
  ///
  /// In en, this message translates to:
  /// **'Try a different name.'**
  String get p3NoMatchingCategoriesBody;

  /// No description provided for @p3DeleteProductBody.
  ///
  /// In en, this message translates to:
  /// **'It disappears from Sell and your catalog. Past sales and receipts keep their records.'**
  String get p3DeleteProductBody;

  /// No description provided for @p3DeleteProductStock.
  ///
  /// In en, this message translates to:
  /// **'It still has {qty} in stock. That stock count is removed with it.'**
  String p3DeleteProductStock(String qty);

  /// No description provided for @p3PackCostPerKg.
  ///
  /// In en, this message translates to:
  /// **'Cost per kg'**
  String get p3PackCostPerKg;

  /// No description provided for @p3PackPricePerKg.
  ///
  /// In en, this message translates to:
  /// **'Price per kg'**
  String get p3PackPricePerKg;

  /// No description provided for @p3PackApplied.
  ///
  /// In en, this message translates to:
  /// **'These two values are copied into Cost price and Price below. Edit them there if you want a different figure.'**
  String get p3PackApplied;

  /// No description provided for @p3PackInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a sack size and a sack cost above zero to see the price per kg.'**
  String get p3PackInvalid;

  /// No description provided for @p3Categories.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No categories} =1{1 category} other{{count} categories}}'**
  String p3Categories(int count);

  /// No description provided for @p3ClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get p3ClearSearch;

  /// No description provided for @skNegative.
  ///
  /// In en, this message translates to:
  /// **'Negative stock'**
  String get skNegative;

  /// No description provided for @skBelowZero.
  ///
  /// In en, this message translates to:
  /// **'{n} below zero'**
  String skBelowZero(String n);

  /// No description provided for @skCheckBalance.
  ///
  /// In en, this message translates to:
  /// **'Check stock balance'**
  String get skCheckBalance;

  /// No description provided for @skNegativeWhy.
  ///
  /// In en, this message translates to:
  /// **'Sales may have gone through before stock was added, a delivery may be missing, or an earlier correction may be wrong. Count the shelf to fix the balance.'**
  String get skNegativeWhy;

  /// No description provided for @stNegativeChip.
  ///
  /// In en, this message translates to:
  /// **'Negative'**
  String get stNegativeChip;

  /// No description provided for @unitPcs.
  ///
  /// In en, this message translates to:
  /// **'pcs'**
  String get unitPcs;

  /// No description provided for @unitKg.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get unitKg;

  /// No description provided for @unitG.
  ///
  /// In en, this message translates to:
  /// **'g'**
  String get unitG;

  /// No description provided for @unitL.
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get unitL;

  /// No description provided for @unitMl.
  ///
  /// In en, this message translates to:
  /// **'ml'**
  String get unitMl;

  /// No description provided for @unitM.
  ///
  /// In en, this message translates to:
  /// **'m'**
  String get unitM;

  /// No description provided for @unitBox.
  ///
  /// In en, this message translates to:
  /// **'box'**
  String get unitBox;

  /// No description provided for @unitPack.
  ///
  /// In en, this message translates to:
  /// **'pack'**
  String get unitPack;

  /// No description provided for @unitDozen.
  ///
  /// In en, this message translates to:
  /// **'dozen'**
  String get unitDozen;

  /// No description provided for @usRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded stock'**
  String get usRecorded;

  /// No description provided for @usCountedQty.
  ///
  /// In en, this message translates to:
  /// **'Counted quantity'**
  String get usCountedQty;

  /// No description provided for @usCurrentQty.
  ///
  /// In en, this message translates to:
  /// **'Current quantity'**
  String get usCurrentQty;

  /// No description provided for @usNewQty.
  ///
  /// In en, this message translates to:
  /// **'New quantity'**
  String get usNewQty;

  /// No description provided for @usDifference.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get usDifference;

  /// No description provided for @usAdding.
  ///
  /// In en, this message translates to:
  /// **'Adding'**
  String get usAdding;

  /// No description provided for @usRemoving.
  ///
  /// In en, this message translates to:
  /// **'Removing'**
  String get usRemoving;

  /// No description provided for @usMoving.
  ///
  /// In en, this message translates to:
  /// **'Moving'**
  String get usMoving;

  /// No description provided for @usCountEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter the quantity you counted'**
  String get usCountEnter;

  /// No description provided for @usCountNegativeHint.
  ///
  /// In en, this message translates to:
  /// **'The recorded balance is below zero. Count what is on the shelf: your count replaces the recorded balance.'**
  String get usCountNegativeHint;

  /// No description provided for @usCountConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm this correction'**
  String get usCountConfirmTitle;

  /// No description provided for @usCountConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Recorded: {recorded}. Counted: {counted}. Stock will change by {diff} and become {counted}.'**
  String usCountConfirmBody(String recorded, String counted, String diff);

  /// No description provided for @usCountConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Apply correction'**
  String get usCountConfirmAction;

  /// No description provided for @scResumeTitle.
  ///
  /// In en, this message translates to:
  /// **'Resume your count?'**
  String get scResumeTitle;

  /// No description provided for @scResumeBody.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{You counted 1 product and left.} other{You counted {n} products and left.}} Your numbers are saved on this phone. Stock has not changed.'**
  String scResumeBody(int n);

  /// No description provided for @scResume.
  ///
  /// In en, this message translates to:
  /// **'Resume count'**
  String get scResume;

  /// No description provided for @scStartOver.
  ///
  /// In en, this message translates to:
  /// **'Start a new count'**
  String get scStartOver;

  /// No description provided for @scResumeSkipped.
  ///
  /// In en, this message translates to:
  /// **'{n} products were left out because they are no longer available.'**
  String scResumeSkipped(String n);

  /// No description provided for @scProgress.
  ///
  /// In en, this message translates to:
  /// **'{counted} of {total} counted'**
  String scProgress(String counted, String total);

  /// No description provided for @scProgressDiff.
  ///
  /// In en, this message translates to:
  /// **'{n} differ'**
  String scProgressDiff(String n);

  /// No description provided for @scProgressInvalid.
  ///
  /// In en, this message translates to:
  /// **'{n} need correcting'**
  String scProgressInvalid(String n);

  /// No description provided for @scStockMoved.
  ///
  /// In en, this message translates to:
  /// **'now {n}'**
  String scStockMoved(String n);

  /// No description provided for @scDraftSaved.
  ///
  /// In en, this message translates to:
  /// **'Count saved. Open Count again to resume it.'**
  String get scDraftSaved;

  /// No description provided for @scIncreasing.
  ///
  /// In en, this message translates to:
  /// **'Going up'**
  String get scIncreasing;

  /// No description provided for @scDecreasing.
  ///
  /// In en, this message translates to:
  /// **'Going down'**
  String get scDecreasing;

  /// No description provided for @scByUnit.
  ///
  /// In en, this message translates to:
  /// **'By unit'**
  String get scByUnit;

  /// No description provided for @skTrackedCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 product with tracked stock} other{{n} products with tracked stock}}'**
  String skTrackedCount(int n);

  /// No description provided for @skAttentionCount.
  ///
  /// In en, this message translates to:
  /// **'{n} need attention'**
  String skAttentionCount(int n);

  /// No description provided for @xrAlreadyGone.
  ///
  /// In en, this message translates to:
  /// **'This batch was already removed. Nothing was taken off.'**
  String get xrAlreadyGone;

  /// No description provided for @skNoNegative.
  ///
  /// In en, this message translates to:
  /// **'No negative balances'**
  String get skNoNegative;

  /// No description provided for @scDiscardSavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Throw away the saved count?'**
  String get scDiscardSavedTitle;

  /// No description provided for @scDiscardSavedBody.
  ///
  /// In en, this message translates to:
  /// **'The numbers you counted before will be deleted. Stock is not changed.'**
  String get scDiscardSavedBody;

  /// No description provided for @scMovedNote.
  ///
  /// In en, this message translates to:
  /// **'{n} products had stock move since you counted them. Only your difference is applied, so sales since then are kept.'**
  String scMovedNote(String n);

  /// No description provided for @dtWriteOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Write off debt'**
  String get dtWriteOffTitle;

  /// No description provided for @dtWriteOffWarn.
  ///
  /// In en, this message translates to:
  /// **'This reduces the customer\'s balance without receiving any money. No cash or Bankak is added.'**
  String get dtWriteOffWarn;

  /// No description provided for @dtWriteOffWhole.
  ///
  /// In en, this message translates to:
  /// **'Whole balance {amount}'**
  String dtWriteOffWhole(String amount);

  /// No description provided for @dtWriteOffReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get dtWriteOffReason;

  /// No description provided for @dtWriteOffReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Why is this debt being forgiven?'**
  String get dtWriteOffReasonHint;

  /// No description provided for @dtWriteOffReview.
  ///
  /// In en, this message translates to:
  /// **'Review write-off'**
  String get dtWriteOffReview;

  /// No description provided for @dtWriteOffConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Write off {amount}?'**
  String dtWriteOffConfirmTitle(String amount);

  /// No description provided for @dtWriteOffConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will owe {left} instead of {before}. No money is received. This cannot be undone.'**
  String dtWriteOffConfirmBody(String name, String left, String before);

  /// No description provided for @dtWriteOffConfirmBtn.
  ///
  /// In en, this message translates to:
  /// **'Yes, write off {amount}'**
  String dtWriteOffConfirmBtn(String amount);

  /// No description provided for @dtErrNote.
  ///
  /// In en, this message translates to:
  /// **'Write the reason for the write-off.'**
  String get dtErrNote;

  /// No description provided for @dtSheetOwes.
  ///
  /// In en, this message translates to:
  /// **'{name} owes {amount}'**
  String dtSheetOwes(String name, String amount);

  /// No description provided for @dtRemainsAfter.
  ///
  /// In en, this message translates to:
  /// **'Remaining after this: {amount}'**
  String dtRemainsAfter(String amount);

  /// No description provided for @dtMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid with'**
  String get dtMethodLabel;

  /// No description provided for @dtDoneReceivedFrom.
  ///
  /// In en, this message translates to:
  /// **'{amount} received from {name}. Remaining: {left}.'**
  String dtDoneReceivedFrom(String amount, String name, String left);

  /// No description provided for @dtDoneSettledFrom.
  ///
  /// In en, this message translates to:
  /// **'{amount} received from {name}. Fully settled.'**
  String dtDoneSettledFrom(String amount, String name);

  /// No description provided for @dtDoneWrittenOffFor.
  ///
  /// In en, this message translates to:
  /// **'{amount} written off for {name}. Remaining: {left}.'**
  String dtDoneWrittenOffFor(String amount, String name, String left);

  /// No description provided for @dtDoneWrittenOffAll.
  ///
  /// In en, this message translates to:
  /// **'{amount} written off for {name}. Nothing is owed now.'**
  String dtDoneWrittenOffAll(String amount, String name);

  /// No description provided for @dtBalanceChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the balance…'**
  String get dtBalanceChecking;

  /// No description provided for @dtBalanceFailed.
  ///
  /// In en, this message translates to:
  /// **'The balance could not be loaded. This does not mean nothing is owed.'**
  String get dtBalanceFailed;

  /// No description provided for @dtBalanceStale.
  ///
  /// In en, this message translates to:
  /// **'Showing the last verified balance. It could not be refreshed.'**
  String get dtBalanceStale;

  /// No description provided for @dtBalancePaused.
  ///
  /// In en, this message translates to:
  /// **'Payments and write-offs wait until the balance is verified.'**
  String get dtBalancePaused;

  /// No description provided for @dtSettled.
  ///
  /// In en, this message translates to:
  /// **'Fully settled'**
  String get dtSettled;

  /// No description provided for @dtStatement.
  ///
  /// In en, this message translates to:
  /// **'Account statement'**
  String get dtStatement;

  /// No description provided for @dtStmtSale.
  ///
  /// In en, this message translates to:
  /// **'Credit sale'**
  String get dtStmtSale;

  /// No description provided for @dtStmtPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment received · {method}'**
  String dtStmtPayment(String method);

  /// No description provided for @dtStmtWriteOff.
  ///
  /// In en, this message translates to:
  /// **'Debt written off (no money received)'**
  String get dtStmtWriteOff;

  /// No description provided for @dtStmtBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance after: {amount}'**
  String dtStmtBalance(String amount);

  /// No description provided for @dtStmtScope.
  ///
  /// In en, this message translates to:
  /// **'Built from the records on this phone. Entries from other devices appear after they sync.'**
  String get dtStmtScope;

  /// No description provided for @dtStmtAdds.
  ///
  /// In en, this message translates to:
  /// **'Added to debt'**
  String get dtStmtAdds;

  /// No description provided for @dtStmtReduces.
  ///
  /// In en, this message translates to:
  /// **'Reduced debt'**
  String get dtStmtReduces;

  /// No description provided for @dtWriteOffAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount to write off'**
  String get dtWriteOffAmount;

  /// No description provided for @dtAgeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get dtAgeAll;

  /// No description provided for @dtAgeUnder7.
  ///
  /// In en, this message translates to:
  /// **'Under 7 days'**
  String get dtAgeUnder7;

  /// No description provided for @dtAge7to30.
  ///
  /// In en, this message translates to:
  /// **'7–30 days'**
  String get dtAge7to30;

  /// No description provided for @dtAge31to60.
  ///
  /// In en, this message translates to:
  /// **'31–60 days'**
  String get dtAge31to60;

  /// No description provided for @dtAgeOver60.
  ///
  /// In en, this message translates to:
  /// **'Over 60 days'**
  String get dtAgeOver60;

  /// No description provided for @dtOldestFirst.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get dtOldestFirst;

  /// No description provided for @rtBlockedOnAccount.
  ///
  /// In en, this message translates to:
  /// **'This sale was sold on account. Returns for it are not available yet, because the customer\'s debt cannot be adjusted safely. Nothing was changed.'**
  String get rtBlockedOnAccount;

  /// No description provided for @rtBlockedMethod.
  ///
  /// In en, this message translates to:
  /// **'This sale\'s payment method cannot be refunded from the phone.'**
  String get rtBlockedMethod;

  /// No description provided for @rtBlockedParts.
  ///
  /// In en, this message translates to:
  /// **'This split sale has no saved payment breakdown, so where the money should go cannot be confirmed.'**
  String get rtBlockedParts;

  /// No description provided for @rtPickMethod.
  ///
  /// In en, this message translates to:
  /// **'Pay back through'**
  String get rtPickMethod;

  /// No description provided for @rtPickMethodHint.
  ///
  /// In en, this message translates to:
  /// **'The customer paid with more than one method. Choose which one gets the money back.'**
  String get rtPickMethodHint;

  /// No description provided for @rtMethodLeft.
  ///
  /// In en, this message translates to:
  /// **'{method} · up to {amount}'**
  String rtMethodLeft(String method, String amount);

  /// No description provided for @rtMethodOver.
  ///
  /// In en, this message translates to:
  /// **'This is more than {method} received. Choose another method or return fewer items.'**
  String rtMethodOver(String method);

  /// No description provided for @rtDamagedNote.
  ///
  /// In en, this message translates to:
  /// **'Damaged items are refunded but not put back into stock, so they are never sold again.'**
  String get rtDamagedNote;

  /// No description provided for @rtOneUnitHint.
  ///
  /// In en, this message translates to:
  /// **'Tap an item to return one unit. Change the number to return more.'**
  String get rtOneUnitHint;

  /// No description provided for @shPaymentBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Payment breakdown'**
  String get shPaymentBreakdown;

  /// No description provided for @shBreakdownMissing.
  ///
  /// In en, this message translates to:
  /// **'The payment breakdown was not saved for this sale.'**
  String get shBreakdownMissing;

  /// No description provided for @shCustomerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Customer details not available yet'**
  String get shCustomerUnavailable;

  /// No description provided for @shReceivedLabel.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get shReceivedLabel;

  /// No description provided for @shOnAccountPart.
  ///
  /// In en, this message translates to:
  /// **'On account (not paid)'**
  String get shOnAccountPart;

  /// No description provided for @shRefundVia.
  ///
  /// In en, this message translates to:
  /// **'Refunded via {method}'**
  String shRefundVia(String method);

  /// No description provided for @cnDebtPaid.
  ///
  /// In en, this message translates to:
  /// **'The customer has already paid money on account that this sale\'s credit covers. Cancelling it would leave their balance wrong, so it cannot be cancelled.'**
  String get cnDebtPaid;

  /// No description provided for @rpVsLastWeekSoFar.
  ///
  /// In en, this message translates to:
  /// **'vs the same point last week'**
  String get rpVsLastWeekSoFar;

  /// No description provided for @rpVsLastMonthSoFar.
  ///
  /// In en, this message translates to:
  /// **'vs the same point last month'**
  String get rpVsLastMonthSoFar;

  /// No description provided for @rpCategoryProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit {amount} (cost known for {pct}% of its sales)'**
  String rpCategoryProfit(Object amount, Object pct);

  /// No description provided for @rpCategoryPolicy.
  ///
  /// In en, this message translates to:
  /// **'Sales are grouped by each product\'s current category. If you moved a product, its older sales follow it.'**
  String get rpCategoryPolicy;

  /// No description provided for @rpReturnedTitle.
  ///
  /// In en, this message translates to:
  /// **'Most returned'**
  String get rpReturnedTitle;

  /// No description provided for @rpReturnedSub.
  ///
  /// In en, this message translates to:
  /// **'Products given back in this period, by quantity'**
  String get rpReturnedSub;

  /// No description provided for @rpReturnedValue.
  ///
  /// In en, this message translates to:
  /// **'{amount} refunded'**
  String rpReturnedValue(Object amount);

  /// No description provided for @rpReturnedUnknown.
  ///
  /// In en, this message translates to:
  /// **'Product no longer in the catalog'**
  String get rpReturnedUnknown;

  /// No description provided for @rpReturnsListTitle.
  ///
  /// In en, this message translates to:
  /// **'Returns in this period'**
  String get rpReturnsListTitle;

  /// No description provided for @rpReturnsListSub.
  ///
  /// In en, this message translates to:
  /// **'Listed by the day the return was given, not the day of the sale.'**
  String get rpReturnsListSub;

  /// No description provided for @rpReturnsListFailed.
  ///
  /// In en, this message translates to:
  /// **'The returns could not be read on this phone.'**
  String get rpReturnsListFailed;

  /// No description provided for @rpReturnOfSale.
  ///
  /// In en, this message translates to:
  /// **'Return on sale {no}'**
  String rpReturnOfSale(Object no);

  /// No description provided for @rpReturnOfSaleNoNumber.
  ///
  /// In en, this message translates to:
  /// **'Return'**
  String get rpReturnOfSaleNoNumber;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
