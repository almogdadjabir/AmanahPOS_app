// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navProducts => 'Products';

  @override
  String get navSell => 'Sell';

  @override
  String get navInventory => 'Stock';

  @override
  String get navReports => 'Reports';

  @override
  String get navSettings => 'Settings';

  @override
  String get navCashiers => 'Cashiers';

  @override
  String get navMore => 'More';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get close => 'Close';

  @override
  String get search => 'Search';

  @override
  String get confirm => 'Confirm';

  @override
  String get done => 'Done';

  @override
  String get add => 'Add';

  @override
  String get retry => 'Retry';

  @override
  String get signOut => 'Sign out';

  @override
  String get noData => 'No data found';

  @override
  String get settingsSectionManage => 'MANAGE';

  @override
  String get settingsSectionAccount => 'ACCOUNT & SECURITY';

  @override
  String get settingsSectionAppearance => 'APPEARANCE';

  @override
  String get settingsSectionSupport => 'SUPPORT';

  @override
  String get settingsCategories => 'Categories';

  @override
  String get settingsCategoriesSubtitle => 'Organize products';

  @override
  String get settingsCashiers => 'Cashiers';

  @override
  String get settingsCashiersSubtitle => 'Staff access & shifts';

  @override
  String get settingsCustomers => 'Customers';

  @override
  String get settingsCustomersSubtitle => 'Profiles & loyalty';

  @override
  String get settingsReturns => 'Returns';

  @override
  String get settingsReturnsSubtitle => 'Process customer item returns';

  @override
  String get settingsSalesHistory => 'Sales history';

  @override
  String get settingsSalesHistorySubtitle =>
      'Browse and search all transactions';

  @override
  String get settingsSectionDevices => 'DEVICES';

  @override
  String get settingsAddPrinter => 'Add Printer';

  @override
  String get settingsPrinterSubtitle => 'Bluetooth receipt printer';

  @override
  String get printerScreenTitle => 'Receipt printer';

  @override
  String get printerDefaultLabel => 'Default printer';

  @override
  String get printerStatusNotConnected => 'Not connected';

  @override
  String get printerStatusConnecting => 'Connecting...';

  @override
  String get printerStatusConnected => 'Connected';

  @override
  String get printerStatusConnectionFailed => 'Connection failed';

  @override
  String get printerStatusPrinting => 'Printing...';

  @override
  String get printerStatusPrintSuccess => 'Printed successfully';

  @override
  String get printerStatusPrintFailed => 'Print failed';

  @override
  String get printerConnect => 'Connect';

  @override
  String get printerDisconnect => 'Disconnect';

  @override
  String get printerTestPrint => 'Test print';

  @override
  String get printerForget => 'Remove printer';

  @override
  String get printerForgetConfirmTitle => 'Remove this printer?';

  @override
  String get printerForgetConfirmBody => 'You can add it again at any time.';

  @override
  String get printerAvailable => 'Available printers';

  @override
  String get printerScan => 'Scan for printers';

  @override
  String get printerScanning => 'Scanning...';

  @override
  String get printerNoDevicesFound => 'No printers found';

  @override
  String get printerScanHint =>
      'Make sure the printer is turned on. On Android and Windows, pair it first in the system Bluetooth settings.';

  @override
  String get printerSavedAsDefault => 'Saved as default printer';

  @override
  String get printerErrorBluetoothOff =>
      'Bluetooth is off. Turn it on and try again.';

  @override
  String get printerErrorPermissionDenied =>
      'Bluetooth permission denied. Allow Bluetooth access in app settings.';

  @override
  String get printerErrorConnectionFailed =>
      'Could not connect to the printer. Check that it is turned on and in range.';

  @override
  String get printerErrorPrintFailed =>
      'Printing failed. Check the printer and try again.';

  @override
  String get printerErrorNoPrinterSaved =>
      'No printer set up. Add a printer in Settings.';

  @override
  String get printerErrorScanFailed =>
      'Could not search for printers. Try again.';

  @override
  String get printerNetworkSection => 'Network printer (LAN/WiFi)';

  @override
  String get printerAddNetwork => 'Add network printer';

  @override
  String get printerIpAddress => 'IP address';

  @override
  String get printerPort => 'Port';

  @override
  String get printerNameOptional => 'Name (optional)';

  @override
  String get printerInvalidIp => 'Enter a valid IP address.';

  @override
  String get printerNetworkHint =>
      'For printers connected with a LAN cable or WiFi, like the SAM4s GIANT-100. To find the printer\'s IP address, hold the FEED button while turning the printer on - it prints a self-test page showing the IP.';

  @override
  String get printerBleLabel => 'Bluetooth LE';

  @override
  String get printerNetworkLabel => 'LAN/WiFi printer';

  @override
  String get printReceipt => 'Print receipt';

  @override
  String get printerSetUp => 'Set up printer';

  @override
  String get settingsProfile => 'Profile';

  @override
  String get settingsBankakPayments => 'Bankak Payments';

  @override
  String get settingsPassword => 'Password';

  @override
  String get settingsPasswordSubtitle => 'Change your account password';

  @override
  String get settingsWhatsappSupport => 'WhatsApp Support';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsSignOut => 'Sign out';

  @override
  String get currentLanguageName => 'English';

  @override
  String get languagePickerTitle => 'Language';

  @override
  String get languagePickerSubtitle => 'Choose your preferred language.';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageEnglishNative => 'English (EN)';

  @override
  String get languageArabic => 'Arabic';

  @override
  String get languageArabicNative => 'العربية (AR)';

  @override
  String get profileUpdatedSuccess => 'Updated successfully';

  @override
  String get profileUpdateFailed => 'Failed to update';

  @override
  String get passwordUpdatedSuccess => 'Password updated';

  @override
  String get passwordUpdateFailed => 'Failed to update password';

  @override
  String get logoutConfirmTitle => 'Sign out';

  @override
  String get logoutConfirmMessage => 'Are you sure you want to sign out?';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeSystem => 'System';

  @override
  String get settingsAnimations => 'Animations';

  @override
  String get settingsAnimationsAutoSubtitle => 'Off on low-memory devices';

  @override
  String get animationsAuto => 'Automatic';

  @override
  String get animationsAlwaysOn => 'Always on';

  @override
  String get animationsAlwaysOff => 'Always off';

  @override
  String get loginWelcomeTitle => 'Welcome back';

  @override
  String get loginSubtitle =>
      'Enter your mobile number to receive a 6-digit verification code.';

  @override
  String get loginMobileLabel => 'Mobile number';

  @override
  String get loginContinue => 'Continue';

  @override
  String get loginTermsPrefix => 'By continuing you agree to our ';

  @override
  String get loginTermsLink => 'Terms';

  @override
  String get loginTermsSeparator => ' & ';

  @override
  String get loginPrivacyLink => 'Privacy Policy';

  @override
  String get otpTitle => 'Verification code';

  @override
  String get otpSentPrefix => 'We sent a 6-digit code to\n';

  @override
  String get otpChange => 'Change';

  @override
  String get otpResendIn => 'Resend code in ';

  @override
  String get otpResendButton => 'Resend code';

  @override
  String get otpVerifyButton => 'Verify & continue';

  @override
  String get otpVerifiedButton => 'Verified';

  @override
  String get otpVerifiedSigningIn => 'Verified — signing you in…';

  @override
  String get themePickerTitle => 'Appearance';

  @override
  String get themePickerSubtitle => 'Choose how AmanaPOS looks on your device.';

  @override
  String get themeLightSubtitle => 'Clean bright interface. Always on.';

  @override
  String get themeDarkSubtitle => 'Easy on the eyes in low light.';

  @override
  String get themeSystemSubtitle =>
      'Follows your device setting automatically.';

  @override
  String get editProfileTitle => 'Edit Profile';

  @override
  String get editProfileSubtitle => 'Update your name and contact information.';

  @override
  String get fieldFullName => 'Full Name';

  @override
  String get fieldEmail => 'Email';

  @override
  String get saveProfile => 'Save Profile';

  @override
  String get setPasswordTitle => 'Set Password';

  @override
  String get setPasswordSubtitle =>
      'Use a strong password to protect your AmanaPOS account.';

  @override
  String get fieldNewPassword => 'New Password';

  @override
  String get fieldConfirmPassword => 'Confirm Password';

  @override
  String get updatePassword => 'Update Password';

  @override
  String get bankakAddTitle => 'Add Bankak Account';

  @override
  String get bankakChangeTitle => 'Change Bankak Account';

  @override
  String get bankakSheetSubtitle =>
      'Used when cashier selects Bankak as payment method in POS.';

  @override
  String get bankakInfoNote =>
      'AmanaPOS will record Bankak sales under this account for reporting. The customer still pays through the Bankak app.';

  @override
  String get bankakAccountNumber => 'Bankak Account Number';

  @override
  String get bankakSaveChanges => 'Save Changes';

  @override
  String get bankakAddAccount => 'Add Account';

  @override
  String get bankakRemove => 'Remove';

  @override
  String get bankakActive => 'Active';

  @override
  String get bankakNotSet => 'Not set';

  @override
  String get bankakUsedForLabel =>
      'Used for Bankak sales tracking and reports.';

  @override
  String get bankakPosNote =>
      'When cashier chooses Bankak in POS, AmanaPOS records the sale under this account.';

  @override
  String get bankakCardTitle => 'Bankak Payments';

  @override
  String get bankakChangeButton => 'Change Bankak Account';

  @override
  String get bankakAddButton => 'Add Bankak Account';

  @override
  String get bankakReadyTitle => 'Ready to accept Bankak sales';

  @override
  String get bankakReadySubtitle => 'Accept Bankak payments in POS';

  @override
  String get bankakAccountPrefix => 'Account ';

  @override
  String get bankakNoAccountAdded => 'No Bankak account added yet';

  @override
  String get bankakUpdateTitle => 'Update Bankak Account';

  @override
  String get posTodaySales => 'Today sales';

  @override
  String get posAllCategory => 'All';

  @override
  String get posCategoriesExpand => 'Show all categories';

  @override
  String get posCategoriesCollapse => 'Hide categories';

  @override
  String get posSearchHint => 'Search · SKU · Barcode';

  @override
  String get posBankakNotSetup =>
      'Bankak account is not set up. Go to Settings and add your account number first.';

  @override
  String get posCashierNotAssigned =>
      'You are not assigned to a shop. Contact your manager.';

  @override
  String get posCharge => 'Pay';

  @override
  String get posScanBarcode => 'Scan barcode';

  @override
  String get bankakConfirmNote =>
      'Confirm the transfer reached the account before completing the sale.';

  @override
  String get undo => 'Undo';

  @override
  String itemRemovedUndo(String name) {
    return '$name removed';
  }

  @override
  String get posNoShopFound => 'No shop found. Please refresh and try again.';

  @override
  String get posSaleCompleted => 'Sale completed successfully';

  @override
  String get posFailedSale => 'Failed to complete sale';

  @override
  String get posBankakRequired =>
      'Please add your Bankak account number in Settings.';

  @override
  String get posShopMismatch =>
      'You are not assigned to this shop. Contact your manager.';

  @override
  String get posAccountNeedsCustomer => 'A sale on account needs a customer.';

  @override
  String get posSplitMismatch =>
      'The split no longer matches the total. Edit it.';

  @override
  String posStockLimit(String count, String name) {
    return 'Only $count available for $name.';
  }

  @override
  String get posSavedOfflineNote =>
      'Sale saved offline. It will sync when you are back online.';

  @override
  String posAddedToCart(String name) {
    return '$name added to cart';
  }

  @override
  String posItemsUnavailable(String names) {
    return 'No longer available, removed from the cart: $names. It was merged, discarded or deleted. Review the cart and try again.';
  }

  @override
  String get productsManagement => 'Products Management';

  @override
  String get addProduct => 'Add Product';

  @override
  String get noProductsYet => 'No products yet';

  @override
  String get noProductsMessage =>
      'Add your first product to start building your catalog and begin selling.';

  @override
  String get productStatAll => 'Products';

  @override
  String get productStatActive => 'Active';

  @override
  String get productStatOutOfStock => 'Out';

  @override
  String get showList => 'Show list';

  @override
  String get showGrid => 'Show grid';

  @override
  String get newProduct => 'New Product';

  @override
  String get editProduct => 'Edit Product';

  @override
  String get addProductPhoto => 'Add product photo';

  @override
  String get tapToChangePhoto => 'Tap to change product image';

  @override
  String get fieldProductName => 'Product Name';

  @override
  String get fieldCategory => 'Category';

  @override
  String get fieldUnit => 'Unit';

  @override
  String get fieldDescription => 'Description';

  @override
  String get fieldPrice => 'Price';

  @override
  String get fieldCostPrice => 'Cost Price';

  @override
  String get fieldSku => 'SKU';

  @override
  String get fieldBarcode => 'Barcode';

  @override
  String get fieldMinStockLevel => 'Minimum Stock Level';

  @override
  String get fieldExpiryAlertDays => 'Expiry Alert (days)';

  @override
  String get saveChanges => 'Save Changes';

  @override
  String get stockByShop => 'Stock by Shop';

  @override
  String get productPhotoSubtitle => 'Tap to change product image';

  @override
  String get inventoryAlertsTitle => 'Inventory Alerts';

  @override
  String get inventoryAlertsSubtitle =>
      'Set when AmanaPOS should warn you about low stock or expiring batches.';

  @override
  String get inventoryAlertsExpiryHint =>
      'You will be notified when a product batch is within the set number of days from its expiry date.';

  @override
  String get fieldExpiryAlert => 'Expiry Alert';

  @override
  String get menuCatalogTitle => 'Menu Catalog';

  @override
  String get productCatalogTitle => 'Product Catalog';

  @override
  String get menuCatalogSubtitle =>
      'Manage menu items, prices, and categories.';

  @override
  String get productCatalogSubtitle =>
      'Manage items, prices, categories, and stock availability.';

  @override
  String get newCategory => 'New Category';

  @override
  String get editCategory => 'Edit Category';

  @override
  String get noCategoriesYet => 'No categories yet';

  @override
  String get fieldCategoryName => 'Category Name';

  @override
  String get createCategory => 'Create Category';

  @override
  String get catStatTotal => 'Total';

  @override
  String get catStatActive => 'Active';

  @override
  String get catStatInactive => 'Inactive';

  @override
  String get catStatSub => 'Sub';

  @override
  String get catAppBarProducts => 'Products';

  @override
  String get catAppBarSub => 'Sub';

  @override
  String get catAppBarStatus => 'Status';

  @override
  String get noCategory => 'No category';

  @override
  String get expiredBatchOne => '1 batch expired';

  @override
  String expiredBatchMany(int count) {
    return '$count batches expired';
  }

  @override
  String expiringSoonCount(Object count) {
    return '$count expiring soon';
  }

  @override
  String expiringSoonMany(Object count) {
    return '$count expiring soon';
  }

  @override
  String expiringSoonBatchMany(int count) {
    return '$count expiring soon';
  }

  @override
  String get price => 'Price';

  @override
  String get category => 'Category';

  @override
  String get stock => 'Stock';

  @override
  String get oneDay => '1 day';

  @override
  String manyDays(int count) {
    return '$count days';
  }

  @override
  String get productAddedSuccessfully => 'Product added successfully';

  @override
  String get productNameHint => 'Pepsi 330ml';

  @override
  String get productDescriptionHint => 'Product description';

  @override
  String get generalCategory => 'General';

  @override
  String get autoCreated => 'Auto-created';

  @override
  String get selectBranch => 'Select branch';

  @override
  String get businessWorkspace => 'Business workspace';

  @override
  String get productDeletedSuccessfully => 'Product deleted successfully';

  @override
  String get deleteProductTitle => 'Delete Product?';

  @override
  String deleteProductMessage(String name) {
    return 'Are you sure you want to delete \"$name\"? This action cannot be undone.';
  }

  @override
  String get thisProduct => 'this product';

  @override
  String get all => 'All';

  @override
  String get productCategoriesTitle => 'Product Categories';

  @override
  String get productCategoriesSubtitle =>
      'Group products into simple sections for faster checkout and cleaner inventory.';

  @override
  String get activeCategories => 'Active Categories';

  @override
  String get inactiveCategories => 'Inactive Categories';

  @override
  String get categoriesWithSubCategories => 'Categories With Sub Categories';

  @override
  String get addCategory => 'Add Category';

  @override
  String get productNameRequired => 'Product name is required';

  @override
  String get priceRequired => 'Price is required';

  @override
  String get enterValidPrice => 'Enter a valid price';

  @override
  String get invalidProduct => 'Invalid product';

  @override
  String get categoryMissing => 'Category is missing';

  @override
  String get productUpdatedSuccessfully => 'Product updated successfully';

  @override
  String get productPhoto => 'Product photo';

  @override
  String get tapToChangeProductImage => 'Tap to change product image';

  @override
  String get locked => 'Locked';

  @override
  String get allProducts => 'All Products';

  @override
  String get unknownCategory => 'Unknown Category';

  @override
  String get product => 'Product';

  @override
  String get noCategoriesYetMessage =>
      'Create your first category to organize products.';

  @override
  String get noActiveCategories => 'No active categories';

  @override
  String get noActiveCategoriesMessage => 'No categories are currently active.';

  @override
  String get noInactiveCategories => 'No inactive categories';

  @override
  String get noInactiveCategoriesMessage =>
      'All categories are currently active.';

  @override
  String get noSubCategoriesFound => 'No sub categories found';

  @override
  String get noSubCategoriesFoundMessage =>
      'No categories have sub categories yet.';

  @override
  String get noDescriptionAdded => 'No description added';

  @override
  String subCategoryCount(int count) {
    return '$count sub';
  }

  @override
  String get categoryCreatedSuccessfully => 'Category created successfully';

  @override
  String get categoryNameHint => 'Beverages';

  @override
  String get categoryDescriptionHint =>
      'Drinks, juices, water, and hot beverages';

  @override
  String get createProductGroup => 'Create product group';

  @override
  String get createProductGroupMessage =>
      'Use categories to organize products and speed up checkout.';

  @override
  String get categoryTipsMessage =>
      'Keep category names short and clear, like Snacks, Drinks, Groceries, or Meals.';

  @override
  String get categoryNameRequired => 'Category name is required';

  @override
  String get categoryUpdatedSuccessfully => 'Category updated successfully';

  @override
  String get invalidCategory => 'Invalid category';

  @override
  String get categoryDescriptionShortHint => 'Drinks and beverages';

  @override
  String get categoryDefaultDescription =>
      'Organize products under this category for faster POS usage.';

  @override
  String get categoryNoProductsMessage =>
      'This category is ready. Add the first product here so it appears directly under this category.';

  @override
  String get back => 'Back';

  @override
  String get off => 'Off';

  @override
  String get offline => 'Offline';

  @override
  String get moreActions => 'More actions';

  @override
  String productCountLabel(int count) {
    return '$count products';
  }

  @override
  String get categoryDeletedSuccessfully => 'Category deleted successfully';

  @override
  String get deleteCategoryTitle => 'Delete Category?';

  @override
  String deleteCategoryMessage(String name) {
    return '\"$name\" will be permanently deleted. This action cannot be undone.';
  }

  @override
  String get addCashier => 'Add Cashier';

  @override
  String get userStatTotal => 'Total';

  @override
  String get userStatActive => 'Active';

  @override
  String get userStatCashiers => 'Cashiers';

  @override
  String get userStatManagers => 'Managers';

  @override
  String get newUser => 'New User';

  @override
  String get editUser => 'Edit User';

  @override
  String get createStaffAccount => 'Create staff account';

  @override
  String get editStaffAccount => 'Edit staff account';

  @override
  String get fieldPhone => 'Phone';

  @override
  String get fieldRole => 'Role';

  @override
  String get fieldAssignedShop => 'Assigned Shop';

  @override
  String get createUser => 'Create User';

  @override
  String get userInfoTitle => 'Account Info';

  @override
  String get userInfoSubtitle => 'Basic cashier profile and access status.';

  @override
  String get userActivityTitle => 'Activity';

  @override
  String get userActivitySubtitle => 'Login and account creation details.';

  @override
  String get userDetailPhone => 'Phone';

  @override
  String get userDetailRole => 'Role';

  @override
  String get userDetailVerified => 'Verified';

  @override
  String get userDetailStatus => 'Status';

  @override
  String get userDetailLastLogin => 'Last login';

  @override
  String get userDetailJoined => 'Joined';

  @override
  String get deactivateUser => 'Deactivate User?';

  @override
  String get managerAccess => 'Manager access';

  @override
  String get shopRequired => 'Shop required';

  @override
  String get shopAssigned => 'Shop assigned';

  @override
  String get unassignedCashier => 'Unassigned cashier';

  @override
  String get addCustomer => 'Add Customer';

  @override
  String get customerStatTotal => 'Total';

  @override
  String get customerStatActive => 'Active';

  @override
  String get customerStatInactive => 'Inactive';

  @override
  String get customerStatCredit => 'Credit';

  @override
  String get customerStatPhone => 'Phone';

  @override
  String get fieldCustomerName => 'Customer Name';

  @override
  String get fieldAddress => 'Address';

  @override
  String get fieldNotes => 'Notes';

  @override
  String get fieldLoyaltyPoints => 'Loyalty Points';

  @override
  String get createCustomer => 'Create Customer';

  @override
  String get customerInactiveLabel => 'Inactive';

  @override
  String get customerSearchHint => 'Search customers, phone, email...';

  @override
  String get customerSalesPrefix => 'Sales';

  @override
  String get allUsers => 'All Users';

  @override
  String get activeUsers => 'Active Users';

  @override
  String get cashiers => 'Cashiers';

  @override
  String get managers => 'Managers';

  @override
  String get addUser => 'Add User';

  @override
  String get usersManagement => 'Users Management';

  @override
  String get usersManagementSubtitle =>
      'Manage staff accounts, roles, shop access, and POS permissions.';

  @override
  String get noUsersYet => 'No users yet';

  @override
  String get noUsersYetMessage =>
      'Add your first user so your team can start using the POS.';

  @override
  String get noActiveUsers => 'No active users';

  @override
  String get noActiveUsersMessage => 'No users are currently active.';

  @override
  String get noCashiersFound => 'No cashiers found';

  @override
  String get noCashiersFoundMessage =>
      'No cashier accounts are currently available.';

  @override
  String get noManagersFound => 'No managers found';

  @override
  String get noManagersFoundMessage =>
      'No manager accounts are currently available.';

  @override
  String get customers => 'Customers';

  @override
  String get customersSubtitle =>
      'Manage customer profiles, phone numbers, loyalty, and purchase history.';

  @override
  String get customerUpdatedSuccess => 'Customer updated successfully';

  @override
  String get customerUpdatedShort => 'Customer updated';

  @override
  String get customerCreated => 'Customer created';

  @override
  String get somethingWentWrong => 'Something went wrong';

  @override
  String get noPhone => 'No phone';

  @override
  String get customersNotFound => 'No customers found';

  @override
  String get customersEmptyAll => 'No customers yet';

  @override
  String get customersEmptyActive => 'No active customers';

  @override
  String get customersEmptyInactive => 'No inactive customers';

  @override
  String get customersEmptyCredit => 'No credit customers';

  @override
  String get customersEmptyPhone => 'No customers with phone';

  @override
  String get customersEmptyAllMsg =>
      'Add your first customer to track loyalty and purchases.';

  @override
  String get customersEmptyActiveMsg => 'No customers are currently active.';

  @override
  String get customersEmptyInactiveMsg => 'All customers are currently active.';

  @override
  String get customersEmptyCreditMsg =>
      'No customers currently have credit or purchase balance.';

  @override
  String get customersEmptyPhoneMsg => 'No customers have phone numbers yet.';

  @override
  String get customersNoMatchTitle => 'No customers found';

  @override
  String customersNoMatchMsg(String query) {
    return 'Nothing matches \"$query\".';
  }

  @override
  String get customersLoadFailed => 'Failed to load customers';

  @override
  String get editCustomer => 'Edit Customer';

  @override
  String get editCustomerSubtitle =>
      'Update customer details and loyalty points.';

  @override
  String get addCustomerSubtitle =>
      'Create a customer profile for sales and loyalty.';

  @override
  String get hintCustomerAddress => 'Customer address';

  @override
  String get hintCustomerNotes => 'Any customer notes';

  @override
  String get deleteCustomerTitle => 'Delete Customer?';

  @override
  String deleteCustomerConfirm(String name) {
    return 'Are you sure you want to delete \"$name\"?';
  }

  @override
  String get invalidCustomer => 'Invalid customer';

  @override
  String loyaltyPointsSuffix(int points) {
    return '$points points';
  }

  @override
  String get returnFindSale => 'Find a sale to return';

  @override
  String get returnFindSaleSubtitle => 'Enter a receipt number or amount above';

  @override
  String get returnSearchFailed => 'Search failed';

  @override
  String get returnNoSalesFound => 'No sales found';

  @override
  String get returnNoSalesSubtitle =>
      'Try a different receipt number or amount';

  @override
  String get returnAll => 'Return all';

  @override
  String get deselectAll => 'Deselect all';

  @override
  String get refCopied => 'Reference copied';

  @override
  String get shareReturnWhatsApp => 'Share return receipt via WhatsApp';

  @override
  String get salesHistoryTitle => 'Sales history';

  @override
  String get allSalesLoaded => 'All sales loaded';

  @override
  String get saleReceiptFailure => 'Failed to generate receipt PDF';

  @override
  String get returnItemsAction => 'Return items from this sale';

  @override
  String get salesCouldNotLoad => 'Could not load sales';

  @override
  String get saleComplete => 'Sale complete!';

  @override
  String get savedOffline => 'Saved offline';

  @override
  String get saleOfflineReceiptNote =>
      'Saved on this phone. A final receipt number is assigned once it syncs; you can share this temporary reference now.';

  @override
  String get tapToCopy => 'Tap to copy';

  @override
  String get totalPaid => 'Total paid';

  @override
  String get shareViaWhatsApp => 'Share via WhatsApp';

  @override
  String get shareVia => 'Share via...';

  @override
  String get newSale => 'New sale';

  @override
  String get receiptCopied => 'Receipt number copied';

  @override
  String get saleSearchHint => 'Search receipt, amount, payment...';

  @override
  String get amanaPosLabel => 'AMANAPOS';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get posStatusOffline => 'Offline';

  @override
  String get posStatusSyncIssue => 'Sync issue';

  @override
  String get posStatusPending => 'Pending';

  @override
  String get posStatusSyncing => 'Syncing';

  @override
  String get posStatusSynced => 'Synced';

  @override
  String get posStatusChecking => 'Checking…';

  @override
  String get clearLocalDataTitle => 'Clear local data?';

  @override
  String get localDataCleared => 'Local data cleared.';

  @override
  String get salesChipLabel => 'SALES';

  @override
  String get avgChipLabel => 'AVG';

  @override
  String viewPendingCount(int count) {
    return 'View $count pending';
  }

  @override
  String get loadingMore => 'Loading more';

  @override
  String get markAllRead => 'Mark all read';

  @override
  String get invExpiryExpired => 'Expired';

  @override
  String get invExpiryExpiringSoon => 'Expiring Soon';

  @override
  String get invHeroExport => 'Export';

  @override
  String get invHeroScan => 'Scan';

  @override
  String get invInventoryHealth => 'Inventory Health';

  @override
  String get invNeedsRestock => 'Needs Restock';

  @override
  String get invInboundThisMonth => 'Inbound This Month';

  @override
  String get invExpiringDays => 'Expiring ≤30 days';

  @override
  String get invQuickActionsTitle => 'Quick Actions';

  @override
  String get invReceive => 'Receive';

  @override
  String get invStockAction => 'Stock';

  @override
  String get invVendors => 'Vendors';

  @override
  String get invExpiry => 'Expiry';

  @override
  String get invHealthRingTitle => 'Health Ring';

  @override
  String get invHealthy => 'Healthy';

  @override
  String get invLow => 'Low';

  @override
  String get invOut => 'Out';

  @override
  String get invInboundVelocityTitle => 'Inbound Velocity';

  @override
  String get invExpiryTimelineTitle => 'Expiry Timeline';

  @override
  String get invRecentReceiptsTitle => 'Recent Receipts';

  @override
  String get invVendorBoardTitle => 'Vendor Board';

  @override
  String get invRestockQueueTitle => 'Restock Queue';

  @override
  String get invVendorSaved => 'Vendor saved';

  @override
  String get invVendorFailed => 'Failed to save vendor';

  @override
  String get invAddFirstVendor => 'Add your first vendor';

  @override
  String get invSelectVendor => 'Select vendor';

  @override
  String get invAddRow => 'Add Row';

  @override
  String get invMovementType => 'Movement Type';

  @override
  String get invFieldQuantity => 'Quantity';

  @override
  String get invFieldReference => 'Reference';

  @override
  String get invConfirmMovement => 'Confirm Movement';

  @override
  String get invFieldNewQuantity => 'New Quantity';

  @override
  String get invFieldNotes => 'Notes';

  @override
  String get invAdjustStock => 'Adjust Stock';

  @override
  String get invTransferTo => 'Transfer To';

  @override
  String get invQtyToTransfer => 'Quantity to Transfer';

  @override
  String get invTransferStock => 'Transfer Stock';

  @override
  String get invAddIn => 'Add In';

  @override
  String get invAdjust => 'Adjust';

  @override
  String get invTransfer => 'Transfer';

  @override
  String get invVendorDeactivate => 'Deactivate';

  @override
  String get bizManageLabel => 'MANAGE';

  @override
  String get bizQuickLinksLabel => 'QUICK LINKS';

  @override
  String get bizShopsTitle => 'Shops';

  @override
  String get live => 'LIVE';

  @override
  String get today => 'Today';

  @override
  String get bizActiveBranch => 'Active branch';

  @override
  String get bizActiveBranches => 'Active branches';

  @override
  String get bizProductsItem => 'Products item';

  @override
  String get bizProductsItems => 'Products items';

  @override
  String get bizUserSingular => 'User';

  @override
  String get bizUserPlural => 'Users';

  @override
  String get bizReportSubtitle => 'Browse and search all transactions';

  @override
  String get bizCreateMyBusiness => 'Create My Business';

  @override
  String get bizAddFirstShop => 'Add First Shop';

  @override
  String get bizFieldBusinessName => 'Business Name';

  @override
  String get bizFieldAddress => 'Address';

  @override
  String get bizFieldPhone => 'Phone';

  @override
  String get bizFieldEmail => 'Email';

  @override
  String get bizInfoTitle => 'Business Information';

  @override
  String get bizInfoSubtitle => 'Basic profile and contact details';

  @override
  String get bizDeactivateTitle => 'Deactivate Business?';

  @override
  String get bizFieldShopName => 'Shop Name';

  @override
  String get shopManagement => 'Shop Management';

  @override
  String get shopStatTotalShops => 'Total Shops';

  @override
  String get shopStatActive => 'Active';

  @override
  String get shopStatInactive => 'Inactive';

  @override
  String get bizStatusLabel => 'Status';

  @override
  String get bizAddressLabel => 'Address';

  @override
  String get bizPhoneLabel => 'Phone';

  @override
  String get bizEmailLabel => 'Email';

  @override
  String get bizShopsLabel => 'Shops';

  @override
  String get addShop => 'Add Shop';

  @override
  String get noShopsYet => 'No shops yet';

  @override
  String get firstShopMessage =>
      'Add your first shop location to start managing products, sales, and cashiers.';

  @override
  String get shop => 'Shop';

  @override
  String get active => 'Active';

  @override
  String get inactive => 'Inactive';

  @override
  String get newShop => 'New Shop';

  @override
  String get shopAddedSuccessfully => 'Shop added successfully';

  @override
  String get mainBranchHint => 'Main Branch';

  @override
  String get shopNameRequired => 'Shop name is required';

  @override
  String get nameMustBeAtLeast2Characters =>
      'Name must be at least 2 characters';

  @override
  String get optional => 'Optional';

  @override
  String get khartoumCentreHint => 'Khartoum Centre';

  @override
  String get enterValidPhoneNumber => 'Enter a valid phone number';

  @override
  String get editShop => 'Edit shop';

  @override
  String get status => 'Status';

  @override
  String get address => 'Address';

  @override
  String get phone => 'Phone';

  @override
  String get createStaffAccountMessage =>
      'Only cashier and manager accounts can be created here.';

  @override
  String get fullNameHint => 'Ali Hassan';

  @override
  String get fullNameRequired => 'Full name is required';

  @override
  String get invalidRoleSelected => 'Invalid role selected';

  @override
  String get assignCashierToShopRequired =>
      'Please assign this cashier to a shop.';

  @override
  String get userAddedSuccessfully => 'User added successfully';

  @override
  String autoAssignCashierToShop(String shopName) {
    return 'Will be assigned to $shopName automatically.';
  }

  @override
  String get selectShop => 'Select a shop';

  @override
  String get cashierShopRequiredMessage =>
      'Cashiers must be assigned to a shop to process sales.';

  @override
  String cashierAssignedToShop(String shopName) {
    return 'Cashier will be assigned to $shopName.';
  }

  @override
  String get thisShop => 'this shop';

  @override
  String get adminRoleHint =>
      'Full access — can manage everything including users and settings.';

  @override
  String get managerRoleHint =>
      'Can view reports, manage inventory and orders.';

  @override
  String get cashierRoleHint =>
      'Can process sales and manage the POS terminal.';

  @override
  String get editStaffAccountMessage =>
      'Only cashier and manager roles can be assigned from here.';

  @override
  String get adminRoleCannotBeAssigned =>
      'Admin role cannot be assigned from the app';

  @override
  String get invalidUserSelected => 'Invalid user selected';

  @override
  String get userUpdatedSuccessfully => 'User updated successfully';

  @override
  String get nameRequired => 'Name is required';

  @override
  String get unassigned => 'Unassigned';

  @override
  String get unassignedCashierMessage =>
      'This cashier is not assigned to any shop and cannot process sales.';

  @override
  String cashierAssignedToShopDetailed(String shopName) {
    return 'Assigned to $shopName. Cashier can process sales at this shop.';
  }

  @override
  String get managerAccessMessage =>
      'Managers are not assigned to a single shop. They can manage business operations based on their permissions.';

  @override
  String get userDeactivatedSuccessfully => 'User deactivated successfully';

  @override
  String deactivateUserMessage(String name) {
    return '\"$name\" will lose access immediately. You can reactivate them later.';
  }

  @override
  String get invalidUserId => 'Invalid user ID';

  @override
  String get thisUser => 'this user';

  @override
  String get noCashiersYet => 'No cashiers yet';

  @override
  String get noCashiersYetDescription =>
      'Add your first cashier so your team can start processing sales from the POS.';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get never => 'Never';

  @override
  String get admin => 'Admin';

  @override
  String get manager => 'Manager';

  @override
  String get cashier => 'Cashier';

  @override
  String get deactivate => 'Deactivate';

  @override
  String get managerAccessHint =>
      'Can manage inventory, reports and operations';

  @override
  String get cashierAccessHint => 'Can process sales and use POS terminal';

  @override
  String get adminAccessHint => 'Can manage business settings and staff access';

  @override
  String get staffAccountHint => 'Staff account';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get total => 'Total';

  @override
  String get failedToLoadProducts => 'Failed to load products';

  @override
  String get noProductsFound => 'No products found';

  @override
  String nothingMatchesQuery(String query) {
    return 'Nothing matches \"$query\".';
  }

  @override
  String get tryAnotherCategoryOrAddProducts =>
      'Try another category or add products first.';

  @override
  String get payment => 'Payment';

  @override
  String get method => 'Method';

  @override
  String get bankak => 'Bankak';

  @override
  String get bankTransfer => 'Bank transfer';

  @override
  String get cash => 'Cash';

  @override
  String get payNow => 'Pay now';

  @override
  String bankakReadyAccount(String account) {
    return 'Bankak ready · Account $account';
  }

  @override
  String get bankakAccountSetupBanner =>
      'Bankak account is not set up. Tap to open settings.';

  @override
  String get bankakAccountNotSetUpMessage =>
      'Bankak account is not set up. Go to Settings and add your account number first.';

  @override
  String get cashierNotAssignedToShopMessage =>
      'You are not assigned to a shop. Contact your manager.';

  @override
  String get noShopFoundRefreshMessage =>
      'No shop found. Please refresh and try again.';

  @override
  String get clearCartQuestion => 'Clear cart?';

  @override
  String get clearCartDescription =>
      'This will remove all items from the current sale.';

  @override
  String get clear => 'Clear';

  @override
  String get reviewSale => 'Review sale';

  @override
  String get review => 'Review';

  @override
  String get reviewCart => 'Review cart';

  @override
  String get cart => 'Cart';

  @override
  String get completeSale => 'Complete sale';

  @override
  String completeSaleAmount(String amount) {
    return 'Complete sale · $amount';
  }

  @override
  String get ctReceived => 'Amount received';

  @override
  String get ctChange => 'Change for customer';

  @override
  String get ctRemaining => 'Amount remaining';

  @override
  String get ctExact => 'Exact';

  @override
  String get ctPlaceholder => 'Amount';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: '0 items',
    );
    return '$_temp0';
  }

  @override
  String get remove => 'Remove';

  @override
  String eachPrice(String price) {
    return '$price each';
  }

  @override
  String get failedToLoadSales => 'Failed to load sales';

  @override
  String get searchReceiptAmountPaymentHint =>
      'Search receipt, amount, payment...';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get completed => 'Completed';

  @override
  String get returned => 'Returned';

  @override
  String get pending => 'Pending';

  @override
  String get allLoaded => 'All loaded';

  @override
  String get todaysSales => 'Today\'s';

  @override
  String get noMatchingSales => 'No matching sales';

  @override
  String get tryDifferentSearchTerm => 'Try a different search term';

  @override
  String get noSalesToday => 'No sales today';

  @override
  String get salesMadeTodayWillAppearHere =>
      'Sales made today will appear here';

  @override
  String get noPendingSales => 'No pending sales';

  @override
  String get allOfflineSalesSynced => 'All offline sales have been synced';

  @override
  String get noCompletedSales => 'No completed sales';

  @override
  String get noReturnedSales => 'No returned sales';

  @override
  String get noSalesYet => 'No sales yet';

  @override
  String get matchingSalesWillAppearHere => 'Matching sales will appear here';

  @override
  String get salesWillAppearHere =>
      'Sales will appear here once you complete your first checkout';

  @override
  String get card => 'Card';

  @override
  String get partiallyReturned => 'Partially returned';

  @override
  String get cancelled => 'Cancelled';

  @override
  String get failed => 'Failed';

  @override
  String get unknown => 'Unknown';

  @override
  String todayWithTime(String time) {
    return 'Today $time';
  }

  @override
  String yesterdayWithTime(String time) {
    return 'Yesterday $time';
  }

  @override
  String get yesterday => 'Yesterday';

  @override
  String get allLoadedSales => 'All loaded sales';

  @override
  String get todaysSalesCount => 'Today\'s sales';

  @override
  String get completedSalesCount => 'Completed sales';

  @override
  String get returnedSalesCount => 'Returned sales';

  @override
  String get pendingSalesCount => 'Pending sales';

  @override
  String get allLoadedRevenue => 'All loaded revenue';

  @override
  String get todaysRevenue => 'Today\'s revenue';

  @override
  String get completedRevenue => 'Completed revenue';

  @override
  String get returnedRevenue => 'Returned revenue';

  @override
  String get pendingRevenue => 'Pending revenue';

  @override
  String get receiptNumberLabel => 'RECEIPT NUMBER';

  @override
  String get temporaryReferenceLabel => 'TEMPORARY REFERENCE';

  @override
  String get salePendingSyncDescription =>
      'This sale is pending sync. Returns and final receipt number are only available after the sale syncs to the server.';

  @override
  String get saleAlreadyRefunded => 'This sale has already been refunded.';

  @override
  String get preparingReceipt => 'Preparing receipt...';

  @override
  String get shareReceiptPdf => 'Share receipt PDF';

  @override
  String get receiptPdfShareHint =>
      'The receipt will be shared as a PDF file. Choose WhatsApp from the share options.';

  @override
  String get noItemDetailsAvailable => 'No item details available';

  @override
  String get wallet => 'Wallet';

  @override
  String get receipt => 'Receipt';

  @override
  String get amanaReceipt => 'AmanaPOS Receipt';

  @override
  String get salesReceipt => 'Sales Receipt';

  @override
  String get date => 'Date';

  @override
  String get item => 'Item';

  @override
  String get qty => 'Qty';

  @override
  String get amount => 'Amount';

  @override
  String get offlineSalePdfWarning =>
      'Offline sale - final server confirmation may still be pending.';

  @override
  String get thankYouForPurchase => 'Thank you for your purchase.';

  @override
  String get poweredByAmanaPOS => 'Powered by AmanaPOS';

  @override
  String get processReturn => 'Process return';

  @override
  String get returnSearchHint => 'Receipt number, amount...';

  @override
  String get returnSearchHelper => 'Receipt number, amount, or customer name';

  @override
  String get pleaseTryAgain => 'Please try again';

  @override
  String get returnPendingSyncCannotReturn =>
      'Pending sync — cannot return yet';

  @override
  String returnAlreadyProcessed(String status) {
    return 'Already $status';
  }

  @override
  String get originalSale => 'Original sale';

  @override
  String get tapItemsToSelect => 'Tap items to select';

  @override
  String get refundTotal => 'Refund total';

  @override
  String get items => 'items';

  @override
  String get selectItemsToReturn => 'Select items to return';

  @override
  String itemsSelected(Object selectedCount, Object totalCount) {
    return '$selectedCount of $totalCount items selected';
  }

  @override
  String get sold => 'sold';

  @override
  String get returnProcessed => 'Return processed!';

  @override
  String get stockRestored => 'Stock restored';

  @override
  String get receiptReady => 'Receipt ready to share';

  @override
  String get returnReference => 'Return reference';

  @override
  String get noReturnedItems => 'No returned items found';

  @override
  String get totalRefunded => 'Total refunded';

  @override
  String get returnReceipt => 'Return receipt';

  @override
  String get ref => 'Ref';

  @override
  String get refund => 'Refund';

  @override
  String get original => 'Original';

  @override
  String get cashRefund => 'Cash refund';

  @override
  String get settingsSynced => 'SYNCED';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonActive => 'Active';

  @override
  String get commonSetup => 'Setup';

  @override
  String get commonChange => 'Change';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get settingsBankakNotConfigured =>
      'Not configured — add Bankak to accept sales';

  @override
  String settingsBankakReady(String account) {
    return 'Account $account · ready for POS sales';
  }

  @override
  String get settingsProfileSubtitleFallback =>
      'Name, email and contact details';

  @override
  String get settingsSignOutTitle => 'Sign out?';

  @override
  String get settingsSignOutMessage =>
      'Make sure all your sales are synced before signing out. Offline sales that have not synced will be lost.';

  @override
  String get noBusinessesYet => 'No businesses yet';

  @override
  String get createFirstBusinessToGetStarted =>
      'Create your first business to get started.';

  @override
  String get addBusiness => 'Add Business';

  @override
  String get noStockEntriesYet => 'No stock entries yet';

  @override
  String get addStockToStartTracking =>
      'Add stock for your products to start tracking inventory.';

  @override
  String get noHealthyStockItems => 'No healthy stock items';

  @override
  String get noProductsInHealthyStockState =>
      'No products are currently in a healthy stock state.';

  @override
  String get noLowStockItems => 'No low stock items';

  @override
  String get noProductsLowOnStock =>
      'Everything looks good. No products are currently low on stock.';

  @override
  String get noOutOfStockItems => 'No out of stock items';

  @override
  String get noProductsOutOfStock =>
      'Great. No products are currently out of stock.';

  @override
  String get addStock => 'Add Stock';

  @override
  String get noNotificationsYet => 'No notifications yet';

  @override
  String get allCaughtUpNewNotificationsWillAppearHere =>
      'You\'re all caught up. New notifications will appear here.';

  @override
  String get salesViewTransactions => 'Transactions';

  @override
  String get salesViewReports => 'Reports & Statistics';

  @override
  String get customer => 'Customer';

  @override
  String get avgSale => 'Avg sale';

  @override
  String get refunds => 'Refunds';

  @override
  String get reportsComingSoon => 'Reports & Statistics are coming soon.';

  @override
  String get reportsRevenue => 'Revenue';

  @override
  String get reportsGross => 'Gross';

  @override
  String get reportsNet => 'Net';

  @override
  String get revenueAndSalesTrend => 'Revenue & Sales Trend';

  @override
  String get paymentMethodsTitle => 'Payment Methods';

  @override
  String get peakHoursTitle => 'Peak Hours';

  @override
  String get topProductsTitle => 'Top Products';

  @override
  String get topCategoriesTitle => 'Top Categories';

  @override
  String get dayOfWeekTitle => 'Day of Week';

  @override
  String get selectDateRange => 'Select date range';

  @override
  String get reportsNoSalesInRange => 'No sales in this period.';

  @override
  String get reportsLoadError => 'Failed to load report.';

  @override
  String get reportsRefresh => 'Refresh report';

  @override
  String get thisWeek => 'This Week';

  @override
  String get thisMonth => 'This Month';

  @override
  String get reportsNetSales => 'Net Sales';

  @override
  String get reportsSalesCount => 'Transactions';

  @override
  String get searchSalesHistoryHint => 'Search by receipt or customer';

  @override
  String get taxLabel => 'Tax';

  @override
  String taxWithRate(String taxName, String taxRate) {
    return 'Tax ($taxName $taxRate%)';
  }

  @override
  String taxWithRatePercent(String taxRate) {
    return 'Tax ($taxRate%)';
  }

  @override
  String totalInclTax(String taxName, String taxRate) {
    return 'Total (incl. $taxName $taxRate%)';
  }

  @override
  String get taxIncluded => 'Tax included';

  @override
  String get taxCollected => 'Tax Collected';

  @override
  String get taxDisabled => 'Tax disabled';

  @override
  String get pricesIncludeTax => 'Prices include tax';

  @override
  String get pricesExcludeTax => 'Prices exclude tax';

  @override
  String posRowInStock(String count) {
    return '$count in stock';
  }

  @override
  String posRowLowStock(String count) {
    return 'Low stock · $count';
  }

  @override
  String get posRowOutOfStock => 'Out of stock';

  @override
  String get cashReceived => 'Cash received';

  @override
  String get exactAmount => 'Exact';

  @override
  String get changeDue => 'Change due';

  @override
  String get posKeypad => 'Quick sale';

  @override
  String get posItems => 'Products';

  @override
  String get posCustomAmount => 'Custom amount';

  @override
  String get posEnterAmount => 'Enter an amount';

  @override
  String get posAddToTicket => 'Add to ticket';

  @override
  String get posAddedToTicket => 'Added to ticket';

  @override
  String get posAddNote => 'Add a note';

  @override
  String get posNoteHint => 'What is it for?';

  @override
  String get signInTitle => 'Sign in';

  @override
  String get signInSubtitle =>
      'Enter your phone number to receive a verification code.';

  @override
  String get signInWrongCountry =>
      'This number belongs to another country. Choose the right country above.';

  @override
  String get signInInvalidNumber =>
      'Enter a valid mobile number, for example 912 345 678.';

  @override
  String get signInNeedAccess =>
      'Need access or want to register? Contact AmanaPOS support.';

  @override
  String get countryTitle => 'Country';

  @override
  String get countrySudan => 'Sudan';

  @override
  String get countryUae => 'UAE';

  @override
  String get codeTitle => 'Enter code';

  @override
  String codeSentTo(String phone) {
    return 'We sent a 6-digit code to $phone.';
  }

  @override
  String get codeWrongNumber => 'Change number';

  @override
  String codeResendIn(String time) {
    return 'Resend code in $time';
  }

  @override
  String get codeVerifying => 'Verifying…';

  @override
  String get codeVerified => 'Verified';

  @override
  String get pinCreateTitle => 'Create a PIN code';

  @override
  String get pinCreateSubtitle =>
      'Choose 4 digits to open the app on this phone. This is not the SMS code.';

  @override
  String get pinConfirmTitle => 'Confirm your PIN';

  @override
  String get pinConfirmSubtitle => 'Enter the same 4 digits again.';

  @override
  String get pinEnterTitle => 'Enter your PIN';

  @override
  String pinWelcomeBack(String name) {
    return 'Welcome back, $name';
  }

  @override
  String get pinMismatch => 'PINs don\'t match. Start again.';

  @override
  String get pinWrong => 'Wrong PIN. Try again.';

  @override
  String get pinTaken => 'This PIN is already in use. Choose another.';

  @override
  String get pinUnavailable => 'Something went wrong. Try again.';

  @override
  String pinNotYou(String name) {
    return 'Not $name?';
  }

  @override
  String get pinUseDifferentAccount => 'Use a different account';

  @override
  String get pinForgot => 'Forgot your PIN?';

  @override
  String get pinLockedTitle => 'Too many attempts';

  @override
  String pinLockedSubtitle(String time) {
    return 'Try again in $time.';
  }

  @override
  String get pinCurrentTitle => 'Enter current PIN';

  @override
  String get pinCurrentSubtitle =>
      'Confirm it\'s you before changing your PIN.';

  @override
  String get pinNewTitle => 'New PIN';

  @override
  String get pinNewSubtitle => 'Choose a new 4-digit PIN.';

  @override
  String get pinConfirmNewTitle => 'Confirm new PIN';

  @override
  String get pinUpdated => 'PIN updated.';

  @override
  String get pinBiometricFace => 'Face ID';

  @override
  String get pinBiometricFingerprint => 'Fingerprint';

  @override
  String get pinBiometricGeneric => 'Biometrics';

  @override
  String get pinBiometricReason => 'Unlock AmanaPOS';

  @override
  String pinBiometricEnableTitle(String method) {
    return 'Use $method to unlock?';
  }

  @override
  String get pinBiometricEnableBody =>
      'Unlock AmanaPOS in a glance. Your PIN still works any time.';

  @override
  String pinBiometricEnable(String method) {
    return 'Turn on $method';
  }

  @override
  String get pinBiometricNotNow => 'Not now';

  @override
  String get menuLock => 'Lock';

  @override
  String get commonLoading => 'Loading';

  @override
  String get homeStatusLive => 'Live';

  @override
  String get homeStatusCached => 'Cached';

  @override
  String get homeStatusOffline => 'Offline sales included';

  @override
  String get homeGrossSales => 'Net sales';

  @override
  String get homeStatSales => 'Sales';

  @override
  String get homeStatAverage => 'Average';

  @override
  String get homeStatRefunds => 'Refunds';

  @override
  String get homePayments => 'Payments';

  @override
  String get homeTopSellers => 'Top sellers';

  @override
  String get homeManage => 'Manage';

  @override
  String homeSoldQty(String qty) {
    return '$qty sold';
  }

  @override
  String homeShopsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count branches',
      one: '1 branch',
    );
    return '$_temp0';
  }

  @override
  String homeProductsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String homeUsersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count users',
      one: '1 user',
    );
    return '$_temp0';
  }

  @override
  String get homeNoSalesTitle => 'No sales yet today';

  @override
  String get homeNoSalesBody =>
      'Your sales will appear here after your first sale.';

  @override
  String get homeStartSelling => 'Start selling';

  @override
  String get homePlanNone => 'No active subscription';

  @override
  String get homePlanContact => 'Contact support to activate your plan';

  @override
  String get homePlanFree => 'Free';

  @override
  String get homePlanPaid => 'Paid plan';

  @override
  String get homePlanInactive => 'Inactive';

  @override
  String get homePlanNoExpiry => 'No expiry';

  @override
  String get homePlanExpired => 'Expired';

  @override
  String homeChartSemantics(String hour) {
    return 'Sales by hour. Busiest hour: $hour.';
  }

  @override
  String homeBusinessTime(String zone) {
    return 'Times in business time ($zone)';
  }

  @override
  String homePlanEndsOn(String date) {
    return 'Ends $date';
  }

  @override
  String homePlanDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String homePlanLimits(String shops, String products, String users) {
    return 'Shops $shops · Products $products · Users $users';
  }

  @override
  String homePlanLimitsSingle(String products, String users) {
    return 'Products $products · Users $users';
  }

  @override
  String get homePlanUnlimited => 'Unlimited';

  @override
  String get homePayCard => 'Card';

  @override
  String get homePayBankTransfer => 'Bank transfer';

  @override
  String get homePayWallet => 'Mobile wallet';

  @override
  String get homePayLoyalty => 'Loyalty points';

  @override
  String get homePayCredit => 'Credit';

  @override
  String get homePaySplit => 'Split';

  @override
  String get homePayOther => 'Other';

  @override
  String homePlanPriceMonthly(String price) {
    return '$price a month';
  }

  @override
  String homePlanPriceYearly(String price) {
    return '$price a year';
  }

  @override
  String get homeReportsHint => 'All transactions';

  @override
  String get pcSearchHint => 'Search name, SKU or barcode';

  @override
  String pcCount(String count) {
    return '$count products';
  }

  @override
  String get pcChipCategory => 'Category';

  @override
  String pcInStock(String qty) {
    return '$qty in stock';
  }

  @override
  String pcLeft(String qty) {
    return '$qty left';
  }

  @override
  String get pcOutOfStock => 'Out of stock';

  @override
  String get pcSwipeStock => 'Stock';

  @override
  String get pcNoMatches => 'No matches';

  @override
  String get pcNoMatchesBody => 'Try another name, SKU or barcode.';

  @override
  String get pcErrorTitle => 'Could not load products';

  @override
  String get pcErrorBody => 'Check your connection and try again.';

  @override
  String get pcAllCategories => 'All categories';

  @override
  String get pcShowingSaved => 'Showing saved products';

  @override
  String pcDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get pcDeleteBody =>
      'This removes it from your catalog. Past sales keep their records.';

  @override
  String get pcDeleted => 'Product deleted';

  @override
  String get pcUpdateStock => 'Update stock';

  @override
  String get pcByShop => 'By shop';

  @override
  String get pcDetails => 'Details';

  @override
  String get pcUnitsShort => 'units';

  @override
  String get pcNoStockYet => 'No stock recorded yet';

  @override
  String get pcStockNotTracked => 'Stock is not tracked for this product';

  @override
  String get usAdd => 'Add';

  @override
  String get usRemove => 'Remove';

  @override
  String get usCount => 'Count';

  @override
  String get usMove => 'Move';

  @override
  String get usHintAdd => 'New stock arrived or was found.';

  @override
  String get usHintRemove => 'Damaged, lost or used up.';

  @override
  String get usHintCount =>
      'Type what you counted on the shelf. Stock is set to this number.';

  @override
  String get usHintMove => 'Send stock to another shop.';

  @override
  String get usFrom => 'From';

  @override
  String get usTo => 'To';

  @override
  String get usAfter => 'After';

  @override
  String get usExpiryDate => 'Expiry date';

  @override
  String get usNote => 'Note';

  @override
  String usSaveAdd(String qty) {
    return 'Add $qty';
  }

  @override
  String usSaveRemove(String qty) {
    return 'Remove $qty';
  }

  @override
  String usSaveCount(String qty) {
    return 'Set count to $qty';
  }

  @override
  String usSaveMove(String qty) {
    return 'Move $qty';
  }

  @override
  String get usSaved => 'Stock updated';

  @override
  String get usNotEnough => 'Not enough stock in this shop';

  @override
  String get usPickDifferentShop => 'Choose two different shops';

  @override
  String get usEnterQuantity => 'Enter a quantity';

  @override
  String get pfTrackStock => 'Track stock';

  @override
  String get pfTrackStockHint => 'Counts stock and warns when it runs low.';

  @override
  String get pfTrackStockOffHint =>
      'Quantity is not counted and sales are never blocked. Stored stock is kept.';

  @override
  String get pfStartingStock => 'Starting stock';

  @override
  String get pfMoreDetails => 'More details';

  @override
  String get pfFewerDetails => 'Fewer details';

  @override
  String get pfLowStockAlert => 'Low stock alert';

  @override
  String get pfExpiryAlert => 'Expiry alert';

  @override
  String pfExpiryDays(String days) {
    return '$days days before';
  }

  @override
  String get pfAddPhoto => 'Add photo';

  @override
  String get pfChangePhoto => 'Change photo';

  @override
  String get pfDeleteProduct => 'Delete product';

  @override
  String get pfCategoryNameHint => 'Category name';

  @override
  String get pfGeneralHint => 'Used when you pick nothing';

  @override
  String get pfEnterName => 'Enter a name';

  @override
  String get pfEnterPrice => 'Enter a price';

  @override
  String pfStockRowValue(String qty, String unit) {
    return '$qty $unit';
  }

  @override
  String get pfUnit => 'Unit';

  @override
  String get pfBarcode => 'Barcode';

  @override
  String get pfCostPrice => 'Cost price';

  @override
  String get pfSaving => 'Saving';

  @override
  String ctCountTitle(String count) {
    return '$count categories';
  }

  @override
  String get ctEmptyBody =>
      'Create a category to group products and find them faster.';

  @override
  String get ctDelete => 'Delete category';

  @override
  String get ctDeleteNote =>
      'Its products stay in your catalog without a category.';

  @override
  String ctInThis(String count) {
    return '$count products in this category';
  }

  @override
  String get ctNoProducts => 'No products in this category';

  @override
  String get ctNoProductsBody =>
      'Products you add here will show up in this category.';

  @override
  String get ctDescHint => 'What goes in this category';

  @override
  String get ctEnterName => 'Enter a category name';

  @override
  String get stReceive => 'Receive stock';

  @override
  String get stReceiveHint => 'Record a delivery';

  @override
  String get stAddStock => 'Add stock';

  @override
  String get stAttention => 'Needs attention';

  @override
  String get stExpiring => 'Expiring';

  @override
  String get stAllGood => 'Everything is in stock';

  @override
  String get stAllGoodBody =>
      'Low and out-of-stock products will show up here.';

  @override
  String get stVendors => 'Vendors';

  @override
  String get stReceipts => 'Receipts';

  @override
  String get stExpiryReport => 'Expiry report';

  @override
  String get stMore => 'More';

  @override
  String get fbCategoriesErrorTitle => 'Could not load categories';

  @override
  String get fbInvalidNumber => 'Enter a number, 0 or more';

  @override
  String get fbInvalidDays => 'Enter whole days, 1 or more';

  @override
  String get fbCategoriesTitle => 'Categories';

  @override
  String get pcAddProduct => 'Add product';

  @override
  String get pcEmptyBody => 'Add your first product to start selling it.';

  @override
  String get pfNewProduct => 'New product';

  @override
  String get pfEditProduct => 'Edit product';

  @override
  String get pfName => 'Name';

  @override
  String get pfNewCategory => 'New category';

  @override
  String get pfEditCategory => 'Edit category';

  @override
  String get sessionEndedSignInAgain =>
      'Your session ended. Sign in again to continue.';

  @override
  String get shUnit => 'SDG';

  @override
  String get shTitle => 'Sales history';

  @override
  String get shSearchHint => 'Search receipt, customer or phone';

  @override
  String shCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sales',
      one: '1 sale',
    );
    return '$_temp0';
  }

  @override
  String get shChipDate => 'Date';

  @override
  String get shDateAny => 'Any date';

  @override
  String get shDateToday => 'Today';

  @override
  String get shDateYesterday => 'Yesterday';

  @override
  String get shDateLast7 => 'Last 7 days';

  @override
  String get shDateMonth => 'This month';

  @override
  String get shDateCustom => 'Custom range';

  @override
  String get shChipPayment => 'Payment';

  @override
  String get shPayAll => 'All payments';

  @override
  String get shPayCash => 'Cash';

  @override
  String get shPayBankak => 'Bankak';

  @override
  String get shPayCard => 'Card';

  @override
  String get shChipStatus => 'Status';

  @override
  String get shStatusAll => 'All statuses';

  @override
  String get shStatusCompleted => 'Completed';

  @override
  String get shStatusPartial => 'Partly returned';

  @override
  String get shStatusReturned => 'Returned';

  @override
  String get shStatusCancelled => 'Cancelled';

  @override
  String get shChipUnsynced => 'Not synced';

  @override
  String get shPillNotSynced => 'Not synced';

  @override
  String get shPillSyncFailed => 'Sync failed';

  @override
  String get shPillReturned => 'Returned';

  @override
  String get shPillPartial => 'Partly returned';

  @override
  String shItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get shWalkIn => 'Walk-in';

  @override
  String get shSwipeReturn => 'Return';

  @override
  String get shSwipeReceipt => 'Receipt';

  @override
  String get shEmptyTitle => 'No sales found';

  @override
  String get shEmptyBody => 'Try another receipt number, customer or filter.';

  @override
  String get shClearFilters => 'Clear filters';

  @override
  String get shErrorTitle => 'Could not load sales';

  @override
  String get shErrorBody => 'Check your connection and try again.';

  @override
  String get shTryAgain => 'Try again';

  @override
  String shWhen(String day, String time) {
    return '$day · $time';
  }

  @override
  String get shReceipt => 'Receipt';

  @override
  String get shDate => 'Date';

  @override
  String get shCashier => 'Cashier';

  @override
  String get shShop => 'Shop';

  @override
  String get shCustomer => 'Customer';

  @override
  String get shPayment => 'Payment';

  @override
  String get shNote => 'Note';

  @override
  String shItemsHeader(int count) {
    return 'Items · $count';
  }

  @override
  String get shSubtotal => 'Subtotal';

  @override
  String get shDiscount => 'Discount';

  @override
  String shTaxIncluded(String rate) {
    return 'Includes tax $rate%';
  }

  @override
  String get shTax => 'Tax';

  @override
  String get shTotal => 'Total';

  @override
  String get shReturnedTotal => 'Returned';

  @override
  String get shRefundPending => 'Refund pending sync';

  @override
  String get shRefundRejected => 'Refund rejected';

  @override
  String get shDataDriftTitle => 'Some numbers may be off';

  @override
  String get shDataDriftBody =>
      'This phone\'s totals do not match the server. Tap Sync now; if it stays, contact support.';

  @override
  String get shNet => 'Net';

  @override
  String get shReturnsHeader => 'Returns';

  @override
  String get shReturnItems => 'Return items';

  @override
  String get shShareReceipt => 'Share receipt';

  @override
  String get shCopied => 'Copied';

  @override
  String shLineReturned(String qty) {
    return '$qty returned';
  }

  @override
  String get shBannerPending =>
      'Waiting to sync. You can return this sale after it syncs.';

  @override
  String shBannerFailed(String reason) {
    return 'Could not sync this sale: $reason';
  }

  @override
  String get shBannerFailedNoReason => 'Could not sync this sale.';

  @override
  String shBankakAccount(String last4) {
    return 'Bankak ••• $last4';
  }

  @override
  String get shReceiptFailed => 'Could not prepare the receipt. Try again.';

  @override
  String get rtTitle => 'Return items';

  @override
  String get rtSelectAll => 'Select all';

  @override
  String get rtClear => 'Clear';

  @override
  String get rtItemsToReturn => 'Items to return';

  @override
  String rtSold(String qty) {
    return 'Sold $qty';
  }

  @override
  String rtSoldReturned(String qty, String returned) {
    return 'Sold $qty · Returned $returned';
  }

  @override
  String get rtQuantity => 'Quantity to return';

  @override
  String rtUpTo(String qty) {
    return 'Up to $qty';
  }

  @override
  String get rtReason => 'Reason';

  @override
  String get rtOptional => 'Optional';

  @override
  String get rtPayBack => 'Pay back via';

  @override
  String get rtFooter =>
      'The refund is counted in your reports. The server restores stock once this syncs.';

  @override
  String rtRefundButton(String amount) {
    return 'Refund $amount';
  }

  @override
  String get rtPickItems => 'Select items to return';

  @override
  String rtConfirmTitle(String amount) {
    return 'Refund $amount?';
  }

  @override
  String rtConfirmBodyCash(String amount) {
    return 'Give the customer $amount in cash. Stock is restored once this syncs.';
  }

  @override
  String rtConfirmBodyOther(String amount, String method) {
    return 'This only records the refund. Return $amount to the customer by $method yourself. Stock is restored once this syncs.';
  }

  @override
  String get rtConfirmGo => 'Refund';

  @override
  String get rtDoneTitle => 'Return recorded';

  @override
  String get rtDoneBody =>
      'Return saved on this phone. Stock is restored once it syncs.';

  @override
  String get rtReference => 'Reference';

  @override
  String get rtShareWhatsApp => 'Share on WhatsApp';

  @override
  String get rtFailed => 'Could not record the return. Try again.';

  @override
  String get rtPickTitle => 'Return items';

  @override
  String get rtPickSubtitle => 'Find the sale to return from.';

  @override
  String get rtNotSynced => 'Not synced yet';

  @override
  String get rtAlreadyReturned => 'Already returned';

  @override
  String get rpTitle => 'Reports';

  @override
  String get rpToday => 'Today';

  @override
  String get rpYesterday => 'Yesterday';

  @override
  String get rpWeek => 'This week';

  @override
  String get rpMonth => 'This month';

  @override
  String get rpCustom => 'Custom';

  @override
  String get rpNetSales => 'Net sales';

  @override
  String rpFromSales(String count, String avg) {
    return 'From $count sales · average $avg';
  }

  @override
  String get rpGross => 'Gross';

  @override
  String get rpReturns => 'Returns';

  @override
  String get rpTax => 'Tax';

  @override
  String get rpTrendHour => 'Sales by hour';

  @override
  String get rpTrendDay => 'Sales by day';

  @override
  String get rpBusiest => 'Busiest';

  @override
  String get rpPayments => 'Payment methods';

  @override
  String get rpTopProducts => 'Top products';

  @override
  String get rpTopCategories => 'Top categories';

  @override
  String get rpPeakHours => 'Busiest hours';

  @override
  String get rpBusiestDays => 'Busiest days';

  @override
  String rpSold(String qty) {
    return '$qty sold';
  }

  @override
  String get rpFrom => 'From';

  @override
  String get rpTo => 'To';

  @override
  String get rpApply => 'Apply';

  @override
  String get rpCustomRange => 'Custom range';

  @override
  String get rpEmptyTitle => 'No sales in this period';

  @override
  String get rpEmptyBody => 'Pick another range to see your numbers.';

  @override
  String get rpErrorTitle => 'Could not load the report';

  @override
  String rpUpdated(String time) {
    return 'Updated $time';
  }

  @override
  String get rpOwnersOnly => 'Reports is for owners only.';

  @override
  String get homeSalesHistory => 'Sales history';

  @override
  String get homeSalesHint => 'Receipts and returns';

  @override
  String get homeReportsPerformance => 'Sales and performance';

  @override
  String get fmOptional => 'Optional';

  @override
  String get cuTitle => 'Customers';

  @override
  String cuCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count customers',
      one: '1 customer',
    );
    return '$_temp0';
  }

  @override
  String cuCountInactive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count customers · inactive',
      one: '1 customer · inactive',
    );
    return '$_temp0';
  }

  @override
  String get cuSearch => 'Search name or phone';

  @override
  String get cuChipActive => 'Active';

  @override
  String get cuChipInactive => 'Inactive';

  @override
  String get cuEmptyTitle => 'No customers yet';

  @override
  String get cuEmptyBody =>
      'Save a customer once and attach them to a sale in a tap.';

  @override
  String get cuEmptyAction => 'Add customer';

  @override
  String get cuSwipeEdit => 'Edit';

  @override
  String get cuSwipeDeactivate => 'Deactivate';

  @override
  String get cuSwipeReactivate => 'Reactivate';

  @override
  String get cuInactiveTag => 'Inactive';

  @override
  String get cuEdit => 'Edit';

  @override
  String get cuCall => 'Call';

  @override
  String get cuWhatsApp => 'WhatsApp';

  @override
  String get cuEmailAction => 'Email';

  @override
  String get cuTotalPurchases => 'Total purchases';

  @override
  String get cuLoyalty => 'Loyalty points';

  @override
  String get cuSince => 'Customer since';

  @override
  String get cuContact => 'Contact';

  @override
  String get cuPhone => 'Phone';

  @override
  String get cuEmail => 'Email';

  @override
  String get cuAddress => 'Address';

  @override
  String get cuNotes => 'Notes';

  @override
  String get cuDeactivate => 'Deactivate customer';

  @override
  String get cuReactivate => 'Reactivate customer';

  @override
  String get cuInactiveBanner => 'Inactive. Hidden from search when selling.';

  @override
  String get cuNew => 'New customer';

  @override
  String get cuEditTitle => 'Edit customer';

  @override
  String get cuName => 'Name';

  @override
  String get cuMore => 'More details';

  @override
  String get cuLess => 'Fewer details';

  @override
  String get cuPhoneFoot =>
      'Used to find the customer and share receipts on WhatsApp.';

  @override
  String cuDeactivateTitle(String name) {
    return 'Deactivate $name?';
  }

  @override
  String cuDeactivateBody(String name) {
    return '$name will stop showing in the customer list. Past sales stay in history. You can reactivate any time.';
  }

  @override
  String get cuDeactivateConfirm => 'Deactivate';

  @override
  String get cuErrorTitle => 'Could not load customers';

  @override
  String get cuErrorBody => 'Check your connection and try again.';

  @override
  String get cuSaved => 'Customer saved';

  @override
  String get cuDeactivated => 'Customer deactivated';

  @override
  String get cuReactivated => 'Customer reactivated';

  @override
  String get tmTitle => 'Team';

  @override
  String tmCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String get tmManagers => 'Managers';

  @override
  String get tmCashiers => 'Cashiers';

  @override
  String get tmInvited => 'Invited';

  @override
  String get tmInactive => 'Inactive';

  @override
  String get tmNever => 'Never signed in';

  @override
  String get tmEmptyTitle => 'No team yet';

  @override
  String get tmEmptyBody =>
      'Add cashiers and managers. Each one signs in with their own phone.';

  @override
  String get tmEmptyAction => 'Add team member';

  @override
  String get tmSwipeDeactivate => 'Deactivate';

  @override
  String get tmRole => 'Role';

  @override
  String get tmBranch => 'Branch';

  @override
  String get tmLastSignIn => 'Last sign-in';

  @override
  String get tmJoined => 'Joined';

  @override
  String get tmCanSignIn => 'Can sign in';

  @override
  String get tmCanSignInFoot =>
      'Turn off to block sign-in right away. Their sales stay in history.';

  @override
  String get tmRoleManager => 'Manager';

  @override
  String get tmRoleCashier => 'Cashier';

  @override
  String get tmRoleManagerDesc =>
      'Sells, manages products and stock, sees reports. Cannot manage the team or billing.';

  @override
  String get tmRoleCashierDesc =>
      'Sells and processes returns. Sees only their own shift.';

  @override
  String get tmNew => 'New team member';

  @override
  String get tmFullName => 'Full name';

  @override
  String get tmPhone => 'Phone';

  @override
  String get tmSignFoot =>
      'They sign in with a code sent to this phone. There is no password or PIN to set.';

  @override
  String tmDeactivateTitle(String name) {
    return 'Deactivate $name?';
  }

  @override
  String tmDeactivateBody(String name) {
    return '$name will be signed out and can no longer sign in. Their sales stay in history.';
  }

  @override
  String get tmDeactivateConfirm => 'Deactivate';

  @override
  String get tmToday => 'Today';

  @override
  String get tmYesterday => 'Yesterday';

  @override
  String tmDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get tmErrorTitle => 'Could not load the team';

  @override
  String get tmSaved => 'Team member saved';

  @override
  String get tmUpdated => 'Team member updated';

  @override
  String get prnAutoPrint => 'Print receipts automatically';

  @override
  String get prnPaperWidth => 'Paper width';

  @override
  String prnPaperAuto(int mm) {
    return 'Auto ($mm mm)';
  }

  @override
  String get prnTestReceipt => 'Print a test receipt';

  @override
  String get prnForget => 'Forget this printer';

  @override
  String get prnOther => 'Other printers';

  @override
  String get prnSearchNearby => 'Search for printers';

  @override
  String get prnSearching => 'Searching nearby…';

  @override
  String get prnAddByIp => 'Cable or Wi-Fi printer';

  @override
  String get prnIpFoot =>
      'To find the address: hold the FEED button while turning the printer on. It prints a page that shows it (IP). Leave the port as it is.';

  @override
  String get prnNetworkTitle => 'Cable or Wi-Fi';

  @override
  String get prnName => 'Name';

  @override
  String get prnNoPrinterTitle => 'No printer yet';

  @override
  String get prnNoPrinterBody =>
      'Turn the printer on and keep it near this phone.';

  @override
  String get prnBtOffTitle => 'Amana cannot use Bluetooth';

  @override
  String get prnBtOffBody => 'Turn Bluetooth on, and allow it for Amana.';

  @override
  String get prnOpenSettings => 'Open phone settings';

  @override
  String get mrTitle => 'More';

  @override
  String get mrManage => 'Manage';

  @override
  String get mrCustomers => 'Customers';

  @override
  String get mrCategories => 'Categories';

  @override
  String get mrSalesHistory => 'Sales history';

  @override
  String get mrReturns => 'Returns';

  @override
  String get mrReports => 'Reports';

  @override
  String get mrTeam => 'Team';

  @override
  String get mrBusinessGroup => 'My shop';

  @override
  String get mrBusinessRow => 'Shop details';

  @override
  String get mrBankak => 'Bankak payments';

  @override
  String get mrBankakSetUp => 'Set up';

  @override
  String get mrThisDevice => 'This device';

  @override
  String get mrPrinter => 'Receipt printer';

  @override
  String get mrPrinterConnected => 'Connected';

  @override
  String get mrPrinterNotConnected => 'Not connected';

  @override
  String get mrPrinterNotSetUp => 'Not set up';

  @override
  String get mrSync => 'Sent and waiting';

  @override
  String get mrSyncUpToDate => 'Up to date';

  @override
  String mrSyncWaiting(int count) {
    return '$count waiting';
  }

  @override
  String get mrPreferences => 'Preferences';

  @override
  String get mrLanguage => 'Language · اللغة';

  @override
  String get mrAppearance => 'Screen colour';

  @override
  String get mrThemeSystem => 'Same as my phone';

  @override
  String get mrThemeLight => 'Light';

  @override
  String get mrThemeDark => 'Dark';

  @override
  String get mrSecurity => 'App lock';

  @override
  String get mrFaceId => 'Face ID';

  @override
  String get mrFingerprint => 'Fingerprint';

  @override
  String get mrChangePin => 'Change PIN code';

  @override
  String get mrLockNow => 'Lock now';

  @override
  String get mrSupport => 'Support';

  @override
  String get mrContactSupport => 'Contact support';

  @override
  String get mrWhatsApp => 'WhatsApp';

  @override
  String get mrSignOut => 'Sign out';

  @override
  String mrVersion(String version) {
    return 'AmanaPOS $version';
  }

  @override
  String get mrPinOff => 'Stop using a PIN on this phone';

  @override
  String get mrPinOffBody =>
      'You will sign in with a code sent to your phone next time. Face ID turns off too.';

  @override
  String get mrPinOffAction => 'Turn off PIN';

  @override
  String get mrPinOffDone => 'PIN turned off.';

  @override
  String get mrSignOutBody =>
      'You will need your phone number to sign in again.';

  @override
  String get mrSigningOut => 'Signing out…';

  @override
  String get mrRoleOwner => 'Owner';

  @override
  String get mrRoleManager => 'Manager';

  @override
  String get mrRoleCashier => 'Cashier';

  @override
  String get prfTitle => 'Profile';

  @override
  String get prfFullName => 'Full name';

  @override
  String get prfEmail => 'Email';

  @override
  String get prfPhone => 'Phone';

  @override
  String get prfRole => 'Role';

  @override
  String get prfPhoneFoot =>
      'Your phone number is how you sign in, so it cannot be changed here.';

  @override
  String get bkTitle => 'Bankak account';

  @override
  String get bkAccountNumber => 'Account number';

  @override
  String get bkAccountName => 'Account name';

  @override
  String get bkFoot =>
      'Customers who pay with Bankak are asked to send money to this account. The name comes from Bankak after you save.';

  @override
  String get bkRemove => 'Remove account';

  @override
  String get bsTitle => 'Shop details';

  @override
  String get bsName => 'Business name';

  @override
  String get bsLogo => 'Business logo';

  @override
  String get bsLogoHint => 'Printed at the top of every receipt.';

  @override
  String get bsPhone => 'Phone';

  @override
  String get bsEmail => 'Email';

  @override
  String get bsAddress => 'Address';

  @override
  String get bsShops => 'Shops';

  @override
  String bsShopsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shops',
      one: '1 shop',
    );
    return '$_temp0';
  }

  @override
  String get bsTax => 'Tax';

  @override
  String get bsChargeTax => 'Charge tax on sales';

  @override
  String get bsTaxName => 'Tax name';

  @override
  String get bsTaxRate => 'Rate';

  @override
  String get bsTaxInclusive => 'Prices already include tax';

  @override
  String get bsTaxFootOff =>
      'Applied to every sale at all shops. Receipts show the tax line.';

  @override
  String get bsTaxFootOffSingle =>
      'Applied to every sale. Receipts show the tax line.';

  @override
  String get bsAddBranch => 'Add another branch';

  @override
  String get bsTaxFootOn =>
      'Off: tax is added on top of the price at checkout. On: the tax is taken out of the price you set.';

  @override
  String get bsSaved => 'Business saved.';

  @override
  String get bsTaxRateInvalid => 'Enter a rate from 0 to 100.';

  @override
  String get shInactive => 'Inactive';

  @override
  String get shAdd => 'Add shop';

  @override
  String get shNew => 'New shop';

  @override
  String get shEdit => 'Edit shop';

  @override
  String get shName => 'Shop name';

  @override
  String get shAddress => 'Address';

  @override
  String get shPhone => 'Phone';

  @override
  String get shOpenForSales => 'Open for sales';

  @override
  String get shOpenFoot =>
      'Turn off to hide this shop from selling and from your cashiers. Its sales stay in history.';

  @override
  String get shSwipeDeactivate => 'Deactivate';

  @override
  String get shSwipeReactivate => 'Reactivate';

  @override
  String get shSwipeHint => 'Swipe to deactivate or reactivate.';

  @override
  String shDeactivateTitle(String name) {
    return 'Deactivate $name?';
  }

  @override
  String get shDeactivateBody =>
      'Cashiers there will not be able to sell until you turn it back on. Its sales stay in history.';

  @override
  String get shDeactivateAction => 'Deactivate';

  @override
  String get shSaved => 'Shop saved.';

  @override
  String get shAdded => 'Shop added.';

  @override
  String get nfTitle => 'Notifications';

  @override
  String get nfMarkAllRead => 'Mark all read';

  @override
  String get nfToday => 'Today';

  @override
  String get nfEarlier => 'Earlier';

  @override
  String get nfEmptyTitle => 'No notifications';

  @override
  String get nfEmptyBody => 'Stock, expiry and account news show up here.';

  @override
  String get nfErrorTitle => 'Could not load notifications';

  @override
  String get nfErrorBody => 'Check your connection and try again.';

  @override
  String get nfDetailTitle => 'Notification';

  @override
  String get syTitle => 'Sent and waiting';

  @override
  String syWaitingLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'sales waiting',
      one: 'sale waiting',
    );
    return '$_temp0';
  }

  @override
  String get syAllDoneTitle => 'Everything is sent';

  @override
  String get syAllDoneBody =>
      'Sales are sent by themselves when there is internet.';

  @override
  String get sySyncNow => 'Sync now';

  @override
  String get sySyncing => 'Sending…';

  @override
  String syLastSynced(String time) {
    return 'Last sent $time';
  }

  @override
  String syHeroProgress(int done, int total) {
    return 'Sent $done of $total';
  }

  @override
  String get syOxStateQueued => 'Waiting its turn';

  @override
  String get syNeverSynced => 'Not synced yet';

  @override
  String get syOffline =>
      'You are offline. Sales are saved on this phone and send when you are back online.';

  @override
  String get syWaitingHeader => 'Waiting';

  @override
  String get syPillFailed => 'Failed';

  @override
  String get syPillWaiting => 'Waiting';

  @override
  String syItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get sySwipeRetry => 'Retry';

  @override
  String get sySwipeDelete => 'Delete';

  @override
  String get syFoot => 'Failed sales stay here until you retry or delete them.';

  @override
  String get syDeleteTitle => 'Delete this sale?';

  @override
  String get syDeleteBody =>
      'It has not reached the server. Deleting removes it for good and the stock is not deducted.';

  @override
  String get syDeleteAction => 'Delete sale';

  @override
  String get syFailedFallback => 'The server did not accept this sale.';

  @override
  String get syOxSyncing => 'Sending';

  @override
  String get syOxServerUnreachable => 'Server unreachable';

  @override
  String get syOxNeedsLogin => 'Sign in again to send';

  @override
  String get syOxAllSynced => 'All sent';

  @override
  String get syOxStatePending => 'Waiting';

  @override
  String get syOxStateRejected => 'Rejected';

  @override
  String get syOxStateBlocked => 'Waiting for another item';

  @override
  String get syOxStateInflight => 'Sending now';

  @override
  String get syOxEntitySale => 'Sale';

  @override
  String get syOxEntityStock => 'Stock change';

  @override
  String get syOxEntityInbound => 'Stock received';

  @override
  String get syOxEntityOther => 'Change';

  @override
  String get syOxOtherAccount => 'Sign in with that account to send it.';

  @override
  String get syOxRetry => 'Try again';

  @override
  String get syOxDiscard => 'Don\'t send';

  @override
  String get syOxErrorFallback => 'The server did not accept this change.';

  @override
  String get syOxDiscardSaleTitle => 'Don\'t send this sale?';

  @override
  String get syOxDiscardSaleBody =>
      'The sale stays on this phone marked as not accepted, but it will never be sent.';

  @override
  String get syOxDiscardRowTitle => 'Don\'t send this change?';

  @override
  String get syOxDiscardRowBody => 'It will not be sent to the server.';

  @override
  String get syOxDiscardOtherAction =>
      'Delete the other account\'s unsent work';

  @override
  String get syOxDiscardOtherTitle =>
      'Delete the other account\'s unsent work?';

  @override
  String get syOxDiscardOtherBody =>
      'Everything that account has not sent will be removed from this phone.';

  @override
  String get syOxLogoutTitle => 'Unsent changes';

  @override
  String get syOxLogoutReview => 'Review';

  @override
  String syOxWaitsBehind(String label) {
    return 'Waits for $label to be sent first';
  }

  @override
  String syOxUnsynced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count not sent',
      one: '1 not sent',
    );
    return '$_temp0';
  }

  @override
  String syOxLogoutBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes have',
      one: '1 change has',
    );
    return '$_temp0 not reached the server. Open them to send or remove them before signing out.';
  }

  @override
  String get obCreateTitle => 'Create your business';

  @override
  String get obCreateBody =>
      'This is the name customers see on receipts. You can change it later.';

  @override
  String get obCreateAction => 'Create business';

  @override
  String get obCreateFoot =>
      'Next you will add your first shop. Tax and team can wait.';

  @override
  String get obExpiredTitle => 'Your plan has ended';

  @override
  String get obExpiredBody =>
      'Renew to keep selling. Your products, sales and customers are safe.';

  @override
  String get obExpiredAction => 'Contact us to renew';

  @override
  String get obExpiredSignOut => 'Sign out';

  @override
  String get shpTitle => 'Shops';

  @override
  String get shpEmptyTitle => 'No shops yet';

  @override
  String get shpEmptyBody =>
      'A shop is where you sell. Add your first one to start.';

  @override
  String posBarcodeNotFound(String barcode) {
    return 'No product found for barcode: $barcode';
  }

  @override
  String get ibReceived => 'Stock received successfully';

  @override
  String get ibQueued => 'Queued — will sync when online';

  @override
  String get ibAddProduct => 'Add at least one product';

  @override
  String get ibSelectVendor => 'Please select a vendor';

  @override
  String get ibNoProducts => 'No products loaded';

  @override
  String get ibNoVendors => 'No vendors available';

  @override
  String get ibInvoiceHint => 'Invoice or PO number';

  @override
  String get ibSearchHint => 'Search by name, SKU, or barcode';

  @override
  String get lsSwitchLocation => 'Switch location';

  @override
  String get exTitle => 'Expiry alerts';

  @override
  String get exLoadFailed => 'Failed to load expiry alerts.';

  @override
  String get exEmptyTitle => 'No expiry alerts';

  @override
  String get exEmptyBody => 'All products are within a safe expiry window.';

  @override
  String get exToday => 'Expires today';

  @override
  String exExpiredAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Expired $count days ago',
      one: 'Expired 1 day ago',
    );
    return '$_temp0';
  }

  @override
  String exInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count days',
      one: 'In 1 day',
    );
    return '$_temp0';
  }

  @override
  String get mrSalesReturns => 'Sales & returns';

  @override
  String get mrSettings => 'Settings';

  @override
  String get mrTheme => 'Theme';

  @override
  String get usExpiryNeedsConnection => 'Expiry tracking needs a connection';

  @override
  String get fsTitle => 'Setting up your business';

  @override
  String get fsSubRequired => 'Getting ready to download your business data.';

  @override
  String get fsSubRunning =>
      'We are saving your shop data on this phone once, so the app keeps working without internet.';

  @override
  String get fsOfflineTitle => 'You\'re offline';

  @override
  String get fsOfflineBody =>
      'Internet is required only for first setup. Connect once and setup continues where it stopped.';

  @override
  String get fsServerTitle => 'Server not ready';

  @override
  String get fsServerBody =>
      'The server can\'t run first setup yet. Try again later or contact support.';

  @override
  String get fsRetry => 'Try again';

  @override
  String fsStepOf(int index, int count) {
    return 'Step $index of $count';
  }

  @override
  String fsRowsSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records saved',
      one: '1 record saved',
    );
    return '$_temp0';
  }

  @override
  String get fsStepBusiness => 'Business and shops';

  @override
  String get fsStepCatalog => 'Products and categories';

  @override
  String get fsStepPeople => 'Customers, suppliers and team';

  @override
  String get fsStepStock => 'Stock and expiry dates';

  @override
  String get fsStepHistory => 'Recent sales and activity';

  @override
  String get fsResumeNote =>
      'You can close the app safely. Setup continues from where it stopped.';

  @override
  String get fsDoneTitle => 'All set';

  @override
  String get fsImagesDownloading =>
      'Images keep downloading in the background.';

  @override
  String get fsSignOut => 'Sign out / use another account';

  @override
  String get fsSubBlockedAccount => 'Setup can\'t continue with this sign-in.';

  @override
  String get fsTokenExpiredTitle => 'Session expired';

  @override
  String get fsTokenExpiredBody =>
      'Your sign-in has expired. Sign out and sign in again to continue setup.';

  @override
  String get fsAccountDisabledTitle => 'Account disabled';

  @override
  String get fsAccountDisabledBody =>
      'This account has been disabled. Contact the business owner or support, or sign in with another account.';

  @override
  String get fsDeviceRevokedTitle => 'Device removed';

  @override
  String get fsDeviceRevokedBody =>
      'This device was removed from the business. Sign out and sign in again, or contact the business owner.';

  @override
  String get loginRevokedPendingTitle => 'Unsynced data kept on this device';

  @override
  String loginRevokedPendingBody(int count) {
    return 'This device was signed out by the business, but $count unsynced items stay on it. Contact the business owner before clearing this device.';
  }

  @override
  String get fsNoSessionTitle => 'Not signed in';

  @override
  String get fsNoSessionBody =>
      'There is no active session. Sign out and sign in again to continue setup.';

  @override
  String get syOxSyncAll => 'Send now';

  @override
  String syOxServerRefused(String code) {
    return 'The server did not accept this yet. It is saved on this phone and will be sent again. (Code $code)';
  }

  @override
  String get syOxDiscardSending =>
      'This change is being sent right now, so it was not removed. Check again in a moment.';

  @override
  String get syOxDiscardAlreadySynced =>
      'This change already reached the server, so it was not removed.';

  @override
  String get syOxActionFailed =>
      'Could not update this change. Please try again.';

  @override
  String get authLogoutOffline =>
      'You are offline. Connect to the internet and sync all unsynced changes before signing out.';

  @override
  String authLogoutUnsynced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You have $count unsynced changes',
      one: 'You have 1 unsynced change',
    );
    return '$_temp0 that have not been sent yet. Please sync or go online before signing out.';
  }

  @override
  String get authLogoutFailed =>
      'Logout failed. Please try again while connected to the internet.';

  @override
  String get syOxDiscardMaybeOnServer =>
      'This may already be on the server. Send it first, or you may end up with it twice if you ring it up again.';

  @override
  String get syOxDiscardOtherMaybeOnServer =>
      'Some of these changes may already be on the server. Sign in as that account and send them first, or deleting may lead to duplicates.';

  @override
  String get syOxSendNow => 'Send now';

  @override
  String get syOxDiscardOtherScope =>
      'This change belongs to another account. Use “Delete the other account\'s unsent work” instead.';

  @override
  String get syOxEntityProduct => 'Product';

  @override
  String get syOxEntityCategory => 'Category';

  @override
  String get syOxEntityVendor => 'Vendor';

  @override
  String get syOxEditRetry => 'Fix and send';

  @override
  String get syOxMerge => 'Use the one I have';

  @override
  String get syOxMergeTitle => 'Use the one you already have?';

  @override
  String syOxMergeBody(String name) {
    return '“$name” already exists. This copy\'s details are dropped and everything recorded for it on this phone moves to the existing one.';
  }

  @override
  String syOxMergeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records will point to the existing item.',
      one: '1 record will point to the existing item.',
      zero: 'Nothing else changes.',
    );
    return '$_temp0';
  }

  @override
  String get syOxMergeExistingFallback => 'The existing item';

  @override
  String get syOxMergeRefused =>
      'This change can no longer use the existing item. Refresh and try again.';

  @override
  String get syOxEditNotSaved =>
      'Nothing was changed, so it was not sent again.';

  @override
  String get syOxEditGone => 'This item is no longer on this phone.';

  @override
  String get syOxDiscardCatalogCreateBody =>
      'This item and its opening stock will be removed from this phone. Nothing else waits on it.';

  @override
  String syOxDiscardBlockedByDependents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count changes wait on this item (sales, stock or products), so it cannot be removed. Use the one you have, or fix and send.',
      one:
          '1 change waits on this item (a sale, stock or a product), so it cannot be removed. Use the one you have, or fix and send.',
    );
    return '$_temp0';
  }

  @override
  String get syOxDiscardHasDependents =>
      'This item was not removed: other changes (sales, stock or products) wait on it. Use the one you have, or fix and send.';

  @override
  String get syOxDiscardMayBeOnServerFailure =>
      'This item was not removed: it may already be on the server. Tap Send now first; once it is sent, delete it from its own list.';

  @override
  String get syOxRetryMissingTitle => 'Send without its item?';

  @override
  String get syOxRetryMissingBody =>
      'A product, category or vendor this change refers to is no longer on this phone. If you send it, the server records it without that link: a sale keeps its money, but its product and stock are not updated.';

  @override
  String get syOxRetryMissingConfirm => 'Send anyway';

  @override
  String get syOxRetryMissingHint =>
      'Refers to an item that is no longer on this phone.';

  @override
  String get syOxStaleHint =>
      'Could not restore the saved copy. It is replaced the next time this phone updates.';

  @override
  String get syOxMergeStockAdded =>
      'Its opening stock and other stock changes on this phone are added to the existing item\'s stock.';

  @override
  String get syOxMergeEditsDropped =>
      'Its queued edits and its photo are dropped. The existing item keeps its own details and photo.';

  @override
  String get syOxMergeTargetInactive =>
      'The existing item is deleted. Sales and stock moved to it will belong to an item that the till does not show.';

  @override
  String get syOxDiscardCatalogEditBody =>
      'The item goes back to how it is on the server.';

  @override
  String get syOxUploadFailed => 'Photo not sent';

  @override
  String get invNoVendorsYet => 'No vendors yet';

  @override
  String get invAddVendor => 'Add Vendor';

  @override
  String get invEditVendor => 'Edit Vendor';

  @override
  String get invVendorNameLabel => 'Name *';

  @override
  String get userInvitePending => 'Invite pending';

  @override
  String get userSyncPending => 'Waiting to sync';

  @override
  String get userSyncFailed => 'Not applied';

  @override
  String get userConflictTitle => 'Change not applied';

  @override
  String userConflictBody(String name, String current, String yours) {
    return '$name was changed on another device. Now: $current. Your change: $yours.';
  }

  @override
  String get userConflictApplyMine => 'Apply mine again';

  @override
  String get userConflictDismiss => 'Dismiss';

  @override
  String get userPhoneExists =>
      'A team member with this phone number already exists.';

  @override
  String userChangeRefused(String reason) {
    return 'The server refused this change: $reason';
  }

  @override
  String get userChangeReactivate => 'Reactivate member';

  @override
  String get rcNumber => 'Receipt';

  @override
  String get rcDate => 'Date';

  @override
  String get rcCashier => 'Cashier';

  @override
  String get rcCustomer => 'Customer';

  @override
  String get rcSubtotal => 'Subtotal';

  @override
  String get rcDiscount => 'Discount';

  @override
  String get rcTax => 'Tax';

  @override
  String get rcTotal => 'Total';

  @override
  String get rcPaid => 'Paid';

  @override
  String get rcRefund => 'Refund';

  @override
  String get rcOwesNow => 'Customer owes';

  @override
  String get rcNotSynced => 'Saved on this terminal, not yet synced';

  @override
  String get rcThanks => 'Thank you for shopping with us';

  @override
  String get rcStatusCompleted => 'PAID';

  @override
  String get rcStatusPartialRefund => 'PARTIAL REFUND';

  @override
  String get rcStatusRefunded => 'REFUNDED';

  @override
  String get rcStatusCancelled => 'CANCELLED';

  @override
  String get rcStatusPending => 'PENDING';

  @override
  String get rcStatusFailed => 'FAILED';

  @override
  String get rcPayCash => 'Cash';

  @override
  String get rcPayBankak => 'Bankak';

  @override
  String get rcPayCard => 'Card';

  @override
  String get rcPaySplit => 'Split';

  @override
  String get rcPayCredit => 'On account';

  @override
  String get rcShareImage => 'Share as image';

  @override
  String get rcSharePdf => 'Share as PDF';

  @override
  String get rcPrint => 'Print';

  @override
  String get rcLoadFailed => 'Could not load the receipt';

  @override
  String rcTaxNamed(String name, String rate) {
    return 'Tax ($name $rate%)';
  }

  @override
  String rcTaxRated(String rate) {
    return 'Tax ($rate%)';
  }

  @override
  String rcTaxInclNamed(String name, String rate) {
    return 'Incl. $name $rate%';
  }

  @override
  String rcTaxInclRated(String rate) {
    return 'Tax incl. $rate%';
  }

  @override
  String rcLineDiscount(String amount) {
    return 'Discount −$amount';
  }

  @override
  String rcReturnedQty(String qty) {
    return 'Returned $qty';
  }

  @override
  String get sfTitle => 'Shifts';

  @override
  String sfChipOpen(String time) {
    return 'Shift $time';
  }

  @override
  String get sfChipNone => 'No shift';

  @override
  String get sfChipNeedsCount => 'Needs count';

  @override
  String get sfCurrent => 'Current shift';

  @override
  String get sfExpected => 'Cash that should be in the drawer';

  @override
  String get sfOpening => 'Opening cash';

  @override
  String get sfCashSales => 'Cash sales';

  @override
  String get sfDebtPayments => 'Debt payments (cash)';

  @override
  String get sfPayIns => 'Pay in';

  @override
  String get sfRefunds => 'Refunds and cancels (cash)';

  @override
  String get sfPayOuts => 'Pay out';

  @override
  String sfOther(String list) {
    return 'Also taken, not in the drawer: $list';
  }

  @override
  String sfOpenedBy(String time, String name) {
    return 'Open since $time · opened by $name';
  }

  @override
  String sfOpenedAuto(String time) {
    return 'Open since $time · started automatically';
  }

  @override
  String get sfSales => 'Sales';

  @override
  String get sfTotal => 'Total';

  @override
  String get sfDrawerOff =>
      'Cash drawer tracking is off. Counting and pay in/out are not used.';

  @override
  String get sfActOpen => 'Open shift';

  @override
  String get sfActClose => 'Close shift';

  @override
  String get sfActCount => 'Enter count';

  @override
  String get sfActPayIn => 'Pay in';

  @override
  String get sfActPayOut => 'Pay out';

  @override
  String get sfHistory => 'Earlier shifts';

  @override
  String get sfHistoryEmpty => 'No earlier shifts yet.';

  @override
  String get sfShowMore => 'Show more';

  @override
  String sfNeedsCountBanner(int count) {
    return 'Shifts waiting for a cash count: $count';
  }

  @override
  String get sfOffTitle => 'Shifts are off';

  @override
  String get sfOffHelp =>
      'The owner can turn shifts on in the dashboard. Sales work the same either way.';

  @override
  String get sfNoShiftTitle => 'No shift is open';

  @override
  String get sfNoShiftHelp =>
      'You can keep selling. Sales made now are not part of a shift.';

  @override
  String get sfWOpen => 'Open shift';

  @override
  String get sfWClose => 'Close shift';

  @override
  String get sfWCount => 'Enter the cash count';

  @override
  String get sfWPayIn => 'Pay in';

  @override
  String get sfWPayOut => 'Pay out';

  @override
  String get sfLOpening => 'Opening cash';

  @override
  String get sfLCounted => 'Counted cash';

  @override
  String get sfLExpected => 'Should be';

  @override
  String get sfLAmount => 'Amount';

  @override
  String get sfLReason => 'Reason';

  @override
  String get sfLNote => 'Note (optional)';

  @override
  String get sfCarryHint =>
      'Carried over from the last count. Change it if the drawer is different.';

  @override
  String get sfOverNote =>
      'This is more than the drawer should hold. You can continue.';

  @override
  String get sfDiffEven => 'Exact';

  @override
  String sfDiffShort(String amount) {
    return 'Short $amount';
  }

  @override
  String sfDiffOver(String amount) {
    return 'Over $amount';
  }

  @override
  String get sfOriginAuto => 'Auto';

  @override
  String get sfOriginManual => 'Manual';

  @override
  String get sfBtnSaveCount => 'Save count';

  @override
  String get sfDoneOpen => 'Shift opened';

  @override
  String get sfDoneClose => 'Shift closed';

  @override
  String get sfDoneCount => 'Count saved';

  @override
  String get sfDonePayIn => 'Pay in saved';

  @override
  String get sfDonePayOut => 'Pay out saved';

  @override
  String get sfErrNoSession => 'Sign in first.';

  @override
  String get sfErrNoShop => 'Pick a shop first.';

  @override
  String get sfErrNotAllowed =>
      'You are not allowed to do this. Ask the owner.';

  @override
  String get sfErrDisabled => 'Shifts are turned off.';

  @override
  String get sfErrDrawerOff => 'The cash drawer is turned off.';

  @override
  String get sfErrAlreadyOpen => 'A shift is already open.';

  @override
  String get sfErrNotOpen => 'No shift is open.';

  @override
  String get sfErrNotFound => 'That shift no longer exists.';

  @override
  String get sfErrNotCountable => 'This shift already has a count.';

  @override
  String get sfErrAmount => 'Enter an amount, like 250.00.';

  @override
  String get sfErrReason => 'Write a short reason.';

  @override
  String get sfErrSave => 'It could not be saved. Try again.';

  @override
  String get sfLoadFailed => 'Could not load the shifts.';

  @override
  String get sfTryAgain => 'Try again';

  @override
  String get spOption => 'Split';

  @override
  String get spTitle => 'Split payment';

  @override
  String get spTotal => 'Total';

  @override
  String get spLeft => 'Remaining to allocate';

  @override
  String get spPaid => 'Full amount allocated';

  @override
  String get spOver => 'Over by';

  @override
  String get spInvalid => 'Check the amounts';

  @override
  String get spFillRest => 'Fill rest';

  @override
  String get spConfirm => 'Confirm split';

  @override
  String get spEdit => 'Edit';

  @override
  String get spBankakSetup => 'Set up your Bankak account first';

  @override
  String get spMismatch => 'The cart changed. Edit the split.';

  @override
  String get dtAccount => 'Account';

  @override
  String get dtOnAccount => 'On account';

  @override
  String get dtCustomer => 'Customer';

  @override
  String get dtAddOptional => 'Add (optional)';

  @override
  String get dtChange => 'Change';

  @override
  String get dtClear => 'Remove';

  @override
  String get dtSearch => 'Search name or phone';

  @override
  String get dtNewCustomer => 'New customer';

  @override
  String get dtNoCustomers => 'No customers found.';

  @override
  String dtOwesNowAfter(String now, String after) {
    return 'Owes $now now. After this sale: $after.';
  }

  @override
  String dtChargeAccount(String amount) {
    return 'Put $amount on account';
  }

  @override
  String get dtNeedCustomer => 'Add a customer first';

  @override
  String get dtOwesNow => 'Owes now';

  @override
  String get dtFromPhone =>
      'Based on the records on this phone. Sales and payments from other devices count after they sync.';

  @override
  String get dtReceive => 'Receive payment';

  @override
  String get dtWriteOff => 'Write off';

  @override
  String get dtAmount => 'Amount';

  @override
  String dtFull(String amount) {
    return 'Full $amount';
  }

  @override
  String dtHalf(String amount) {
    return 'Half $amount';
  }

  @override
  String get dtNote => 'Note';

  @override
  String get dtNoteHint => 'Why (optional)';

  @override
  String get dtPaidWith => 'Paid with';

  @override
  String get dtAfterZero => 'Nothing will be left to pay.';

  @override
  String dtAfterLeft(String amount) {
    return '$amount will still be owed.';
  }

  @override
  String dtOverBalance(String amount) {
    return 'More than the customer owes ($amount).';
  }

  @override
  String dtBtnReceive(String amount) {
    return 'Receive $amount';
  }

  @override
  String dtBtnWriteOff(String amount) {
    return 'Write off $amount';
  }

  @override
  String dtDoneReceived(String amount) {
    return 'Received $amount';
  }

  @override
  String dtDoneWrittenOff(String amount) {
    return 'Written off $amount';
  }

  @override
  String get dtLedgerSale => 'Sale on account';

  @override
  String dtLedgerPayment(String method) {
    return 'Payment · $method';
  }

  @override
  String get dtLedgerWriteOff => 'Write-off';

  @override
  String get dtRejected => 'Not accepted by the server';

  @override
  String get dtHistory => 'History';

  @override
  String get dtLedgerEmpty => 'No debt records yet.';

  @override
  String get dtDebtsTitle => 'Debts';

  @override
  String get dtTotalOwed => 'Total owed';

  @override
  String dtCustomersCount(String count) {
    return '$count customers';
  }

  @override
  String get dtNoDebts => 'Nobody owes anything.';

  @override
  String get dtErrNotAllowed =>
      'Only an owner or manager can write off a debt.';

  @override
  String get dtErrExceeds => 'More than the customer owes.';

  @override
  String get dtErrNothing => 'This customer owes nothing.';

  @override
  String get dtErrAmount => 'Enter an amount above zero.';

  @override
  String get dtErrSave => 'It could not be saved. Try again.';

  @override
  String dtStillOwes(String name, String amount) {
    return '$name still owes $amount.';
  }

  @override
  String get dcDiscount => 'Discount';

  @override
  String get dcAddDiscount => 'Add discount';

  @override
  String get dcLineTitle => 'Discount for this line';

  @override
  String get dcSaleTitle => 'Discount for the whole sale';

  @override
  String get dcPercent => 'Percent';

  @override
  String get dcAmount => 'Amount';

  @override
  String get dcPercentOff => 'Percent off';

  @override
  String get dcAmountOff => 'Amount off';

  @override
  String dcNewTotal(String amount) {
    return 'New total $amount';
  }

  @override
  String dcApplyPercent(String value) {
    return 'Apply $value% off';
  }

  @override
  String dcApplyAmount(String amount) {
    return 'Apply $amount off';
  }

  @override
  String get dcRemove => 'Remove discount';

  @override
  String get dcChange => 'Change';

  @override
  String get dcLineDiscounts => 'Line discounts';

  @override
  String get dcSaleDiscount => 'Discount';

  @override
  String get dcErrNumber => 'Enter a number above zero.';

  @override
  String get dcErrPercent => 'A percent cannot be more than 100.';

  @override
  String dcErrAmount(String amount) {
    return 'The discount cannot be more than $amount.';
  }

  @override
  String dcLineSub(String name, String qty, String price) {
    return '$name · $qty × $price';
  }

  @override
  String get scTitle => 'Stock count';

  @override
  String get scEntry => 'Stock count';

  @override
  String get scEntrySub => 'Count the shelf and fix the differences';

  @override
  String get scSearch => 'Scan a barcode or type a name';

  @override
  String get scAddAll => 'Add all products';

  @override
  String scCounted(String n) {
    return '$n counted';
  }

  @override
  String scDiffs(String n) {
    return '$n with a difference';
  }

  @override
  String get scSystem => 'System';

  @override
  String get scQtyHint => 'Count';

  @override
  String get scCountedCol => 'Counted';

  @override
  String get scMatches => 'Matches';

  @override
  String get scNotCounted => 'Not counted yet';

  @override
  String get scNotTracked => 'This product does not track stock.';

  @override
  String get scEmptyTitle => 'Start counting';

  @override
  String get scEmptySub =>
      'Scan a product, or press “Add all products” to go through the whole shelf.';

  @override
  String scApply(String n) {
    return 'Apply $n differences';
  }

  @override
  String get scApplyOne => 'Apply 1 difference';

  @override
  String get scApplyNone => 'Apply differences';

  @override
  String get scConfirmTitle => 'Apply the count?';

  @override
  String get scConfirmBody =>
      'These stock changes will be recorded. You can correct any of them later with Change stock.';

  @override
  String get scProducts => 'Products that change';

  @override
  String get scAdded => 'Items added';

  @override
  String get scTakenOff => 'Items taken off';

  @override
  String get scBack => 'Back to counting';

  @override
  String get scDoneTitle => 'Count applied';

  @override
  String scDoneBody(String changed, String matched) {
    return '$changed updated. $matched matched the system.';
  }

  @override
  String get scDiscardTitle => 'Throw away the count?';

  @override
  String get scDiscardBody => 'What you counted so far will be lost.';

  @override
  String get scDiscard => 'Throw away';

  @override
  String get scKeep => 'Keep counting';

  @override
  String get scErrSave => 'The count could not be saved. Try again.';

  @override
  String get scErrNegative => 'A count cannot be negative.';

  @override
  String get scOff => 'Stock count is switched off for this business.';

  @override
  String get plTitle => 'Link a POS';

  @override
  String get plRowValue => 'Link a desktop till';

  @override
  String get plIntro => 'Link a desktop till to this business';

  @override
  String get plIntroSub =>
      'The desktop asks for a 6-digit code. This phone makes it.';

  @override
  String get plStep1 => 'Open the desktop app and choose Link to a business.';

  @override
  String get plStep2 => 'Scan the QR it shows, or tap Show code.';

  @override
  String get plStep3 => 'Type the 6 digits on the desktop.';

  @override
  String get plScan => 'Scan the desktop QR';

  @override
  String get plShow => 'Show code';

  @override
  String get plNotDesktopQr => 'This is not a desktop QR.';

  @override
  String plExpiresIn(String time) {
    return 'Expires in $time';
  }

  @override
  String get plWaiting => 'Type this code on the desktop. Waiting for it…';

  @override
  String get plNewCode => 'New code';

  @override
  String get plChoosing => 'Connected';

  @override
  String plChoosingBody(String name) {
    return '$name is choosing how to link. Keep this screen open.';
  }

  @override
  String get plDeviceFallback => 'A desktop till';

  @override
  String plLinked(String name) {
    return '$name is linked';
  }

  @override
  String get plLinkedBody => 'You can see it in the dashboard under Devices.';

  @override
  String get plLinkAnother => 'Link another';

  @override
  String get plExpired => 'This code expired. Make a new one.';

  @override
  String get plReplaced =>
      'A newer code replaced this one. Make a new one if you need it.';

  @override
  String get plTooMany => 'Too many codes';

  @override
  String get plTooManyBody =>
      'You made 10 codes in the last hour. Try again in a little while.';

  @override
  String get plOffline => 'No internet';

  @override
  String get plOfflineBody =>
      'Linking a POS needs a connection. Connect and try again.';

  @override
  String get plTryAgain => 'Try again';

  @override
  String get plForbidden => 'Only owners and managers can link a POS.';

  @override
  String get plError => 'The code could not be made. Try again.';

  @override
  String get oaTitle => 'Owner approval';

  @override
  String oaAsk(String what) {
    return 'Ask the owner to type their PIN $what.';
  }

  @override
  String oaWrong(int n) {
    return 'Wrong PIN. $n tries left.';
  }

  @override
  String oaLocked(int s) {
    return 'Too many tries. Wait $s seconds.';
  }

  @override
  String get oaNoOwner =>
      'No owner PIN is saved on this phone. The owner needs to sign in here once and set a PIN.';

  @override
  String get oaOk => 'OK';

  @override
  String get oaWhatDiscount => 'to give a discount';

  @override
  String get oaWhatReturn => 'to return items';

  @override
  String get oaWhatCancel => 'to cancel this sale';

  @override
  String get oaWhatStock => 'to change stock';

  @override
  String get oaWhatCount => 'to apply the stock count';

  @override
  String get cnBtn => 'Cancel sale';

  @override
  String get cnTitle => 'Cancel this sale?';

  @override
  String get cnReceipt => 'Receipt';

  @override
  String get cnAmount => 'Amount';

  @override
  String get cnBody =>
      'Items go back to stock. No money moves: give back what the customer paid yourself. This cannot be undone.';

  @override
  String get cnReason => 'Reason (optional)';

  @override
  String get cnReasonHint => 'Customer changed their mind';

  @override
  String get cnKeep => 'Keep sale';

  @override
  String get cnConfirm => 'Cancel sale';

  @override
  String get cnCancelled => 'Cancelled';

  @override
  String cnReasonLine(String r) {
    return 'Reason: $r';
  }

  @override
  String get cnWaiting => 'Waiting to sync. Stock returns when it does.';

  @override
  String get cnHasRefund =>
      'This sale has a refund, so it cannot be cancelled.';

  @override
  String get cnDone => 'Sale cancelled';

  @override
  String get cnErr => 'The sale could not be cancelled. Try again.';

  @override
  String get cnGone => 'This sale can no longer be cancelled.';

  @override
  String get loginEnterPassword => 'Please enter your password.';

  @override
  String get loginInvalidCredentials => 'Invalid phone number or password.';

  @override
  String get otpInvalidCode => 'Invalid code. Please try again.';

  @override
  String get otpResendFailed => 'Could not resend the code. Please try again.';

  @override
  String get errorGenericTryAgain => 'Something went wrong. Please try again.';

  @override
  String get registrationTitle => 'Registration';

  @override
  String get ibxReceiptHistory => 'Receipt history';

  @override
  String get ibxReceiptHistorySub => 'Review recent inbound stock receipts';

  @override
  String get ibxReceiveFailed =>
      'Could not receive the stock. Please try again.';

  @override
  String get ibxTitle => 'Inbound receiving';

  @override
  String get ibxSubtitle => 'Receive stock and review receipt history';

  @override
  String get ibxTabReceive => 'Receive stock';

  @override
  String get ibxTabHistory => 'History';

  @override
  String get ibxVendorLabel => 'Vendor *';

  @override
  String get ibxVendorRequired => 'Vendor is required';

  @override
  String get ibxReferenceLabel => 'Reference *';

  @override
  String get ibxReferenceRequired => 'Reference is required';

  @override
  String get ibxNotesOptional => 'Notes (optional)';

  @override
  String get ibxProducts => 'Products';

  @override
  String get ibxSubmitting => 'Submitting...';

  @override
  String ibxItemN(String n) {
    return 'Item $n';
  }

  @override
  String get ibxSelectProduct => 'Select product...';

  @override
  String get ibxQtyLabel => 'Qty *';

  @override
  String get ibxRequired => 'Required';

  @override
  String get ibxCostLabel => 'Cost';

  @override
  String get ibxExpiryLabel => 'Expiry';

  @override
  String get ibxBatchLabel => 'Batch #';

  @override
  String get ibxPickerTitle => 'Select product';

  @override
  String ibxShowingN(String count) {
    return 'Showing $count products';
  }

  @override
  String ibxResultsN(String count) {
    return '$count results';
  }

  @override
  String get ibxSearchMore => 'Search to find more';

  @override
  String get ibxNoProductsFound => 'No products found';

  @override
  String get ibxUnnamed => 'Unnamed product';

  @override
  String ibxSku(String sku) {
    return 'SKU: $sku';
  }

  @override
  String ibxBarcode(String code) {
    return 'Barcode: $code';
  }

  @override
  String get ibxNoHistory => 'No inbound transactions yet';

  @override
  String ibxItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String ibxQty(String qty) {
    return 'Qty: $qty';
  }

  @override
  String get erxTitle => 'Expiry report';

  @override
  String get erxEmpty => 'No items found';

  @override
  String erxBatch(String batch) {
    return 'Batch: $batch';
  }

  @override
  String erxQtyExpiry(String qty, String date) {
    return 'Qty: $qty · $date';
  }

  @override
  String get erxExpired => 'Expired';

  @override
  String erxDaysLeft(String count) {
    return '${count}d left';
  }

  @override
  String get erxSoon => 'Expiring soon';

  @override
  String get erxAll => 'All';

  @override
  String get errNoInternet =>
      'No internet connection. Please check your network and try again.';

  @override
  String get errTimeout => 'The connection timed out. Please try again.';

  @override
  String get errForbidden => 'You don\'t have permission to do this.';

  @override
  String get errSessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String get errNotFound => 'We couldn\'t find what you were looking for.';

  @override
  String get errConflict =>
      'That action conflicts with existing data. Please refresh and try again.';

  @override
  String get errTooMany =>
      'Too many attempts. Please wait a moment and try again.';

  @override
  String get errServerTrouble =>
      'The server is having trouble right now. Please try again shortly.';

  @override
  String get skCount => 'Count';

  @override
  String get skAll => 'All';

  @override
  String get skAdd => 'Add';

  @override
  String get skOut => 'Out';

  @override
  String skLowMin(String n) {
    return 'Low · min $n';
  }

  @override
  String get skInStock => 'in stock';

  @override
  String skExpired(String n) {
    return 'Expired $n days ago';
  }

  @override
  String skExpiresIn(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Expires in $n days',
      one: 'Expires in 1 day',
    );
    return '$_temp0';
  }

  @override
  String get skExpiresToday => 'Expires today';

  @override
  String skUnits(String n) {
    String _temp0 = intl.Intl.selectLogic(n, {
      '1': '1 unit',
      'other': '$n units',
    });
    return '$_temp0';
  }

  @override
  String get skAllStockedTitle => 'Everything is stocked';

  @override
  String get skAllStockedBody =>
      'Nothing is low or out right now. Search or open All to see every product.';

  @override
  String get skNothingExpiring => 'Nothing is close to expiring.';

  @override
  String get skOpenExpiryReport => 'Open full expiry report';

  @override
  String get skNoMatch => 'No product matches your search.';

  @override
  String get skNoProducts => 'No products track stock yet.';

  @override
  String get skRecent => 'Recently added';

  @override
  String get skLowOrOut => 'Low or out of stock';

  @override
  String get skAddedVisit => 'Added in this visit';

  @override
  String skAddedBanner(String n, String name) {
    return 'Added $n to $name';
  }

  @override
  String get skUndo => 'Undo';

  @override
  String get skDone => 'Done';

  @override
  String skProductsAdded(String n) {
    return '$n products added';
  }

  @override
  String get skProductAdded => '1 product added';

  @override
  String skUnitsTotal(String n) {
    return '$n units in total';
  }

  @override
  String get skFilterCounted => 'Counted';

  @override
  String get skFilterNotCounted => 'Not counted';

  @override
  String get skFilterDifferent => 'Different';

  @override
  String get skCountNone => 'Nothing here yet.';

  @override
  String get xrTitle => 'Expiry';

  @override
  String get xrHeadlineWeek => 'Expires in the next 7 days';

  @override
  String get xrAtCost => 'at cost';

  @override
  String xrBatchesUnits(String b, String u) {
    return '$b batches, $u units.';
  }

  @override
  String xrExpiredSummary(String b, String u) {
    return '$b batches ($u units) already expired.';
  }

  @override
  String get xrNothingWeek => 'Nothing expires in the next 7 days.';

  @override
  String get xrRange14 => '2 weeks';

  @override
  String get xrRange30 => '30 days';

  @override
  String get xrRange90 => '90 days';

  @override
  String xrExpiringIn(String n) {
    return 'expiring in $n days';
  }

  @override
  String get xrLegendExpired => 'Expired';

  @override
  String get xrLegendWeek => 'Within 7 days';

  @override
  String get xrLegendLater => 'Later';

  @override
  String get xrEarlier => 'Earlier';

  @override
  String get xrToday => 'Today';

  @override
  String xrPlusDays(String n) {
    return '+$n d';
  }

  @override
  String get xrScrubHint => 'Drag across the chart. The list shows that day.';

  @override
  String xrBatchesCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n batches',
      one: '1 batch',
    );
    return '$_temp0';
  }

  @override
  String get xrNoBatchesBar => 'No batches in this period.';

  @override
  String xrChartSemantics(String summary) {
    return 'Expiry chart. $summary';
  }

  @override
  String get xrWhatFirst => 'What to do first';

  @override
  String xrTipRemove(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Remove $n expired batches',
      one: 'Remove 1 expired batch',
    );
    return '$_temp0';
  }

  @override
  String get xrTipRemoveBody => 'before they are sold by mistake.';

  @override
  String xrUnitsCost(String u, String c) {
    return '$u units, $c';
  }

  @override
  String xrTipWont(String name) {
    return '$name will not sell out in time.';
  }

  @override
  String xrTipWontBody(String qty, String days, String rate) {
    return '$qty units, $days days left, you sell about $rate a day.';
  }

  @override
  String xrTipWontNoSales(String qty, String days) {
    return '$qty units, $days days left, no sales in the last 30 days.';
  }

  @override
  String xrTipWontLoss(String n) {
    return 'About $n units will expire';
  }

  @override
  String get xrTipsNone => 'Nothing needs action right now.';

  @override
  String get xrByCategory => 'By category';

  @override
  String xrCatSubCost(String n) {
    return 'Cost of batches expired or expiring in the next $n days';
  }

  @override
  String xrCatSubUnits(String n) {
    return 'Units of batches expired or expiring in the next $n days';
  }

  @override
  String get xrOther => 'Other';

  @override
  String get xrNoCategory => 'No category';

  @override
  String get xrForecastTitle => 'Will it sell in time?';

  @override
  String get xrForecastSub => 'Stock against your sales of the last 30 days';

  @override
  String xrForecastRow(String qty, String days) {
    return '$qty units, $days days left';
  }

  @override
  String xrWillSellExpire(String s, String e) {
    return '$s will sell, $e will expire';
  }

  @override
  String get xrAllWillSell => 'All will sell';

  @override
  String get xrNoSalesNote => 'No sales in the last 30 days';

  @override
  String get xrForecastEmpty => 'No batches are about to expire.';

  @override
  String get xrSeeAll => 'See all batches';

  @override
  String get xrAllBatches => 'All batches';

  @override
  String get xrFilterExpired => 'Expired';

  @override
  String get xrFilterWeek => '7 days';

  @override
  String get xrFilterMonth => '30 days';

  @override
  String get xrDoFirst => 'Do first';

  @override
  String xrShowMore(String n) {
    return 'Show $n more';
  }

  @override
  String xrLeftSelling(int days, String rate) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left · you sell $rate a day',
      one: '1 day left · you sell $rate a day',
      zero: 'Expires today · you sell $rate a day',
    );
    return '$_temp0';
  }

  @override
  String xrLeftNoSales(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left · no sales in 30 days',
      one: '1 day left · no sales in 30 days',
      zero: 'Expires today · no sales in 30 days',
    );
    return '$_temp0';
  }

  @override
  String xrOfWillExpire(String qty) {
    return 'of $qty will expire';
  }

  @override
  String xrWeekPart(String value) {
    return '$value of it in the next 7 days';
  }

  @override
  String xrExpiringTitle(String n) {
    return 'Expiring in $n days';
  }

  @override
  String get xrRemoveWhy => 'Before they are sold by mistake';

  @override
  String xrCatNext(String n, String unit) {
    return 'next $n days, $unit';
  }

  @override
  String get usExpiryNone => 'No date';

  @override
  String get usNotFollowed => 'These units will not be followed';

  @override
  String get usNotFollowedShort => 'Not followed for expiry';

  @override
  String usNewBatch(String n) {
    return 'Makes a new batch of $n';
  }

  @override
  String get usNone => 'None';

  @override
  String get usWeek => '1 week';

  @override
  String get usMonth => '1 month';

  @override
  String get us6Months => '6 months';

  @override
  String get usPickDate => 'Pick date…';

  @override
  String get usOnShelf => 'On the shelf now';

  @override
  String get usNoDated => 'No dated stock yet';

  @override
  String get usOldestFirst => 'oldest first';

  @override
  String usExpiredUnits(String n) {
    String _temp0 = intl.Intl.selectLogic(n, {
      '1': '1 unit has expired',
      'other': '$n units have expired',
    });
    return '$_temp0';
  }

  @override
  String usFill(String n) {
    return 'Fill $n';
  }

  @override
  String get usTakeOff => 'Take them off the shelf';

  @override
  String get usComesOut => 'Comes out of';

  @override
  String get usNoDateStock => 'Without a date';

  @override
  String pcSoonest(String date) {
    return 'Soonest $date';
  }

  @override
  String pcExpiredUnits(String n) {
    String _temp0 = intl.Intl.selectLogic(n, {
      '1': '1 unit expired',
      'other': '$n units expired',
    });
    return '$_temp0';
  }

  @override
  String get pcBatchesTitle => 'Batches';

  @override
  String get xrSecWeek => 'This week';

  @override
  String get xrSecMonth => 'This month';

  @override
  String get xrNoneExpired => 'Nothing expired on the shelf';

  @override
  String get xrWorkedOut =>
      'Worked out from your stock: the oldest is sold first.';

  @override
  String xrRemoveAsk(String n, String name) {
    return 'Remove $n × $name from stock?';
  }

  @override
  String xrRemoved(String n) {
    return 'Removed $n';
  }

  @override
  String get xrDetails => 'Details';

  @override
  String get xrUnitsWord => 'units';

  @override
  String xrBatchOn(String date) {
    return 'Batch $date';
  }

  @override
  String get xrNoBatches => 'No batches match.';

  @override
  String get rpPeriodToday => 'today';

  @override
  String get rpPeriodYesterday => 'yesterday';

  @override
  String get rpPeriodWeek => 'this week';

  @override
  String get rpPeriodMonth => 'this month';

  @override
  String get rpPeriodRange => 'in this range';

  @override
  String rpHeadNet(String period) {
    return 'Net sales $period';
  }

  @override
  String rpHeadCount(String period) {
    return 'Sales $period';
  }

  @override
  String get rpVsYesterday => 'vs yesterday';

  @override
  String get rpVsDayBefore => 'vs the day before';

  @override
  String get rpVsLastWeek => 'vs last week';

  @override
  String get rpVsLastMonth => 'vs last month';

  @override
  String get rpVsPrevious => 'vs the previous period';

  @override
  String get rpSalesWord => 'sales';

  @override
  String rpSalesOnly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sales',
      one: '1 sale',
    );
    return '$_temp0';
  }

  @override
  String get rpLegendThis => 'This period';

  @override
  String get rpLegendLast => 'Last period';

  @override
  String rpChartSemantics(String value) {
    return 'Sales chart. $value';
  }

  @override
  String get rpStoodOut => 'What stood out';

  @override
  String rpInsBestDayLead(String day) {
    return '$day was your best day';
  }

  @override
  String rpInsBestDayRest(String pct) {
    return ', $pct% above a usual day.';
  }

  @override
  String rpInsRefundsUp(String pct) {
    return 'Returns rose $pct%';
  }

  @override
  String rpInsRefundsDown(String pct) {
    return 'Returns fell $pct%';
  }

  @override
  String get rpInsRefundsNew => 'Returns appeared';

  @override
  String rpInsRefundsMoney(String amount, String count) {
    return ': $amount from $count returns.';
  }

  @override
  String rpInsRefundsCount(String count) {
    return ': $count returns.';
  }

  @override
  String rpInsPeakLead(String from, String to) {
    return 'Busiest hours: $from to $to';
  }

  @override
  String rpInsPeakRest(String pct) {
    return '. They brought $pct% of the sales.';
  }

  @override
  String get rpWhereMoney => 'Where the money came from';

  @override
  String get rpWhereSales => 'How the sales were paid';

  @override
  String rpPaySub(String net, String gross) {
    return '$net net · $gross gross';
  }

  @override
  String get rpBestSellers => 'Best sellers';

  @override
  String get rpBySales => 'By sales value';

  @override
  String get rpByQty => 'By quantity';

  @override
  String get rpSeeAllProducts => 'See all products';

  @override
  String get rpAllProducts => 'All products';

  @override
  String get rpSearchProducts => 'Search products';

  @override
  String get rpSortValue => 'By value';

  @override
  String get rpSortQty => 'By quantity';

  @override
  String get rpSlowMovers => 'Slow movers';

  @override
  String get rpSlowNote => 'The lowest sellers among the products that sold.';

  @override
  String get rpNoProductMatch => 'No product matches';

  @override
  String rpPeakSub(String from, String to, String pct) {
    return 'Peak: $from to $to, $pct% of sales';
  }

  @override
  String rpBusiestDaySub(String day) {
    return 'Busiest day: $day';
  }

  @override
  String rpUpdatedOffline(String time) {
    return 'Updated $time, offline';
  }

  @override
  String get rsTitle => 'Share report';

  @override
  String get rsFailed => 'Could not prepare the report. Try again.';

  @override
  String get rsCountVariance => 'Count differences';

  @override
  String rsMoreLines(String n) {
    return '+$n more';
  }

  @override
  String get sfShareSummary => 'Share summary';

  @override
  String get nfUnread => 'Unread';

  @override
  String get nfYesterday => 'Yesterday';

  @override
  String get nfRead => 'Read';

  @override
  String get imgNewImageSelected => 'New image selected';

  @override
  String get imgCurrentImage => 'Current image';

  @override
  String get imgChange => 'Change';

  @override
  String get imgRemoveImage => 'Remove image';

  @override
  String get imgChooseFromGallery => 'Choose from gallery';

  @override
  String get imgTakePhoto => 'Take photo';

  @override
  String get imgCameraPermissionRequired =>
      'Camera permission is required to take a photo.';

  @override
  String get imgPhotoPermissionRequired =>
      'Photo permission is required to choose an image.';

  @override
  String get imgCameraAccessNeededTitle => 'Camera Access Needed';

  @override
  String get imgPhotoAccessNeededTitle => 'Photo Access Needed';

  @override
  String get imgCameraAccessNeededMessage =>
      'Please enable camera access in Settings so you can take product and category photos.';

  @override
  String get imgPhotoAccessNeededMessage =>
      'Please enable photo access in Settings so you can upload product and category images.';

  @override
  String get imgPickerFailed =>
      'Could not open image picker. Please try again.';

  @override
  String get scanTorch => 'Torch';

  @override
  String get scanPermissionNeededTitle => 'Camera permission needed';

  @override
  String get scanPermissionNeededMessage =>
      'Please allow camera permission to scan product barcodes.';

  @override
  String get scanAllowCamera => 'Allow Camera';

  @override
  String get scanPermissionDisabledTitle => 'Camera permission disabled';

  @override
  String get scanPermissionDisabledMessage =>
      'Open settings and enable camera permission for AmanaPOS.';

  @override
  String get scanRestrictedTitle => 'Camera restricted';

  @override
  String get scanRestrictedMessage =>
      'Camera access is restricted on this device.';

  @override
  String get scanPlaceBarcodeHint => 'Place the barcode inside the frame';

  @override
  String get bsLogoChange => 'Change logo';

  @override
  String get bsLogoAdd => 'Add logo';

  @override
  String get bkRemoveBody => 'Bankak sales will stop showing this account.';

  @override
  String get mrShopRowHint => 'Name, logo and tax';

  @override
  String get mrBankakHint => 'Where customers send money';

  @override
  String mrOpenWith(String kind) {
    return 'Open with $kind';
  }

  @override
  String get mrOpenWithHint => 'No need to type your PIN';

  @override
  String syHeroHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count need your help',
      one: '1 needs your help',
    );
    return '$_temp0';
  }

  @override
  String get syHeroHelpBody => 'Read why below, then choose what to do.';

  @override
  String syHeroWaiting(int count) {
    return '$count waiting to be sent';
  }

  @override
  String get syHeroSafe => 'They are safe on this phone.';

  @override
  String get syHeroOffline => 'No internet. They are safe on this phone.';

  @override
  String get syHeroSendingBody => 'You can keep selling.';

  @override
  String get syHeroSignInBody => 'Your unsent work is safe on this phone.';

  @override
  String get syHeroOtherAccount => 'Another account still has unsent work.';

  @override
  String get syGroupHelp => 'Needs your help';

  @override
  String get syGroupPhotos => 'Photos not sent';

  @override
  String get syGroupOtherAccount => 'From another account';

  @override
  String get syNothingRemovedFoot =>
      'Nothing is removed unless you choose it and confirm.';

  @override
  String get prnMine => 'My printer';

  @override
  String get prnReady => 'Ready to print';

  @override
  String get prnOffHint => 'Turn the printer on, then tap Connect.';

  @override
  String get prnNearby => 'Printers nearby';

  @override
  String get prnTapConnect => 'Tap Connect next to your printer.';

  @override
  String get prnFindMine => 'Find my printer';

  @override
  String get prnCableHint => 'For printers that do not use Bluetooth';

  @override
  String get prnAddress => 'Printer address';

  @override
  String get prnPleaseWait => 'Please wait';

  @override
  String get shNoSalesTitle => 'No sales yet';

  @override
  String get shNoSalesBody => 'Sales you make will show here.';

  @override
  String get rtWhy => 'Why? (optional)';

  @override
  String get rtDamaged => 'Damaged';

  @override
  String get rtWrongItem => 'Wrong item';

  @override
  String get rtChangedMind => 'Changed mind';

  @override
  String get rtOther => 'Other';

  @override
  String get rtMoneyBack => 'Money goes back';

  @override
  String get rtCashDrawer => 'Cash drawer';

  @override
  String get cuChipAll => 'All';

  @override
  String cuOwesChip(int count) {
    return 'Owes · $count';
  }

  @override
  String get cuOwesTitle => 'Customers owe you';

  @override
  String cuOwesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count customers',
      one: '1 customer',
    );
    return '$_temp0 · from this phone\'s records';
  }

  @override
  String get cuOwesTag => 'owes';

  @override
  String cuOwesDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Owes for $count days',
      one: 'Owes for 1 day',
      zero: 'Owes since today',
    );
    return '$_temp0';
  }

  @override
  String cuOwesNowDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Owes now · $count days',
      one: 'Owes now · 1 day',
      zero: 'Owes now · since today',
    );
    return '$_temp0';
  }

  @override
  String get cuReminder => 'Send reminder on WhatsApp';

  @override
  String cuReminderText(String name, String shop, String amount) {
    return 'Hello $name, your balance at $shop is $amount. Thank you.';
  }

  @override
  String get cuBought => 'Bought in total';

  @override
  String get cuLastVisit => 'Last visit';

  @override
  String get cuPurchases => 'Purchases';

  @override
  String get cuSeeAll => 'See all';

  @override
  String get cuPayments => 'Payments';

  @override
  String get cuPaidCash => 'Paid in cash';

  @override
  String get cuPaidBankak => 'Paid by Bankak';

  @override
  String cuByUser(String date, String name) {
    return '$date · by $name';
  }

  @override
  String get cuDetails => 'Details';

  @override
  String cuNewSale(String name) {
    return 'New sale for $name';
  }

  @override
  String get cuNoPurchases => 'No purchases yet';

  @override
  String cuNoPurchasesBody(String name) {
    return 'Sales you make for $name show here.';
  }

  @override
  String get cuSaveFailed => 'Could not save this customer to the server.';

  @override
  String get cuTryAgain => 'Try again';

  @override
  String cuDuplicate(String name) {
    return '$name already has this number.';
  }

  @override
  String get cuOpen => 'Open';

  @override
  String get cuDiscardTitle => 'Discard changes?';

  @override
  String get cuDiscardBody => 'What you typed will be lost.';

  @override
  String get cuDiscard => 'Discard';

  @override
  String get cuKeepEditing => 'Keep editing';

  @override
  String get rpDay => 'Day';

  @override
  String get rpWeekShort => 'Week';

  @override
  String get rpMonthShort => 'Month';

  @override
  String get rpEarlier => 'Earlier';

  @override
  String get rpLater => 'Later';

  @override
  String rpTodayDate(Object date) {
    return 'Today, $date';
  }

  @override
  String rpYesterdayDate(Object date) {
    return 'Yesterday, $date';
  }

  @override
  String get rpVsWeekBefore => 'vs the week before';

  @override
  String get rpVsMonthBefore => 'vs the month before';

  @override
  String rpVsYesterdayBy(Object time) {
    return 'vs yesterday by $time';
  }

  @override
  String get rpNetSalesCount => 'Sales';

  @override
  String get rpMoney => 'The money';

  @override
  String get rpSalesLine => 'Sales';

  @override
  String get rpReturnsLine => 'Returns';

  @override
  String get rpNetLine => 'Net';

  @override
  String rpTaxIncluded(Object amount) {
    return 'Tax collected: $amount';
  }

  @override
  String get rpPayNotRecorded => 'Method not recorded';

  @override
  String rpMoreThan(Object amount) {
    return '$amount more';
  }

  @override
  String rpLessThan(Object amount) {
    return '$amount less';
  }

  @override
  String rpNegativeExplain(Object amount) {
    return 'Returns exceeded sales by $amount during this period.';
  }

  @override
  String get rpReceived => 'Received from sales';

  @override
  String get rpRefundedLine => 'Refunded';

  @override
  String get rpNetMovement => 'Net';

  @override
  String get rpPayShareNote =>
      'Share of what customers paid for sales, before refunds';

  @override
  String get rpAvgNote => 'Average per sale before returns';

  @override
  String get rpOnAccountNote =>
      'On account is credit given, not money collected';

  @override
  String get rpPayDetailTitle => 'How this figure adds up';

  @override
  String get rpSeeTheSales => 'See the sales';

  @override
  String get rpSeeTheReturns => 'See the returns';

  @override
  String get rpProfitTitle => 'Gross profit';

  @override
  String get rpProfitSub =>
      'Sales minus what the goods cost you. Not the shop\'s net profit.';

  @override
  String get rpProfitSalesLine => 'Sales with a known cost';

  @override
  String get rpCostOfGoods => 'Cost of goods sold';

  @override
  String get rpMarginLine => 'Profit margin';

  @override
  String rpProfitCoverage(Object pct) {
    return 'Cost is known for $pct% of sales. The rest is not counted, not assumed free.';
  }

  @override
  String get rpCollectTitle => 'Money collected';

  @override
  String get rpCollectSub => 'What actually came in, apart from credit';

  @override
  String get rpCollectSales => 'Paid for sales, after returns';

  @override
  String get rpCollectRepay => 'Debt repayments';

  @override
  String get rpCollectTotal => 'Total collected';

  @override
  String get rpCollectCredit => 'Sold on credit';

  @override
  String get rpCollectWriteOff => 'Debt written off';

  @override
  String get rpCollectOwed => 'Owed to you now';

  @override
  String get rpCollectOwedNote =>
      'Today\'s balance, not the balance at the end of this period.';

  @override
  String rpCollectRepayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count repayments',
      one: '1 repayment',
    );
    return '$_temp0';
  }

  @override
  String get rpUnsoldNever => 'Never sold';

  @override
  String rpUnsoldDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Last sold $_temp0 ago';
  }

  @override
  String get rpUnsoldNoTrack => 'Stock not tracked';

  @override
  String get rpUnsoldOut => 'Out of stock';

  @override
  String rpUnsoldStock(Object qty) {
    return 'In stock: $qty';
  }

  @override
  String rpUnsoldValue(Object amount) {
    return 'worth $amount at cost';
  }

  @override
  String get rpStockTitle => 'Stock to watch';

  @override
  String get rpStockNow => 'Right now, not for the days above';

  @override
  String rpStockNeeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products are low or out',
      one: '1 product is low or out',
    );
    return '$_temp0';
  }

  @override
  String rpStockOut(int count) {
    return '$count out of stock';
  }

  @override
  String rpStockNegative(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products have a count below zero',
      one: '1 product has a count below zero',
    );
    return '$_temp0';
  }

  @override
  String get rpHowPaid => 'How customers paid';

  @override
  String get rpNoSalesYet => 'No sales yet today';

  @override
  String rpYesterdaySold(Object amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sales',
      one: '1 sale',
    );
    return 'Yesterday you sold $amount in $_temp0.';
  }

  @override
  String get rpSeeYesterday => 'See yesterday';

  @override
  String get rpUncategorized => 'Uncategorized';

  @override
  String get rpSoldNothing => 'Sold nothing';

  @override
  String get rpNothingUnsold => 'Every product sold something';

  @override
  String rpSeeAllCount(Object count) {
    return 'See all $count products';
  }

  @override
  String get rpReadErrorBody => 'Could not read your sales on this phone.';

  @override
  String rpLastSynced(Object time) {
    return 'Last synced $time';
  }

  @override
  String rpWaitingUpload(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes waiting to upload',
      one: '1 change waiting to upload',
    );
    return '$_temp0';
  }

  @override
  String get rpLast7 => 'Last 7 days';

  @override
  String get rpLastMonth => 'Last month';

  @override
  String rpFromOneSale(String avg) {
    return 'From 1 sale · average $avg';
  }

  @override
  String get caAddProducts => 'Add products';

  @override
  String caAddTo(String name) {
    return 'Add to $name';
  }

  @override
  String get caNewProduct => 'New product';

  @override
  String caInCategory(String category) {
    return 'In $category';
  }

  @override
  String get caNoCategory => 'No category';

  @override
  String caMoveHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Move $count products here',
      one: 'Move 1 product here',
    );
    return '$_temp0';
  }

  @override
  String get caMoved => 'Products moved';

  @override
  String get caNothingToAdd => 'No other products';

  @override
  String get caEmptyTitle => 'No products yet';

  @override
  String get caEmptyBody =>
      'Move products you already have, or make a new one.';

  @override
  String get caAbout => 'About';

  @override
  String caDeleteAsk(String name) {
    return 'Delete $name?';
  }

  @override
  String caDeleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'It has $count products. Choose where they go.',
      one: 'It has 1 product. Choose where it goes.',
    );
    return '$_temp0';
  }

  @override
  String get caMoveTo => 'Move them to';

  @override
  String get caMoveDelete => 'Move and delete';

  @override
  String get caDeleteKeep => 'Delete, keep them without a category';

  @override
  String get tmPhoneLocked =>
      'The phone number is how they sign in. It cannot be changed: add a new member instead.';

  @override
  String get tmNotSignedIn => 'Has not signed in yet';

  @override
  String get tmNotSignedInBody => 'Send them how to sign in.';

  @override
  String get tmSendSteps => 'Send sign-in steps';

  @override
  String tmSignSteps(String name, String shop, String phone) {
    return 'Hello $name, you are on the team at $shop. Open the Amana app and sign in with $phone. A code will be sent to this number.';
  }

  @override
  String get tmDeactivateFoot =>
      'They are signed out and cannot sign in. Their sales stay in history.';

  @override
  String get tmAddFoot =>
      'They sign in with a code sent to this phone. No password to set.';

  @override
  String tmAdded(String name) {
    return '$name is added';
  }

  @override
  String get tmSendWhatsApp => 'Send on WhatsApp';

  @override
  String get tlTitle => 'Desktop tills';

  @override
  String tlCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linked',
      one: '1 linked',
    );
    return '$_temp0';
  }

  @override
  String get tlLink => 'Link a till';

  @override
  String get tlShiftOpen => 'Shift open';

  @override
  String tlSynced(String ago) {
    return 'Synced $ago';
  }

  @override
  String tlNotSyncedDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Not synced for $count days',
      one: 'Not synced for 1 day',
    );
    return '$_temp0';
  }

  @override
  String get tlNeverSynced => 'Not synced yet';

  @override
  String get tlAgoNow => 'just now';

  @override
  String tlAgoMin(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n min ago',
      one: '1 min ago',
    );
    return '$_temp0';
  }

  @override
  String tlAgoHour(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n h ago',
      one: '1 h ago',
    );
    return '$_temp0';
  }

  @override
  String tlSales24(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sales in 24 h',
      one: '1 sale in 24 h',
    );
    return '$_temp0';
  }

  @override
  String get tlStep1 => 'Open Amana POS on the computer';

  @override
  String get tlStep2 => 'Open “Link to dashboard” there';

  @override
  String get tlStep3 => 'Press “Link a till” below and type the code into it';

  @override
  String get tlSalesDay => 'Sales, last 24 h';

  @override
  String get tlLastSale => 'Last sale';

  @override
  String get tlShift => 'Shift';

  @override
  String get tlOpen => 'Open';

  @override
  String get tlClosed => 'Closed';

  @override
  String get tlLinkedBy => 'Linked by';

  @override
  String get tlLinkedOn => 'Linked on';

  @override
  String get tlVersion => 'App version';

  @override
  String get tlRename => 'Rename';

  @override
  String get tlRemove => 'Remove this till';

  @override
  String get tlOwnerOnly => 'Owner only.';

  @override
  String tlRemoveAsk(String name) {
    return 'Remove $name?';
  }

  @override
  String tlRemoveBody(String last) {
    return 'Its next sync is refused and it is signed out. $last Sales it has not sent yet may be lost. Sales already sent stay in your reports.';
  }

  @override
  String tlLastSynced(String ago) {
    return 'It last synced $ago.';
  }

  @override
  String get tlRemoveConfirm => 'Remove till';

  @override
  String get tlRemoved => 'Till removed';

  @override
  String get tlRenamed => 'Till renamed';

  @override
  String get tlFailed => 'Could not change the till. Try again.';

  @override
  String get tlLoadError => 'Could not load the tills';

  @override
  String get tlOffline =>
      'Linked tills need a connection. Connect and try again.';

  @override
  String get tlCodeTitle => 'Type this code on the computer';

  @override
  String get tlCodeSub =>
      'In the “Link to dashboard” window, under the picture';

  @override
  String get tlCodeTyped => 'Code typed';

  @override
  String get tlConnected => 'Computer connected';

  @override
  String tlNamedConnected(String name) {
    return '$name connected';
  }

  @override
  String get tlFinish => 'Finish the setup on the computer';

  @override
  String get tlStepLinked => 'Linked';

  @override
  String get tlKeepOpen => 'Keep this screen open';

  @override
  String get tlLinkedSub => 'It now sells with your products and stock.';

  @override
  String get tlJustLinked => 'Just linked';

  @override
  String get caSearch => 'Search products';

  @override
  String nfUnreadCount(int count) {
    return '$count unread';
  }

  @override
  String get nfOpenProduct => 'Open product';

  @override
  String get nfReviewExpiring => 'Review expiring items';

  @override
  String get nfAllRead => 'All read';

  @override
  String get appName => 'AmanaPOS';

  @override
  String get exitAppTitle => 'Close AmanaPOS?';

  @override
  String fxPromptTitle(String currency) {
    return 'Today’s $currency rate';
  }

  @override
  String fxLastYesterday(String rate) {
    return 'Last confirmed yesterday at $rate';
  }

  @override
  String fxLastOn(String date, String rate) {
    return 'Last confirmed $date at $rate';
  }

  @override
  String get fxLastNone => 'No rate confirmed yet';

  @override
  String fxPer(String currencyLong) {
    return '1 $currencyLong =';
  }

  @override
  String fxChangeUpYesterday(String pct) {
    return '$pct% higher than yesterday';
  }

  @override
  String fxChangeDownYesterday(String pct) {
    return '$pct% lower than yesterday';
  }

  @override
  String fxChangeUpLast(String pct) {
    return '$pct% higher than the last rate';
  }

  @override
  String fxChangeDownLast(String pct) {
    return '$pct% lower than the last rate';
  }

  @override
  String get fxChangeSame => 'Same as the last rate';

  @override
  String get fxRateTooHigh => 'That rate looks too high. Please check it.';

  @override
  String get fxRateBad => 'Enter a rate above 0.';

  @override
  String get fxWhatChanges => 'What changes';

  @override
  String get fxProductsNewPrice => 'Products with a new price';

  @override
  String fxStockValue(String local) {
    return 'Stock cost value ($local)';
  }

  @override
  String get fxLeaveOut => 'Leave some out this time';

  @override
  String get fxNone => 'None';

  @override
  String fxLeftOut(String count) {
    return '$count left out';
  }

  @override
  String get fxApply => 'Apply new prices';

  @override
  String get fxNotNow => 'Not now';

  @override
  String fxApplied(String count) {
    return 'Prices updated for $count products';
  }

  @override
  String get fxLeaveOutTitle => 'Leave out';

  @override
  String get fxDone => 'Done';

  @override
  String fxDoneLeft(String count) {
    return 'Done · $count left out';
  }

  @override
  String get fxLeaveOutIntro =>
      'These keep their current price this time only. Tomorrow they follow the rate again.';

  @override
  String get fxTabCategories => 'Categories';

  @override
  String get fxTabProducts => 'Products';

  @override
  String fxProductsCount(String count) {
    return '$count products';
  }

  @override
  String get fxNeverFollows => 'Never follows the rate (set in the category)';

  @override
  String get fxNewerTitle => 'A newer rate was used';

  @override
  String fxNewerBody(String rate) {
    return 'Another device confirmed $rate while this phone was offline. Your prices now follow $rate.';
  }

  @override
  String get fxRejectedTitle => 'Rate not saved';

  @override
  String get fxRejNotEnabled => 'Dollar pricing is turned off.';

  @override
  String get fxRejForbidden => 'Only owners and managers can set the rate.';

  @override
  String get fxRejCurrency => 'The pricing currency was changed.';

  @override
  String get fxRejInvalid =>
      'That rate was not valid. Please check it and try again.';

  @override
  String get fxDismiss => 'OK';

  @override
  String fxFollow(String currency) {
    return 'Price follows the $currency';
  }

  @override
  String get fxFollowHelp => 'Price moves when you confirm the daily rate';

  @override
  String fxCostIn(String currencyLongPlural) {
    return 'Cost in $currencyLongPlural';
  }

  @override
  String get fxProfit => 'Profit';

  @override
  String fxProfitSetOn(String pct) {
    return 'Profit $pct% is set on this product.';
  }

  @override
  String fxProfitFromCategory(String pct, String name) {
    return 'Using $pct% from the category “$name”. Type a number here to use a different one for this product.';
  }

  @override
  String fxProfitFromShop(String pct) {
    return 'Using $pct% from the shop setting. Type a number here to use a different one for this product.';
  }

  @override
  String fxProfitSame(String name) {
    return 'Same as $name';
  }

  @override
  String get fxProfitSameShop => 'Same as shop';

  @override
  String get fxSelling => 'Selling price';

  @override
  String get fxCostPriceLbl => 'Cost price';

  @override
  String fxCalc(String rate) {
    return 'Worked out from today’s rate, $rate. To type a price yourself, turn the switch off.';
  }

  @override
  String fxManual(String currency) {
    return 'This price stays until you change it. It does not move with the $currency.';
  }

  @override
  String fxNoRate(String currency) {
    return 'No $currency rate has been confirmed yet. Confirm today’s rate and this price fills in.';
  }

  @override
  String fxNoRateNew(String currency) {
    return 'Confirm today’s rate first, then add a product that follows the $currency.';
  }

  @override
  String fxSectionTitle(String currencyTitle, String currency) {
    return '$currencyTitle pricing';
  }

  @override
  String fxCatShopDefault(String pct) {
    return 'Same as shop ($pct%)';
  }

  @override
  String fxCatHelp(String currency) {
    return 'Applies to every product here that follows the $currency, unless the product has its own profit.';
  }

  @override
  String get fxDontFollow => 'Don’t follow the rate';

  @override
  String fxDontFollowHelp(String currency) {
    return 'Products here keep the price you typed, whatever the $currency does';
  }

  @override
  String get fxNotUsed => 'Not used';

  @override
  String fxSettingsTitle(String currencies) {
    return 'Price in $currencies';
  }

  @override
  String get fxOn => 'On';

  @override
  String get fxOff => 'Off';

  @override
  String get fxToday => 'Today';

  @override
  String fxRateRow(String currencyTitle, String currency) {
    return '$currencyTitle rate';
  }

  @override
  String fxConfirmedBy(String time, String name) {
    return 'Confirmed today $time by $name';
  }

  @override
  String fxConfirmedToday(String time) {
    return 'Confirmed today $time';
  }

  @override
  String fxConfirmedOn(String date) {
    return 'Confirmed $date';
  }

  @override
  String get fxNotConfirmed => 'Not confirmed yet';

  @override
  String get fxHistory => 'Rate history';

  @override
  String get fxRules => 'Rules';

  @override
  String get fxMoneyYouPriceIn => 'Money you price in';

  @override
  String get fxUsualProfit => 'Usual profit';

  @override
  String get fxRoundTo => 'Round to';

  @override
  String get fxRounding => 'Rounding';

  @override
  String get fxNearest => 'Nearest';

  @override
  String get fxUp => 'Up';

  @override
  String get fxOffNote =>
      'Prices stay exactly as they are and you can type them again. If you turn this on later, nothing changes until you confirm the next rate.';

  @override
  String fxChangeNote(String currency) {
    return 'Changing profit or rounding reprices every product that follows the $currency.';
  }

  @override
  String get fxCouldNotSave => 'Could not save';

  @override
  String get fxPickCurrency => 'Choose a currency';

  @override
  String get fxHistTitle => 'Rate history';

  @override
  String get fxStatusApplied => 'Applied';

  @override
  String get fxStatusReplaced => 'Replaced by newer';

  @override
  String get fxStatusNotSaved => 'Not saved';

  @override
  String get fxStatusPending => 'Waiting to send';

  @override
  String get fxHistProducts => 'products';

  @override
  String get fxFromPhone => 'Phone';

  @override
  String get fxFromDashboard => 'Dashboard';

  @override
  String get fxHistFoot =>
      'Not saved: dollar pricing was off, or the person was not allowed to set the rate.';

  @override
  String get fxHistEmpty => 'No rates yet';

  @override
  String fxHistToday(String time) {
    return 'Today $time';
  }

  @override
  String fxHistYesterday(String time) {
    return 'Yesterday $time';
  }

  @override
  String get lsGroup => 'Selling by weight';

  @override
  String get lsSettingTitle => 'Sell by weight and amount';

  @override
  String get lsSettingHint =>
      'Products measured in kg can be sold by weight or for a set amount';

  @override
  String get lsPackTitle => 'Price from the sack';

  @override
  String get lsPackSize => 'Sack size';

  @override
  String get lsPackCost => 'Sack cost';

  @override
  String get lsPackProfit => 'Profit';

  @override
  String get lsPackFooter =>
      'Fill in the sack size, what you paid and your profit. The price and cost per kg are set for you.';

  @override
  String get lsExamples => 'What it means';

  @override
  String get lsExKg => '1 kg';

  @override
  String get lsExHalfKg => 'Half a kg';

  @override
  String get lsEx15g => '15 g';

  @override
  String lsExBuys(String amount) {
    return 'For $amount';
  }

  @override
  String get lsExProfit => 'Profit per sack';

  @override
  String get lsUnitG => 'g';

  @override
  String get lsUnitKg => 'kg';

  @override
  String get lsByAmount => 'By amount';

  @override
  String get lsByWeight => 'By weight';

  @override
  String get lsPaidLabel => 'Amount the customer pays';

  @override
  String get lsWeightLabel => 'Weight the customer asks for';

  @override
  String get lsPutOnScale => 'Put on the scale';

  @override
  String get lsAskCustomer => 'Ask the customer for';

  @override
  String lsPricePerKg(String price) {
    return 'Per kg $price';
  }

  @override
  String get lsAddToCart => 'Add to cart';

  @override
  String lsAddToCartAmt(String amount) {
    return 'Add to cart · $amount';
  }

  @override
  String lsUpdateAmt(String amount) {
    return 'Update · $amount';
  }

  @override
  String get lsNoPrice => 'Set a price per kg for this product first';

  @override
  String lsOnlyLeft(String kg) {
    return 'Only $kg left';
  }

  @override
  String get lsChipQuarter => 'Quarter kg';

  @override
  String get lsChipHalf => 'Half kg';

  @override
  String get lsChipKg => '1 kg';

  @override
  String get lsChip50 => '50 g';

  @override
  String get lsChip100 => '100 g';

  @override
  String get lsEdit => 'Edit';

  @override
  String get lsTapToEdit => 'Tap to change';

  @override
  String get lsSoldByWeight => 'Sold by weight';

  @override
  String get lsSoldByWeightHint =>
      'Price is per kg. Sell by weight or for a set amount.';

  @override
  String get lsPriceKgLabel => 'Price per kg';

  @override
  String get p3LookupFailedTitle => 'Couldn\'t check this category';

  @override
  String p3LookupFailedBody(String name) {
    return 'We couldn\'t read the products in \"$name\", so nothing was deleted. Try again.';
  }

  @override
  String get p3DiscardTitle => 'Discard changes?';

  @override
  String get p3DiscardBody => 'What you entered has not been saved.';

  @override
  String get p3ContinueEditing => 'Continue editing';

  @override
  String get p3DiscardChanges => 'Discard changes';

  @override
  String p3MatchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matching products',
      one: '1 matching product',
    );
    return '$_temp0';
  }

  @override
  String p3InactiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count inactive products',
      one: '1 inactive product',
    );
    return '$_temp0';
  }

  @override
  String get p3NoMatchingProducts => 'No matching products';

  @override
  String get p3ClearFilters => 'Clear filters';

  @override
  String get p3MoveNotice =>
      'A product belongs to one category. Selecting it here moves it out of its current one.';

  @override
  String get p3MoveFailed => 'No product was moved. Try again.';

  @override
  String get p3CostAndProfit => 'Cost and profit';

  @override
  String get p3Cost => 'Purchase cost';

  @override
  String get p3ExpectedProfit => 'Expected profit per unit';

  @override
  String get p3Margin => 'Profit margin';

  @override
  String get p3Markup => 'Markup on cost';

  @override
  String get p3BelowCost => 'The selling price is below the cost.';

  @override
  String get p3ProfitNote =>
      'Estimated from today\'s prices. Real profit changes with discounts and with the cost at the time of sale.';

  @override
  String p3FxRoundNearest(String step) {
    return 'The price is rounded to the nearest $step.';
  }

  @override
  String p3FxRoundUp(String step) {
    return 'The price is rounded up to the next $step.';
  }

  @override
  String get p3Pricing => 'Pricing';

  @override
  String get p3PricingManual => 'Typed by hand';

  @override
  String get p3PricingLinked => 'Follows the dollar';

  @override
  String get p3CostForeign => 'Cost in dollars';

  @override
  String p3Products(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products',
      one: '1 product',
      zero: 'No products',
    );
    return '$_temp0';
  }

  @override
  String get p3Stock => 'Stock';

  @override
  String get p3StockAll => 'All stock levels';

  @override
  String get p3StockLow => 'Low stock';

  @override
  String get p3StockOut => 'Out of stock';

  @override
  String get p3StockUntracked => 'Not tracked';

  @override
  String get p3Sort => 'Sort';

  @override
  String get p3SortName => 'Name';

  @override
  String get p3SortNewest => 'Newest first';

  @override
  String get p3SortPriceLow => 'Price: low to high';

  @override
  String get p3SortPriceHigh => 'Price: high to low';

  @override
  String get p3SortStockLow => 'Lowest stock first';

  @override
  String get p3CategorySearchHint => 'Search categories';

  @override
  String get p3NoMatchingCategories => 'No matching categories';

  @override
  String get p3NoMatchingCategoriesBody => 'Try a different name.';

  @override
  String get p3DeleteProductBody =>
      'It disappears from Sell and your catalog. Past sales and receipts keep their records.';

  @override
  String p3DeleteProductStock(String qty) {
    return 'It still has $qty in stock. That stock count is removed with it.';
  }

  @override
  String get p3PackCostPerKg => 'Cost per kg';

  @override
  String get p3PackPricePerKg => 'Price per kg';

  @override
  String get p3PackApplied =>
      'These two values are copied into Cost price and Price below. Edit them there if you want a different figure.';

  @override
  String get p3PackInvalid =>
      'Enter a sack size and a sack cost above zero to see the price per kg.';

  @override
  String p3Categories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories',
      one: '1 category',
      zero: 'No categories',
    );
    return '$_temp0';
  }

  @override
  String get p3ClearSearch => 'Clear search';

  @override
  String get skNegative => 'Negative stock';

  @override
  String skBelowZero(String n) {
    return '$n below zero';
  }

  @override
  String get skCheckBalance => 'Check stock balance';

  @override
  String get skNegativeWhy =>
      'Sales may have gone through before stock was added, a delivery may be missing, or an earlier correction may be wrong. Count the shelf to fix the balance.';

  @override
  String get stNegativeChip => 'Negative';

  @override
  String get unitPcs => 'pcs';

  @override
  String get unitKg => 'kg';

  @override
  String get unitG => 'g';

  @override
  String get unitL => 'L';

  @override
  String get unitMl => 'ml';

  @override
  String get unitM => 'm';

  @override
  String get unitBox => 'box';

  @override
  String get unitPack => 'pack';

  @override
  String get unitDozen => 'dozen';

  @override
  String get usRecorded => 'Recorded stock';

  @override
  String get usCountedQty => 'Counted quantity';

  @override
  String get usCurrentQty => 'Current quantity';

  @override
  String get usNewQty => 'New quantity';

  @override
  String get usDifference => 'Difference';

  @override
  String get usAdding => 'Adding';

  @override
  String get usRemoving => 'Removing';

  @override
  String get usMoving => 'Moving';

  @override
  String get usCountEnter => 'Enter the quantity you counted';

  @override
  String get usCountNegativeHint =>
      'The recorded balance is below zero. Count what is on the shelf: your count replaces the recorded balance.';

  @override
  String get usCountConfirmTitle => 'Confirm this correction';

  @override
  String usCountConfirmBody(String recorded, String counted, String diff) {
    return 'Recorded: $recorded. Counted: $counted. Stock will change by $diff and become $counted.';
  }

  @override
  String get usCountConfirmAction => 'Apply correction';

  @override
  String get scResumeTitle => 'Resume your count?';

  @override
  String scResumeBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'You counted $n products and left.',
      one: 'You counted 1 product and left.',
    );
    return '$_temp0 Your numbers are saved on this phone. Stock has not changed.';
  }

  @override
  String get scResume => 'Resume count';

  @override
  String get scStartOver => 'Start a new count';

  @override
  String scResumeSkipped(String n) {
    return '$n products were left out because they are no longer available.';
  }

  @override
  String scProgress(String counted, String total) {
    return '$counted of $total counted';
  }

  @override
  String scProgressDiff(String n) {
    return '$n differ';
  }

  @override
  String scProgressInvalid(String n) {
    return '$n need correcting';
  }

  @override
  String scStockMoved(String n) {
    return 'now $n';
  }

  @override
  String get scDraftSaved => 'Count saved. Open Count again to resume it.';

  @override
  String get scIncreasing => 'Going up';

  @override
  String get scDecreasing => 'Going down';

  @override
  String get scByUnit => 'By unit';

  @override
  String skTrackedCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n products with tracked stock',
      one: '1 product with tracked stock',
    );
    return '$_temp0';
  }

  @override
  String skAttentionCount(int n) {
    return '$n need attention';
  }

  @override
  String get xrAlreadyGone =>
      'This batch was already removed. Nothing was taken off.';

  @override
  String get skNoNegative => 'No negative balances';

  @override
  String get scDiscardSavedTitle => 'Throw away the saved count?';

  @override
  String get scDiscardSavedBody =>
      'The numbers you counted before will be deleted. Stock is not changed.';

  @override
  String scMovedNote(String n) {
    return '$n products had stock move since you counted them. Only your difference is applied, so sales since then are kept.';
  }

  @override
  String get dtWriteOffTitle => 'Write off debt';

  @override
  String get dtWriteOffWarn =>
      'This reduces the customer\'s balance without receiving any money. No cash or Bankak is added.';

  @override
  String dtWriteOffWhole(String amount) {
    return 'Whole balance $amount';
  }

  @override
  String get dtWriteOffReason => 'Reason';

  @override
  String get dtWriteOffReasonHint => 'Why is this debt being forgiven?';

  @override
  String get dtWriteOffReview => 'Review write-off';

  @override
  String dtWriteOffConfirmTitle(String amount) {
    return 'Write off $amount?';
  }

  @override
  String dtWriteOffConfirmBody(String name, String left, String before) {
    return '$name will owe $left instead of $before. No money is received. This cannot be undone.';
  }

  @override
  String dtWriteOffConfirmBtn(String amount) {
    return 'Yes, write off $amount';
  }

  @override
  String get dtErrNote => 'Write the reason for the write-off.';

  @override
  String dtSheetOwes(String name, String amount) {
    return '$name owes $amount';
  }

  @override
  String dtRemainsAfter(String amount) {
    return 'Remaining after this: $amount';
  }

  @override
  String get dtMethodLabel => 'Paid with';

  @override
  String dtDoneReceivedFrom(String amount, String name, String left) {
    return '$amount received from $name. Remaining: $left.';
  }

  @override
  String dtDoneSettledFrom(String amount, String name) {
    return '$amount received from $name. Fully settled.';
  }

  @override
  String dtDoneWrittenOffFor(String amount, String name, String left) {
    return '$amount written off for $name. Remaining: $left.';
  }

  @override
  String dtDoneWrittenOffAll(String amount, String name) {
    return '$amount written off for $name. Nothing is owed now.';
  }

  @override
  String get dtBalanceChecking => 'Checking the balance…';

  @override
  String get dtBalanceFailed =>
      'The balance could not be loaded. This does not mean nothing is owed.';

  @override
  String get dtBalanceStale =>
      'Showing the last verified balance. It could not be refreshed.';

  @override
  String get dtBalancePaused =>
      'Payments and write-offs wait until the balance is verified.';

  @override
  String get dtSettled => 'Fully settled';

  @override
  String get dtStatement => 'Account statement';

  @override
  String get dtStmtSale => 'Credit sale';

  @override
  String dtStmtPayment(String method) {
    return 'Payment received · $method';
  }

  @override
  String get dtStmtWriteOff => 'Debt written off (no money received)';

  @override
  String dtStmtBalance(String amount) {
    return 'Balance after: $amount';
  }

  @override
  String get dtStmtScope =>
      'Built from the records on this phone. Entries from other devices appear after they sync.';

  @override
  String get dtStmtAdds => 'Added to debt';

  @override
  String get dtStmtReduces => 'Reduced debt';

  @override
  String get dtWriteOffAmount => 'Amount to write off';

  @override
  String get dtAgeAll => 'All';

  @override
  String get dtAgeUnder7 => 'Under 7 days';

  @override
  String get dtAge7to30 => '7–30 days';

  @override
  String get dtAge31to60 => '31–60 days';

  @override
  String get dtAgeOver60 => 'Over 60 days';

  @override
  String get dtOldestFirst => 'Oldest first';

  @override
  String get rtBlockedOnAccount =>
      'This sale was sold on account. Returns for it are not available yet, because the customer\'s debt cannot be adjusted safely. Nothing was changed.';

  @override
  String get rtBlockedMethod =>
      'This sale\'s payment method cannot be refunded from the phone.';

  @override
  String get rtBlockedParts =>
      'This split sale has no saved payment breakdown, so where the money should go cannot be confirmed.';

  @override
  String get rtPickMethod => 'Pay back through';

  @override
  String get rtPickMethodHint =>
      'The customer paid with more than one method. Choose which one gets the money back.';

  @override
  String rtMethodLeft(String method, String amount) {
    return '$method · up to $amount';
  }

  @override
  String rtMethodOver(String method) {
    return 'This is more than $method received. Choose another method or return fewer items.';
  }

  @override
  String get rtDamagedNote =>
      'Damaged items are refunded but not put back into stock, so they are never sold again.';

  @override
  String get rtOneUnitHint =>
      'Tap an item to return one unit. Change the number to return more.';

  @override
  String get shPaymentBreakdown => 'Payment breakdown';

  @override
  String get shBreakdownMissing =>
      'The payment breakdown was not saved for this sale.';

  @override
  String get shCustomerUnavailable => 'Customer details not available yet';

  @override
  String get shReceivedLabel => 'Received';

  @override
  String get shOnAccountPart => 'On account (not paid)';

  @override
  String shRefundVia(String method) {
    return 'Refunded via $method';
  }

  @override
  String get cnDebtPaid =>
      'The customer has already paid money on account that this sale\'s credit covers. Cancelling it would leave their balance wrong, so it cannot be cancelled.';

  @override
  String get rpVsLastWeekSoFar => 'vs the same point last week';

  @override
  String get rpVsLastMonthSoFar => 'vs the same point last month';

  @override
  String rpCategoryProfit(Object amount, Object pct) {
    return 'Profit $amount (cost known for $pct% of its sales)';
  }

  @override
  String get rpCategoryPolicy =>
      'Sales are grouped by each product\'s current category. If you moved a product, its older sales follow it.';

  @override
  String get rpReturnedTitle => 'Most returned';

  @override
  String get rpReturnedSub => 'Products given back in this period, by quantity';

  @override
  String rpReturnedValue(Object amount) {
    return '$amount refunded';
  }

  @override
  String get rpReturnedUnknown => 'Product no longer in the catalog';

  @override
  String get rpReturnsListTitle => 'Returns in this period';

  @override
  String get rpReturnsListSub =>
      'Listed by the day the return was given, not the day of the sale.';

  @override
  String get rpReturnsListFailed =>
      'The returns could not be read on this phone.';

  @override
  String rpReturnOfSale(Object no) {
    return 'Return on sale $no';
  }

  @override
  String get rpReturnOfSaleNoNumber => 'Return';
}
