import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_te.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated_localizations/app_localizations.dart';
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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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
    Locale('en'),
    Locale('te')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Chit Manager'**
  String get appTitle;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @collections.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get collections;

  /// No description provided for @members.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get members;

  /// No description provided for @riskCustomers.
  ///
  /// In en, this message translates to:
  /// **'Risk Customers'**
  String get riskCustomers;

  /// No description provided for @todayCollectionStatus.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Chit Collection Status'**
  String get todayCollectionStatus;

  /// No description provided for @quickOperations.
  ///
  /// In en, this message translates to:
  /// **'QUICK OPERATIONS'**
  String get quickOperations;

  /// No description provided for @quickAddPayment.
  ///
  /// In en, this message translates to:
  /// **'Quick Add Payment'**
  String get quickAddPayment;

  /// No description provided for @quickAddLoan.
  ///
  /// In en, this message translates to:
  /// **'Quick Add Loan'**
  String get quickAddLoan;

  /// No description provided for @googleSheets.
  ///
  /// In en, this message translates to:
  /// **'GOOGLE SHEETS'**
  String get googleSheets;

  /// No description provided for @googleSignIn.
  ///
  /// In en, this message translates to:
  /// **'Google Sign In'**
  String get googleSignIn;

  /// No description provided for @googleBackup.
  ///
  /// In en, this message translates to:
  /// **'Google Backup'**
  String get googleBackup;

  /// No description provided for @googleSync.
  ///
  /// In en, this message translates to:
  /// **'Google Sync'**
  String get googleSync;

  /// No description provided for @checkForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for Updates'**
  String get checkForUpdates;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @telugu.
  ///
  /// In en, this message translates to:
  /// **'Telugu'**
  String get telugu;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// No description provided for @signInSuccessful.
  ///
  /// In en, this message translates to:
  /// **'Google Sign-In Successful'**
  String get signInSuccessful;

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'Google Sign-In Failed'**
  String get signInFailed;

  /// No description provided for @pleaseSignInFirst.
  ///
  /// In en, this message translates to:
  /// **'Please sign in first'**
  String get pleaseSignInFirst;

  /// No description provided for @backupStarted.
  ///
  /// In en, this message translates to:
  /// **'Backup Started...'**
  String get backupStarted;

  /// No description provided for @backupCompleted.
  ///
  /// In en, this message translates to:
  /// **'Backup Completed'**
  String get backupCompleted;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup Failed'**
  String get backupFailed;

  /// No description provided for @syncingFromSheets.
  ///
  /// In en, this message translates to:
  /// **'Syncing from Google Sheets...'**
  String get syncingFromSheets;

  /// No description provided for @syncCompleted.
  ///
  /// In en, this message translates to:
  /// **'Sync Completed'**
  String get syncCompleted;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync Failed'**
  String get syncFailed;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @currentLanguage.
  ///
  /// In en, this message translates to:
  /// **'Current: English'**
  String get currentLanguage;

  /// No description provided for @switchLanguage.
  ///
  /// In en, this message translates to:
  /// **'Switch to Telugu'**
  String get switchLanguage;

  /// No description provided for @totalCustomers.
  ///
  /// In en, this message translates to:
  /// **'Total Customers'**
  String get totalCustomers;

  /// No description provided for @activeCustomers.
  ///
  /// In en, this message translates to:
  /// **'Active Customers'**
  String get activeCustomers;

  /// No description provided for @totalLoans.
  ///
  /// In en, this message translates to:
  /// **'Total Loans'**
  String get totalLoans;

  /// No description provided for @todayCollected.
  ///
  /// In en, this message translates to:
  /// **'Today Collected'**
  String get todayCollected;

  /// No description provided for @todayPending.
  ///
  /// In en, this message translates to:
  /// **'Today Pending'**
  String get todayPending;

  /// No description provided for @overallCollected.
  ///
  /// In en, this message translates to:
  /// **'Overall Collected'**
  String get overallCollected;

  /// No description provided for @overallOutstanding.
  ///
  /// In en, this message translates to:
  /// **'Overall Outstanding'**
  String get overallOutstanding;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @noDataFound.
  ///
  /// In en, this message translates to:
  /// **'No Data Found'**
  String get noDataFound;

  /// No description provided for @addCustomer.
  ///
  /// In en, this message translates to:
  /// **'Add Customer'**
  String get addCustomer;

  /// No description provided for @addLoan.
  ///
  /// In en, this message translates to:
  /// **'Add Loan'**
  String get addLoan;

  /// No description provided for @addPayment.
  ///
  /// In en, this message translates to:
  /// **'Add Payment'**
  String get addPayment;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @area.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get area;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @totalAmount.
  ///
  /// In en, this message translates to:
  /// **'Total Amount'**
  String get totalAmount;

  /// No description provided for @startDate.
  ///
  /// In en, this message translates to:
  /// **'Start Date'**
  String get startDate;

  /// No description provided for @expectedEnd.
  ///
  /// In en, this message translates to:
  /// **'Expected End'**
  String get expectedEnd;

  /// No description provided for @totalDays.
  ///
  /// In en, this message translates to:
  /// **'Total Days'**
  String get totalDays;

  /// No description provided for @daysPaid.
  ///
  /// In en, this message translates to:
  /// **'Days Paid'**
  String get daysPaid;

  /// No description provided for @pendingDays.
  ///
  /// In en, this message translates to:
  /// **'Pending Days'**
  String get pendingDays;

  /// No description provided for @daily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// No description provided for @pay.
  ///
  /// In en, this message translates to:
  /// **'PAY'**
  String get pay;

  /// No description provided for @notPaid.
  ///
  /// In en, this message translates to:
  /// **'NOT PAID'**
  String get notPaid;

  /// No description provided for @todayCollection.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Collection - '**
  String get todayCollection;

  /// No description provided for @collectedTodayStatus.
  ///
  /// In en, this message translates to:
  /// **'COLLECTED TODAY'**
  String get collectedTodayStatus;

  /// No description provided for @notPaidTodayStatus.
  ///
  /// In en, this message translates to:
  /// **'NOT PAID TODAY'**
  String get notPaidTodayStatus;

  /// No description provided for @amountHint.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amountHint;

  /// No description provided for @enterValidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter valid amount'**
  String get enterValidAmount;

  /// No description provided for @noRiskCustomersFound.
  ///
  /// In en, this message translates to:
  /// **'No risk customers found'**
  String get noRiskCustomersFound;

  /// No description provided for @riskCustomerDetected.
  ///
  /// In en, this message translates to:
  /// **'Risk customer detected'**
  String get riskCustomerDetected;

  /// No description provided for @missed5ConsecutiveCollectionDays.
  ///
  /// In en, this message translates to:
  /// **'Missed 5 consecutive collection days'**
  String get missed5ConsecutiveCollectionDays;

  /// No description provided for @moreThan15UnpaidDaysCurrentMonth.
  ///
  /// In en, this message translates to:
  /// **'More than 15 unpaid days in the current month'**
  String get moreThan15UnpaidDaysCurrentMonth;

  /// No description provided for @expectedEndDateReachedWithPendingAmount.
  ///
  /// In en, this message translates to:
  /// **'Expected end date reached with pending amount'**
  String get expectedEndDateReachedWithPendingAmount;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paid;

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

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

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @loans.
  ///
  /// In en, this message translates to:
  /// **'Loans'**
  String get loans;

  /// No description provided for @payments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get payments;

  /// No description provided for @markAsPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark as Paid'**
  String get markAsPaid;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @paymentRecordedUndoIfMistaken.
  ///
  /// In en, this message translates to:
  /// **'Payment recorded - tap undo if mistaken'**
  String get paymentRecordedUndoIfMistaken;

  /// No description provided for @paymentUndoneSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Payment undone successfully'**
  String get paymentUndoneSuccessfully;

  /// No description provided for @paymentUndoFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to undo payment'**
  String get paymentUndoFailed;

  /// No description provided for @areYouSure.
  ///
  /// In en, this message translates to:
  /// **'Are you sure?'**
  String get areYouSure;

  /// No description provided for @chitCollectionStatus.
  ///
  /// In en, this message translates to:
  /// **'Chit Collection Status'**
  String get chitCollectionStatus;

  /// No description provided for @totalChits.
  ///
  /// In en, this message translates to:
  /// **'Total Chits'**
  String get totalChits;

  /// No description provided for @collectedChits.
  ///
  /// In en, this message translates to:
  /// **'Collected Chits'**
  String get collectedChits;

  /// No description provided for @pendingChits.
  ///
  /// In en, this message translates to:
  /// **'Pending Chits'**
  String get pendingChits;

  /// No description provided for @amountCollectionStatus.
  ///
  /// In en, this message translates to:
  /// **'Amount Collection Status'**
  String get amountCollectionStatus;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @collected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get collected;

  /// No description provided for @showingDashboardStatistics.
  ///
  /// In en, this message translates to:
  /// **'Showing dashboard statistics'**
  String get showingDashboardStatistics;

  /// No description provided for @addMember.
  ///
  /// In en, this message translates to:
  /// **'Add Member'**
  String get addMember;

  /// No description provided for @memberAddedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Member Added Successfully'**
  String get memberAddedSuccessfully;

  /// No description provided for @routeNumber.
  ///
  /// In en, this message translates to:
  /// **'Route Number'**
  String get routeNumber;

  /// No description provided for @memberName.
  ///
  /// In en, this message translates to:
  /// **'Member Name'**
  String get memberName;

  /// No description provided for @mobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Mobile Number'**
  String get mobileNumber;

  /// No description provided for @routeNumberRequired.
  ///
  /// In en, this message translates to:
  /// **'Route number is required'**
  String get routeNumberRequired;

  /// No description provided for @memberNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Member name is required'**
  String get memberNameRequired;

  /// No description provided for @enterValidMemberName.
  ///
  /// In en, this message translates to:
  /// **'Enter valid member name'**
  String get enterValidMemberName;

  /// No description provided for @enterValid10DigitMobile.
  ///
  /// In en, this message translates to:
  /// **'Enter valid 10 digit mobile number'**
  String get enterValid10DigitMobile;

  /// No description provided for @areaRequired.
  ///
  /// In en, this message translates to:
  /// **'Area is required'**
  String get areaRequired;

  /// No description provided for @addressOptional.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get addressOptional;

  /// No description provided for @notesOptional.
  ///
  /// In en, this message translates to:
  /// **'Notes (Optional)'**
  String get notesOptional;

  /// No description provided for @saveMember.
  ///
  /// In en, this message translates to:
  /// **'Save Member'**
  String get saveMember;

  /// No description provided for @noCollectionsToday.
  ///
  /// In en, this message translates to:
  /// **'No collections today'**
  String get noCollectionsToday;

  /// No description provided for @selectDate.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get selectDate;

  /// No description provided for @addCustomerScreen.
  ///
  /// In en, this message translates to:
  /// **'Add Member'**
  String get addCustomerScreen;

  /// No description provided for @collectionDetails.
  ///
  /// In en, this message translates to:
  /// **'Collection Details'**
  String get collectionDetails;

  /// No description provided for @addMembersToStart.
  ///
  /// In en, this message translates to:
  /// **'Add members to start collections.'**
  String get addMembersToStart;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @sun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get sun;

  /// No description provided for @mon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get mon;

  /// No description provided for @tue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get tue;

  /// No description provided for @wed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get wed;

  /// No description provided for @thu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get thu;

  /// No description provided for @fri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get fri;

  /// No description provided for @sat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get sat;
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
      <String>['en', 'te'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'te':
      return AppLocalizationsTe();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
