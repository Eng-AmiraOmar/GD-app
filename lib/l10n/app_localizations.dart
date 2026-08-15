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

  /// The title of the application
  ///
  /// In en, this message translates to:
  /// **'Ghidai-Dawaii'**
  String get appTitle;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get arabic;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @barcodeScanner.
  ///
  /// In en, this message translates to:
  /// **'Barcode Scanner'**
  String get barcodeScanner;

  /// No description provided for @foodDiary.
  ///
  /// In en, this message translates to:
  /// **'Food Diary'**
  String get foodDiary;

  /// No description provided for @symptoms.
  ///
  /// In en, this message translates to:
  /// **'Symptoms'**
  String get symptoms;

  /// No description provided for @healthyStore.
  ///
  /// In en, this message translates to:
  /// **'Healthy Store'**
  String get healthyStore;

  /// No description provided for @scanProduct.
  ///
  /// In en, this message translates to:
  /// **'Scan Product'**
  String get scanProduct;

  /// No description provided for @welcomeMessage.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Ghidai-Dawaii'**
  String get welcomeMessage;

  /// No description provided for @stomachSensitivityAssistant.
  ///
  /// In en, this message translates to:
  /// **'Stomach Sensitivity Assistant'**
  String get stomachSensitivityAssistant;

  /// No description provided for @dearGuest.
  ///
  /// In en, this message translates to:
  /// **'Dear Guest'**
  String get dearGuest;

  /// No description provided for @libyanCuisine.
  ///
  /// In en, this message translates to:
  /// **'Authentic Libyan Cuisine'**
  String get libyanCuisine;

  /// No description provided for @storesAndMaps.
  ///
  /// In en, this message translates to:
  /// **'Stores & Maps'**
  String get storesAndMaps;

  /// No description provided for @smartScanner.
  ///
  /// In en, this message translates to:
  /// **'Smart Product Scanner'**
  String get smartScanner;

  /// No description provided for @healthProfile.
  ///
  /// In en, this message translates to:
  /// **'Health Profile & Q&A'**
  String get healthProfile;

  /// No description provided for @symptomsLog.
  ///
  /// In en, this message translates to:
  /// **'Symptoms Log'**
  String get symptomsLog;

  /// No description provided for @uploadPersonalData.
  ///
  /// In en, this message translates to:
  /// **'Upload Personal Data'**
  String get uploadPersonalData;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @askDoctor.
  ///
  /// In en, this message translates to:
  /// **'Ask your Doctor'**
  String get askDoctor;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for a healthy product...'**
  String get searchHint;

  /// No description provided for @bannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Your stomach is safe...'**
  String get bannerTitle;

  /// No description provided for @bannerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Shop your products and discover healthy recipes.'**
  String get bannerSubtitle;

  /// No description provided for @shopNow.
  ///
  /// In en, this message translates to:
  /// **'Shop Now'**
  String get shopNow;

  /// No description provided for @calories.
  ///
  /// In en, this message translates to:
  /// **'Calories'**
  String get calories;

  /// No description provided for @water.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get water;

  /// No description provided for @liter.
  ///
  /// In en, this message translates to:
  /// **'Liter'**
  String get liter;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @cookingPlanner.
  ///
  /// In en, this message translates to:
  /// **'Cooking Planner'**
  String get cookingPlanner;

  /// No description provided for @glutenFree.
  ///
  /// In en, this message translates to:
  /// **'Gluten Free'**
  String get glutenFree;

  /// No description provided for @colonFriendly.
  ///
  /// In en, this message translates to:
  /// **'Colon Friendly'**
  String get colonFriendly;

  /// No description provided for @organic.
  ///
  /// In en, this message translates to:
  /// **'Organic'**
  String get organic;

  /// No description provided for @easyRecipes.
  ///
  /// In en, this message translates to:
  /// **'Easy Recipes'**
  String get easyRecipes;

  /// No description provided for @healthyAlternatives.
  ///
  /// In en, this message translates to:
  /// **'Healthy Alternatives'**
  String get healthyAlternatives;

  /// No description provided for @tipOfTheDay.
  ///
  /// In en, this message translates to:
  /// **'Tip of the Day'**
  String get tipOfTheDay;

  /// No description provided for @suggestedRecipes.
  ///
  /// In en, this message translates to:
  /// **'Suggested Recipes'**
  String get suggestedRecipes;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get viewAll;

  /// No description provided for @myAccount.
  ///
  /// In en, this message translates to:
  /// **'My Account'**
  String get myAccount;

  /// No description provided for @cart.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get cart;

  /// No description provided for @recipes.
  ///
  /// In en, this message translates to:
  /// **'Recipes'**
  String get recipes;

  /// No description provided for @store.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get store;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get darkMode;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @aboutApp.
  ///
  /// In en, this message translates to:
  /// **'About App'**
  String get aboutApp;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'App Version'**
  String get appVersion;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @enabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get enabled;

  /// No description provided for @disabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get disabled;

  /// No description provided for @appointmentNotifications.
  ///
  /// In en, this message translates to:
  /// **'Appointment Notifications'**
  String get appointmentNotifications;

  /// No description provided for @level.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get level;

  /// No description provided for @points.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get points;

  /// No description provided for @remainingXp.
  ///
  /// In en, this message translates to:
  /// **'remaining for next level'**
  String get remainingXp;

  /// No description provided for @myHealthProfile.
  ///
  /// In en, this message translates to:
  /// **'My Health Profile'**
  String get myHealthProfile;

  /// No description provided for @medicalSummary.
  ///
  /// In en, this message translates to:
  /// **'Medical Summary'**
  String get medicalSummary;

  /// No description provided for @diagnosis.
  ///
  /// In en, this message translates to:
  /// **'Diagnosis:'**
  String get diagnosis;

  /// No description provided for @severity.
  ///
  /// In en, this message translates to:
  /// **'Severity:'**
  String get severity;

  /// No description provided for @symptomsLabel.
  ///
  /// In en, this message translates to:
  /// **'Symptoms:'**
  String get symptomsLabel;

  /// No description provided for @triggersLabel.
  ///
  /// In en, this message translates to:
  /// **'Triggers:'**
  String get triggersLabel;

  /// No description provided for @medicationsLabel.
  ///
  /// In en, this message translates to:
  /// **'Medications:'**
  String get medicationsLabel;

  /// No description provided for @weeklyCalorieConsumption.
  ///
  /// In en, this message translates to:
  /// **'Weekly Calorie Consumption'**
  String get weeklyCalorieConsumption;

  /// No description provided for @mon.
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get mon;

  /// No description provided for @tue.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get tue;

  /// No description provided for @wed.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get wed;

  /// No description provided for @thu.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get thu;

  /// No description provided for @fri.
  ///
  /// In en, this message translates to:
  /// **'F'**
  String get fri;

  /// No description provided for @sat.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get sat;

  /// No description provided for @sun.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get sun;

  /// No description provided for @incompleteProfile.
  ///
  /// In en, this message translates to:
  /// **'Health profile incomplete'**
  String get incompleteProfile;

  /// No description provided for @setupProfileDesc.
  ///
  /// In en, this message translates to:
  /// **'Set up your profile so we can accurately calculate your calories and water needs.'**
  String get setupProfileDesc;

  /// No description provided for @setupNow.
  ///
  /// In en, this message translates to:
  /// **'Set up Now'**
  String get setupNow;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get editProfile;

  /// No description provided for @downloadReport.
  ///
  /// In en, this message translates to:
  /// **'Download Doctor Report'**
  String get downloadReport;

  /// No description provided for @signOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to leave the app?'**
  String get signOutConfirm;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @editPersonalData.
  ///
  /// In en, this message translates to:
  /// **'Edit Personal Data'**
  String get editPersonalData;

  /// No description provided for @newName.
  ///
  /// In en, this message translates to:
  /// **'New Name'**
  String get newName;

  /// No description provided for @camera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get camera;

  /// No description provided for @gallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get gallery;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// No description provided for @profileImageUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile image updated successfully ✅'**
  String get profileImageUpdated;

  /// No description provided for @dataUpdated.
  ///
  /// In en, this message translates to:
  /// **'Data updated successfully ✅'**
  String get dataUpdated;

  /// No description provided for @healthAlertsEnabled.
  ///
  /// In en, this message translates to:
  /// **'Health alerts enabled ✅'**
  String get healthAlertsEnabled;

  /// No description provided for @notificationsDisabled.
  ///
  /// In en, this message translates to:
  /// **'Notifications disabled 🔕'**
  String get notificationsDisabled;

  /// No description provided for @privacyPolicySoon.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy coming soon 🔜'**
  String get privacyPolicySoon;

  /// No description provided for @unregisteredEmail.
  ///
  /// In en, this message translates to:
  /// **'Unregistered email'**
  String get unregisteredEmail;

  /// No description provided for @user.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get user;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back! Login to continue.'**
  String get welcomeBack;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPassword;

  /// No description provided for @secureLogin.
  ///
  /// In en, this message translates to:
  /// **'Secure Login'**
  String get secureLogin;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get noAccount;

  /// No description provided for @registerNow.
  ///
  /// In en, this message translates to:
  /// **'Register Now for Free'**
  String get registerNow;

  /// No description provided for @enterEmailFirst.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email in the field provided 📧'**
  String get enterEmailFirst;

  /// No description provided for @resetLinkSent.
  ///
  /// In en, this message translates to:
  /// **'Password reset link sent to your email! ✅'**
  String get resetLinkSent;

  /// No description provided for @checkRegisteredEmail.
  ///
  /// In en, this message translates to:
  /// **'Make sure the registered email is correct'**
  String get checkRegisteredEmail;

  /// No description provided for @userNotFound.
  ///
  /// In en, this message translates to:
  /// **'No account found with this email!'**
  String get userNotFound;

  /// No description provided for @wrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong password, please try again.'**
  String get wrongPassword;

  /// No description provided for @invalidCredential.
  ///
  /// In en, this message translates to:
  /// **'Email or password is incorrect.'**
  String get invalidCredential;

  /// No description provided for @enterEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter email'**
  String get enterEmail;

  /// No description provided for @invalidFormat.
  ///
  /// In en, this message translates to:
  /// **'Invalid format'**
  String get invalidFormat;

  /// No description provided for @enterPassword.
  ///
  /// In en, this message translates to:
  /// **'Please enter password'**
  String get enterPassword;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get passwordTooShort;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUp;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create your account and start your healthy journey today!'**
  String get createAccount;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullName;

  /// No description provided for @enterFullName.
  ///
  /// In en, this message translates to:
  /// **'Please enter your full name'**
  String get enterFullName;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAccount;

  /// No description provided for @loginNow.
  ///
  /// In en, this message translates to:
  /// **'Login Now'**
  String get loginNow;

  /// No description provided for @accountCreated.
  ///
  /// In en, this message translates to:
  /// **'Account created successfully! ✅'**
  String get accountCreated;

  /// No description provided for @weakPassword.
  ///
  /// In en, this message translates to:
  /// **'The password provided is too weak.'**
  String get weakPassword;

  /// No description provided for @emailAlreadyInUse.
  ///
  /// In en, this message translates to:
  /// **'The account already exists for that email.'**
  String get emailAlreadyInUse;

  /// No description provided for @createAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Create New Account'**
  String get createAccountTitle;

  /// No description provided for @joinUsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Join us to start your journey towards healthy and safe food.'**
  String get joinUsSubtitle;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get phone;

  /// No description provided for @phoneHint.
  ///
  /// In en, this message translates to:
  /// **'Phone (e.g., 0920000000)'**
  String get phoneHint;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// No description provided for @enterName.
  ///
  /// In en, this message translates to:
  /// **'Please enter name'**
  String get enterName;

  /// No description provided for @enterPhone.
  ///
  /// In en, this message translates to:
  /// **'Please enter phone number'**
  String get enterPhone;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email'**
  String get invalidEmail;

  /// No description provided for @passwordsNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsNotMatch;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your safe food,\nstarts here.'**
  String get welcomeTitle;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your smart and reliable assistant to discover meals and recipes suitable for your health condition accurately, so you can enjoy your life without worry.'**
  String get welcomeSubtitle;

  /// No description provided for @startJourney.
  ///
  /// In en, this message translates to:
  /// **'Start Your Healthy Journey'**
  String get startJourney;

  /// No description provided for @pointCamera.
  ///
  /// In en, this message translates to:
  /// **'Point camera at product barcode'**
  String get pointCamera;

  /// No description provided for @searchingProduct.
  ///
  /// In en, this message translates to:
  /// **'Searching for product details...'**
  String get searchingProduct;

  /// No description provided for @productNotFound.
  ///
  /// In en, this message translates to:
  /// **'Sorry, we couldn\'t find information for this product in the database.'**
  String get productNotFound;

  /// No description provided for @productSafe.
  ///
  /// In en, this message translates to:
  /// **'This product is safe for you! ✅'**
  String get productSafe;

  /// No description provided for @productWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning: May be unsafe! ⚠️'**
  String get productWarning;

  /// No description provided for @whyUnsafe.
  ///
  /// In en, this message translates to:
  /// **'Why might it be unsafe?'**
  String get whyUnsafe;

  /// No description provided for @containsTriggers.
  ///
  /// In en, this message translates to:
  /// **'Contains triggers for you:'**
  String get containsTriggers;

  /// No description provided for @conflictsCondition.
  ///
  /// In en, this message translates to:
  /// **'Conflicts with your registered health condition'**
  String get conflictsCondition;

  /// No description provided for @detectedAllergens.
  ///
  /// In en, this message translates to:
  /// **'All detected allergens:'**
  String get detectedAllergens;

  /// No description provided for @noAllergensFound.
  ///
  /// In en, this message translates to:
  /// **'No registered allergens found in the database for this product.'**
  String get noAllergensFound;

  /// No description provided for @unknownProduct.
  ///
  /// In en, this message translates to:
  /// **'Unknown Product'**
  String get unknownProduct;

  /// No description provided for @scanAnother.
  ///
  /// In en, this message translates to:
  /// **'Scan Another Product'**
  String get scanAnother;

  /// No description provided for @notificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Notification Settings'**
  String get notificationSettings;

  /// No description provided for @waterReminders.
  ///
  /// In en, this message translates to:
  /// **'Water Reminders'**
  String get waterReminders;

  /// No description provided for @mealReminders.
  ///
  /// In en, this message translates to:
  /// **'Meal Reminders'**
  String get mealReminders;

  /// No description provided for @dailyReport.
  ///
  /// In en, this message translates to:
  /// **'Daily Report'**
  String get dailyReport;

  /// No description provided for @reminderFrequency.
  ///
  /// In en, this message translates to:
  /// **'Reminder Frequency'**
  String get reminderFrequency;

  /// No description provided for @fromHour.
  ///
  /// In en, this message translates to:
  /// **'From Hour'**
  String get fromHour;

  /// No description provided for @toHour.
  ///
  /// In en, this message translates to:
  /// **'To Hour'**
  String get toHour;

  /// No description provided for @lunchTime.
  ///
  /// In en, this message translates to:
  /// **'Lunch Time'**
  String get lunchTime;

  /// No description provided for @dinnerTime.
  ///
  /// In en, this message translates to:
  /// **'Dinner Time'**
  String get dinnerTime;

  /// No description provided for @reportTime.
  ///
  /// In en, this message translates to:
  /// **'Report Time'**
  String get reportTime;

  /// No description provided for @every30Min.
  ///
  /// In en, this message translates to:
  /// **'Every 30 Minutes'**
  String get every30Min;

  /// No description provided for @everyHour.
  ///
  /// In en, this message translates to:
  /// **'Every Hour'**
  String get everyHour;

  /// No description provided for @every1_5Hour.
  ///
  /// In en, this message translates to:
  /// **'Every 1.5 Hours'**
  String get every1_5Hour;

  /// No description provided for @every2Hours.
  ///
  /// In en, this message translates to:
  /// **'Every 2 Hours'**
  String get every2Hours;

  /// No description provided for @every3Hours.
  ///
  /// In en, this message translates to:
  /// **'Every 3 Hours'**
  String get every3Hours;

  /// No description provided for @every4Hours.
  ///
  /// In en, this message translates to:
  /// **'Every 4 Hours'**
  String get every4Hours;

  /// No description provided for @every6Hours.
  ///
  /// In en, this message translates to:
  /// **'Every 6 Hours'**
  String get every6Hours;

  /// No description provided for @settingsSavedUpdating.
  ///
  /// In en, this message translates to:
  /// **'✅ Settings saved • Updating notifications...'**
  String get settingsSavedUpdating;

  /// No description provided for @ghidaiDawaii.
  ///
  /// In en, this message translates to:
  /// **'Ghidai-Dawaii'**
  String get ghidaiDawaii;

  /// No description provided for @matchesYourCondition.
  ///
  /// In en, this message translates to:
  /// **'Matches your condition'**
  String get matchesYourCondition;

  /// No description provided for @viewRecipe.
  ///
  /// In en, this message translates to:
  /// **'View Recipe'**
  String get viewRecipe;

  /// No description provided for @noProducts.
  ///
  /// In en, this message translates to:
  /// **'No products found.'**
  String get noProducts;

  /// No description provided for @caloriesGoalReward.
  ///
  /// In en, this message translates to:
  /// **'Calories Goal'**
  String get caloriesGoalReward;

  /// No description provided for @waterGoalReward.
  ///
  /// In en, this message translates to:
  /// **'Water Goal 💧'**
  String get waterGoalReward;

  /// No description provided for @personalHealthAlert.
  ///
  /// In en, this message translates to:
  /// **'Personal Health Alert'**
  String get personalHealthAlert;

  /// No description provided for @sendsAutoBasedOnProfile.
  ///
  /// In en, this message translates to:
  /// **'Sends automatically based on your health profile'**
  String get sendsAutoBasedOnProfile;

  /// No description provided for @saveSettings.
  ///
  /// In en, this message translates to:
  /// **'Save Settings'**
  String get saveSettings;

  /// No description provided for @rewardTitle.
  ///
  /// In en, this message translates to:
  /// **'Great Job! 🏆'**
  String get rewardTitle;

  /// No description provided for @rewardMessage.
  ///
  /// In en, this message translates to:
  /// **'You have successfully completed your daily goal of {type}. Keep up this great activity!'**
  String rewardMessage(Object type);

  /// No description provided for @thankYou.
  ///
  /// In en, this message translates to:
  /// **'Thank you'**
  String get thankYou;

  /// No description provided for @addCalories.
  ///
  /// In en, this message translates to:
  /// **'Add Calories 🍎'**
  String get addCalories;

  /// No description provided for @howManyCalories.
  ///
  /// In en, this message translates to:
  /// **'How many calories did you consume?'**
  String get howManyCalories;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @addWater.
  ///
  /// In en, this message translates to:
  /// **'Add Water 💧'**
  String get addWater;

  /// No description provided for @smallCup.
  ///
  /// In en, this message translates to:
  /// **'Small Cup'**
  String get smallCup;

  /// No description provided for @mediumCup.
  ///
  /// In en, this message translates to:
  /// **'Medium Cup'**
  String get mediumCup;

  /// No description provided for @bottle.
  ///
  /// In en, this message translates to:
  /// **'Bottle'**
  String get bottle;

  /// No description provided for @waterIntakeTracker.
  ///
  /// In en, this message translates to:
  /// **'Water Intake Tracker'**
  String get waterIntakeTracker;

  /// No description provided for @every.
  ///
  /// In en, this message translates to:
  /// **'Every'**
  String get every;

  /// No description provided for @hours.
  ///
  /// In en, this message translates to:
  /// **'hours'**
  String get hours;

  /// No description provided for @weeklyReportNotif.
  ///
  /// In en, this message translates to:
  /// **'Weekly Report'**
  String get weeklyReportNotif;

  /// No description provided for @smartHealthAlerts.
  ///
  /// In en, this message translates to:
  /// **'Smart Health Alerts'**
  String get smartHealthAlerts;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved'**
  String get settingsSaved;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;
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
