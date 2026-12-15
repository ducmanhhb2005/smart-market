// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Smart Market';

  @override
  String get appTagline => 'Buy what you need · Eat well · Save more';

  @override
  String get actionRetry => 'Retry';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionConfirm => 'Confirm';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionSave => 'Save changes';

  @override
  String get actionBack => 'Back';

  @override
  String get actionLoadMore => 'Load more';

  @override
  String get stateEmpty => 'Nothing here yet';

  @override
  String stateLoadMoreFailed(String reason) {
    return 'Couldn\'t load more. $reason';
  }

  @override
  String get offlineBanner => 'You\'re offline. Data may be out of date.';

  @override
  String confirmDeleteTitle(String item) {
    return 'Delete $item?';
  }

  @override
  String get confirmDeleteMessage => 'This can\'t be undone.';

  @override
  String get errorNetwork =>
      'No network connection. Check your connection and try again.';

  @override
  String get errorTimeout =>
      'The server took too long to respond. Please try again.';

  @override
  String get errorInvalidCredentials => 'Wrong email or password.';

  @override
  String get errorSessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String get errorForbidden => 'You don\'t have permission to do this.';

  @override
  String get errorNotFound => 'Not found. It may have been deleted.';

  @override
  String get errorConflict =>
      'This conflicts with existing data. Please check and try again.';

  @override
  String get errorAccountTaken => 'This email or username is already in use.';

  @override
  String get errorBadRequest => 'Some fields are invalid. Please check them.';

  @override
  String get errorServer =>
      'The server is having problems. Please try again later.';

  @override
  String get errorInvalidResponse =>
      'Received unexpected data. Please try again later.';

  @override
  String get errorCancelled => 'The request was cancelled.';

  @override
  String get errorNoActiveGroup => 'You haven\'t picked a family group.';

  @override
  String get errorUnknown => 'Something went wrong. Please try again.';

  @override
  String validationRequired(String field) {
    return '$field is required.';
  }

  @override
  String get validationEmail => 'Invalid email address.';

  @override
  String validationTooLong(String field, int max) {
    return '$field must be at most $max characters.';
  }

  @override
  String validationPasswordLength(int min, int max) {
    return 'Password must be $min to $max characters.';
  }

  @override
  String get validationPasswordMismatch => 'Passwords don\'t match.';

  @override
  String validationUsername(int min, int max) {
    return 'Username must be $min–$max characters: letters, digits, dot, underscore or dash.';
  }

  @override
  String validationPositiveNumber(String field) {
    return '$field must be a number greater than 0.';
  }

  @override
  String validationDateNotBefore(String field, String other) {
    return '$field can\'t be before $other.';
  }

  @override
  String get navHome => 'Discover';

  @override
  String get navShopping => 'Shopping';

  @override
  String get navFridge => 'Fridge';

  @override
  String get navMeals => 'Cooking';

  @override
  String get navFamily => 'Family';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get authEmail => 'Email';

  @override
  String get authEmailHint => 'Enter your email';

  @override
  String get authPassword => 'Password';

  @override
  String get authPasswordHint => 'At least 8 characters';

  @override
  String get authConfirmPassword => 'Confirm password';

  @override
  String get authConfirmPasswordHint => 'Enter the password again';

  @override
  String get authUsername => 'Username';

  @override
  String get authUsernameHint => 'e.g. minhanh';

  @override
  String get authLogin => 'Sign in';

  @override
  String get authLoginTitle => 'Sign in to your account';

  @override
  String get authNoAccount => 'No account yet? Sign up';

  @override
  String get authRegisterTitle => 'Create an account';

  @override
  String get authRegisterSubtitle =>
      'Plan meals and shopping with your family.';

  @override
  String get authRegister => 'Create account';

  @override
  String get authHaveAccount => 'Already have an account? Sign in';

  @override
  String get authSessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String authRestoreFailed(String reason) {
    return 'Couldn\'t restore your session. $reason';
  }

  @override
  String get authRegisteredPending =>
      'Account created. Verify your email, then sign in.';

  @override
  String get authRegisteredSignIn => 'Account created. Please sign in.';

  @override
  String authFakeApiHint(String email, String password) {
    return 'Demo data mode: $email / $password';
  }

  @override
  String homeGreeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get homeSubtitle => 'How is your family today?';

  @override
  String get profileTitle => 'My account';

  @override
  String get profileEdit => 'Edit profile';

  @override
  String get profileEditSubtitle => 'Name, birthday and personal details';

  @override
  String get profileNotCreated => 'This account has no profile to edit yet.';

  @override
  String get profileLogout => 'Sign out';

  @override
  String get profileLogoutConfirm => 'Sign out of this account?';

  @override
  String get profileEditTitle => 'Edit profile';

  @override
  String get profilePersonalInfo => 'Personal information';

  @override
  String get profileFirstName => 'First name';

  @override
  String get profileLastName => 'Last name';

  @override
  String get profileDisplayName => 'Display name';

  @override
  String get profilePhone => 'Phone number';

  @override
  String get profileDateOfBirth => 'Date of birth';

  @override
  String get profileClearDateOfBirth => 'Clear date of birth';

  @override
  String get profileSaved => 'Profile saved';

  @override
  String get profileMember => 'Family member';
}
