import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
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
    Locale('vi'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đi chợ thông minh'**
  String get appTitle;

  /// No description provided for @appTagline.
  ///
  /// In vi, this message translates to:
  /// **'Mua đúng thứ cần · Ăn ngon · Tiết kiệm'**
  String get appTagline;

  /// No description provided for @actionRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get actionRetry;

  /// No description provided for @actionCancel.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ'**
  String get actionCancel;

  /// No description provided for @actionConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận'**
  String get actionConfirm;

  /// No description provided for @actionDelete.
  ///
  /// In vi, this message translates to:
  /// **'Xoá'**
  String get actionDelete;

  /// No description provided for @actionSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu thay đổi'**
  String get actionSave;

  /// No description provided for @actionBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get actionBack;

  /// No description provided for @actionLoadMore.
  ///
  /// In vi, this message translates to:
  /// **'Tải thêm'**
  String get actionLoadMore;

  /// No description provided for @stateEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có dữ liệu'**
  String get stateEmpty;

  /// No description provided for @stateLoadMoreFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được thêm. {reason}'**
  String stateLoadMoreFailed(String reason);

  /// No description provided for @offlineBanner.
  ///
  /// In vi, this message translates to:
  /// **'Mất kết nối mạng. Dữ liệu có thể chưa mới nhất.'**
  String get offlineBanner;

  /// No description provided for @confirmDeleteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xoá {item}?'**
  String confirmDeleteTitle(String item);

  /// No description provided for @confirmDeleteMessage.
  ///
  /// In vi, this message translates to:
  /// **'Thao tác này không thể hoàn tác.'**
  String get confirmDeleteMessage;

  /// No description provided for @errorNetwork.
  ///
  /// In vi, this message translates to:
  /// **'Không có kết nối mạng. Kiểm tra kết nối rồi thử lại.'**
  String get errorNetwork;

  /// No description provided for @errorTimeout.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ phản hồi quá lâu. Vui lòng thử lại.'**
  String get errorTimeout;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In vi, this message translates to:
  /// **'Email hoặc mật khẩu không đúng.'**
  String get errorInvalidCredentials;

  /// No description provided for @errorSessionExpired.
  ///
  /// In vi, this message translates to:
  /// **'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'**
  String get errorSessionExpired;

  /// No description provided for @errorForbidden.
  ///
  /// In vi, this message translates to:
  /// **'Bạn không có quyền thực hiện thao tác này.'**
  String get errorForbidden;

  /// No description provided for @errorNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy dữ liệu. Có thể dữ liệu đã bị xoá.'**
  String get errorNotFound;

  /// No description provided for @errorConflict.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu bị trùng hoặc đã thay đổi. Vui lòng kiểm tra lại.'**
  String get errorConflict;

  /// No description provided for @errorAccountTaken.
  ///
  /// In vi, this message translates to:
  /// **'Email hoặc tên đăng nhập này đã được sử dụng.'**
  String get errorAccountTaken;

  /// No description provided for @errorBadRequest.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu gửi lên không hợp lệ. Vui lòng kiểm tra lại các trường.'**
  String get errorBadRequest;

  /// No description provided for @errorServer.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ đang gặp sự cố. Vui lòng thử lại sau.'**
  String get errorServer;

  /// No description provided for @errorInvalidResponse.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu nhận về không đúng định dạng. Vui lòng thử lại sau.'**
  String get errorInvalidResponse;

  /// No description provided for @errorCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu đã bị huỷ.'**
  String get errorCancelled;

  /// No description provided for @errorNoActiveGroup.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa chọn nhóm gia đình.'**
  String get errorNoActiveGroup;

  /// No description provided for @errorUnknown.
  ///
  /// In vi, this message translates to:
  /// **'Đã có lỗi xảy ra. Vui lòng thử lại.'**
  String get errorUnknown;

  /// No description provided for @validationRequired.
  ///
  /// In vi, this message translates to:
  /// **'{field} không được để trống.'**
  String validationRequired(String field);

  /// No description provided for @validationEmail.
  ///
  /// In vi, this message translates to:
  /// **'Email không đúng định dạng.'**
  String get validationEmail;

  /// No description provided for @validationTooLong.
  ///
  /// In vi, this message translates to:
  /// **'{field} không được dài quá {max} ký tự.'**
  String validationTooLong(String field, int max);

  /// No description provided for @validationPasswordLength.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu phải có từ {min} đến {max} ký tự.'**
  String validationPasswordLength(int min, int max);

  /// No description provided for @validationPasswordMismatch.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu xác nhận không khớp.'**
  String get validationPasswordMismatch;

  /// No description provided for @validationUsername.
  ///
  /// In vi, this message translates to:
  /// **'Tên đăng nhập gồm {min}–{max} ký tự: chữ không dấu, số, dấu chấm, gạch dưới hoặc gạch ngang.'**
  String validationUsername(int min, int max);

  /// No description provided for @validationPositiveNumber.
  ///
  /// In vi, this message translates to:
  /// **'{field} phải là số lớn hơn 0.'**
  String validationPositiveNumber(String field);

  /// No description provided for @validationDateNotBefore.
  ///
  /// In vi, this message translates to:
  /// **'{field} không được trước {other}.'**
  String validationDateNotBefore(String field, String other);

  /// No description provided for @navHome.
  ///
  /// In vi, this message translates to:
  /// **'Khám phá'**
  String get navHome;

  /// No description provided for @navShopping.
  ///
  /// In vi, this message translates to:
  /// **'Đi chợ'**
  String get navShopping;

  /// No description provided for @navFridge.
  ///
  /// In vi, this message translates to:
  /// **'Tủ lạnh'**
  String get navFridge;

  /// No description provided for @navMeals.
  ///
  /// In vi, this message translates to:
  /// **'Nấu ăn'**
  String get navMeals;

  /// No description provided for @navFamily.
  ///
  /// In vi, this message translates to:
  /// **'Gia đình'**
  String get navFamily;

  /// No description provided for @comingSoon.
  ///
  /// In vi, this message translates to:
  /// **'Tính năng đang được xây dựng'**
  String get comingSoon;

  /// No description provided for @authEmail.
  ///
  /// In vi, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// No description provided for @authEmailHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập email của bạn'**
  String get authEmailHint;

  /// No description provided for @authPassword.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu'**
  String get authPassword;

  /// No description provided for @authPasswordHint.
  ///
  /// In vi, this message translates to:
  /// **'Tối thiểu 8 ký tự'**
  String get authPasswordHint;

  /// No description provided for @authConfirmPassword.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận mật khẩu'**
  String get authConfirmPassword;

  /// No description provided for @authConfirmPasswordHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập lại mật khẩu'**
  String get authConfirmPasswordHint;

  /// No description provided for @authUsername.
  ///
  /// In vi, this message translates to:
  /// **'Tên đăng nhập'**
  String get authUsername;

  /// No description provided for @authUsernameHint.
  ///
  /// In vi, this message translates to:
  /// **'Ví dụ: minhanh'**
  String get authUsernameHint;

  /// No description provided for @authLogin.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập'**
  String get authLogin;

  /// No description provided for @authLoginTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập tài khoản'**
  String get authLoginTitle;

  /// No description provided for @authNoAccount.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có tài khoản? Đăng ký'**
  String get authNoAccount;

  /// No description provided for @authRegisterTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tạo tài khoản mới'**
  String get authRegisterTitle;

  /// No description provided for @authRegisterSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu quản lý bữa ăn và việc đi chợ cùng gia đình.'**
  String get authRegisterSubtitle;

  /// No description provided for @authRegister.
  ///
  /// In vi, this message translates to:
  /// **'Tạo tài khoản'**
  String get authRegister;

  /// No description provided for @authHaveAccount.
  ///
  /// In vi, this message translates to:
  /// **'Đã có tài khoản? Đăng nhập'**
  String get authHaveAccount;

  /// No description provided for @authSessionExpired.
  ///
  /// In vi, this message translates to:
  /// **'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'**
  String get authSessionExpired;

  /// No description provided for @authRestoreFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không khôi phục được phiên đăng nhập. {reason}'**
  String authRestoreFailed(String reason);

  /// No description provided for @authRegisteredPending.
  ///
  /// In vi, this message translates to:
  /// **'Đã tạo tài khoản. Vui lòng xác thực email rồi đăng nhập.'**
  String get authRegisteredPending;

  /// No description provided for @authRegisteredSignIn.
  ///
  /// In vi, this message translates to:
  /// **'Đã tạo tài khoản. Vui lòng đăng nhập.'**
  String get authRegisteredSignIn;

  /// No description provided for @authFakeApiHint.
  ///
  /// In vi, this message translates to:
  /// **'Chế độ dữ liệu thử: {email} / {password}'**
  String authFakeApiHint(String email, String password);

  /// No description provided for @homeGreeting.
  ///
  /// In vi, this message translates to:
  /// **'Xin chào, {name}'**
  String homeGreeting(String name);

  /// No description provided for @homeSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Gia đình của bạn hôm nay thế nào?'**
  String get homeSubtitle;

  /// No description provided for @profileTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản của tôi'**
  String get profileTitle;

  /// No description provided for @profileEdit.
  ///
  /// In vi, this message translates to:
  /// **'Sửa hồ sơ'**
  String get profileEdit;

  /// No description provided for @profileEditSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Họ tên, ngày sinh và thông tin cá nhân'**
  String get profileEditSubtitle;

  /// No description provided for @profileNotCreated.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản này chưa có hồ sơ nên chưa sửa được.'**
  String get profileNotCreated;

  /// No description provided for @profileLogout.
  ///
  /// In vi, this message translates to:
  /// **'Đăng xuất'**
  String get profileLogout;

  /// No description provided for @profileLogoutConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Đăng xuất khỏi tài khoản này?'**
  String get profileLogoutConfirm;

  /// No description provided for @profileEditTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh sửa hồ sơ'**
  String get profileEditTitle;

  /// No description provided for @profilePersonalInfo.
  ///
  /// In vi, this message translates to:
  /// **'Thông tin cá nhân'**
  String get profilePersonalInfo;

  /// No description provided for @profileFirstName.
  ///
  /// In vi, this message translates to:
  /// **'Tên'**
  String get profileFirstName;

  /// No description provided for @profileLastName.
  ///
  /// In vi, this message translates to:
  /// **'Họ'**
  String get profileLastName;

  /// No description provided for @profileDisplayName.
  ///
  /// In vi, this message translates to:
  /// **'Tên hiển thị'**
  String get profileDisplayName;

  /// No description provided for @profilePhone.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại'**
  String get profilePhone;

  /// No description provided for @profileDateOfBirth.
  ///
  /// In vi, this message translates to:
  /// **'Ngày sinh'**
  String get profileDateOfBirth;

  /// No description provided for @profileClearDateOfBirth.
  ///
  /// In vi, this message translates to:
  /// **'Xoá ngày sinh'**
  String get profileClearDateOfBirth;

  /// No description provided for @profileSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu hồ sơ'**
  String get profileSaved;

  /// No description provided for @profileMember.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên gia đình'**
  String get profileMember;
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
      <String>['en', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
