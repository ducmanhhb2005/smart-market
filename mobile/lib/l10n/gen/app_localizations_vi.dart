// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appTitle => 'Đi chợ thông minh';

  @override
  String get appTagline => 'Mua đúng thứ cần · Ăn ngon · Tiết kiệm';

  @override
  String get actionRetry => 'Thử lại';

  @override
  String get actionCancel => 'Huỷ';

  @override
  String get actionConfirm => 'Xác nhận';

  @override
  String get actionDelete => 'Xoá';

  @override
  String get actionSave => 'Lưu thay đổi';

  @override
  String get actionBack => 'Quay lại';

  @override
  String get actionLoadMore => 'Tải thêm';

  @override
  String get stateEmpty => 'Chưa có dữ liệu';

  @override
  String stateLoadMoreFailed(String reason) {
    return 'Không tải được thêm. $reason';
  }

  @override
  String get offlineBanner => 'Mất kết nối mạng. Dữ liệu có thể chưa mới nhất.';

  @override
  String confirmDeleteTitle(String item) {
    return 'Xoá $item?';
  }

  @override
  String get confirmDeleteMessage => 'Thao tác này không thể hoàn tác.';

  @override
  String get errorNetwork =>
      'Không có kết nối mạng. Kiểm tra kết nối rồi thử lại.';

  @override
  String get errorTimeout => 'Máy chủ phản hồi quá lâu. Vui lòng thử lại.';

  @override
  String get errorInvalidCredentials => 'Email hoặc mật khẩu không đúng.';

  @override
  String get errorSessionExpired =>
      'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';

  @override
  String get errorForbidden => 'Bạn không có quyền thực hiện thao tác này.';

  @override
  String get errorNotFound =>
      'Không tìm thấy dữ liệu. Có thể dữ liệu đã bị xoá.';

  @override
  String get errorConflict =>
      'Dữ liệu bị trùng hoặc đã thay đổi. Vui lòng kiểm tra lại.';

  @override
  String get errorAccountTaken =>
      'Email hoặc tên đăng nhập này đã được sử dụng.';

  @override
  String get errorBadRequest =>
      'Dữ liệu gửi lên không hợp lệ. Vui lòng kiểm tra lại các trường.';

  @override
  String get errorServer => 'Máy chủ đang gặp sự cố. Vui lòng thử lại sau.';

  @override
  String get errorInvalidResponse =>
      'Dữ liệu nhận về không đúng định dạng. Vui lòng thử lại sau.';

  @override
  String get errorCancelled => 'Yêu cầu đã bị huỷ.';

  @override
  String get errorNoActiveGroup => 'Bạn chưa chọn nhóm gia đình.';

  @override
  String get errorUnknown => 'Đã có lỗi xảy ra. Vui lòng thử lại.';

  @override
  String validationRequired(String field) {
    return '$field không được để trống.';
  }

  @override
  String get validationEmail => 'Email không đúng định dạng.';

  @override
  String validationTooLong(String field, int max) {
    return '$field không được dài quá $max ký tự.';
  }

  @override
  String validationPasswordLength(int min, int max) {
    return 'Mật khẩu phải có từ $min đến $max ký tự.';
  }

  @override
  String get validationPasswordMismatch => 'Mật khẩu xác nhận không khớp.';

  @override
  String validationUsername(int min, int max) {
    return 'Tên đăng nhập gồm $min–$max ký tự: chữ không dấu, số, dấu chấm, gạch dưới hoặc gạch ngang.';
  }

  @override
  String validationPositiveNumber(String field) {
    return '$field phải là số lớn hơn 0.';
  }

  @override
  String validationDateNotBefore(String field, String other) {
    return '$field không được trước $other.';
  }

  @override
  String get navHome => 'Khám phá';

  @override
  String get navShopping => 'Đi chợ';

  @override
  String get navFridge => 'Tủ lạnh';

  @override
  String get navMeals => 'Nấu ăn';

  @override
  String get navFamily => 'Gia đình';

  @override
  String get comingSoon => 'Tính năng đang được xây dựng';

  @override
  String get authEmail => 'Email';

  @override
  String get authEmailHint => 'Nhập email của bạn';

  @override
  String get authPassword => 'Mật khẩu';

  @override
  String get authPasswordHint => 'Tối thiểu 8 ký tự';

  @override
  String get authConfirmPassword => 'Xác nhận mật khẩu';

  @override
  String get authConfirmPasswordHint => 'Nhập lại mật khẩu';

  @override
  String get authUsername => 'Tên đăng nhập';

  @override
  String get authUsernameHint => 'Ví dụ: minhanh';

  @override
  String get authLogin => 'Đăng nhập';

  @override
  String get authLoginTitle => 'Đăng nhập tài khoản';

  @override
  String get authNoAccount => 'Chưa có tài khoản? Đăng ký';

  @override
  String get authRegisterTitle => 'Tạo tài khoản mới';

  @override
  String get authRegisterSubtitle =>
      'Bắt đầu quản lý bữa ăn và việc đi chợ cùng gia đình.';

  @override
  String get authRegister => 'Tạo tài khoản';

  @override
  String get authHaveAccount => 'Đã có tài khoản? Đăng nhập';

  @override
  String get authSessionExpired =>
      'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';

  @override
  String authRestoreFailed(String reason) {
    return 'Không khôi phục được phiên đăng nhập. $reason';
  }

  @override
  String get authRegisteredPending =>
      'Đã tạo tài khoản. Vui lòng xác thực email rồi đăng nhập.';

  @override
  String get authRegisteredSignIn => 'Đã tạo tài khoản. Vui lòng đăng nhập.';

  @override
  String authFakeApiHint(String email, String password) {
    return 'Chế độ dữ liệu thử: $email / $password';
  }

  @override
  String homeGreeting(String name) {
    return 'Xin chào, $name';
  }

  @override
  String get homeSubtitle => 'Gia đình của bạn hôm nay thế nào?';

  @override
  String get profileTitle => 'Tài khoản của tôi';

  @override
  String get profileEdit => 'Sửa hồ sơ';

  @override
  String get profileEditSubtitle => 'Họ tên, ngày sinh và thông tin cá nhân';

  @override
  String get profileNotCreated =>
      'Tài khoản này chưa có hồ sơ nên chưa sửa được.';

  @override
  String get profileLogout => 'Đăng xuất';

  @override
  String get profileLogoutConfirm => 'Đăng xuất khỏi tài khoản này?';

  @override
  String get profileEditTitle => 'Chỉnh sửa hồ sơ';

  @override
  String get profilePersonalInfo => 'Thông tin cá nhân';

  @override
  String get profileFirstName => 'Tên';

  @override
  String get profileLastName => 'Họ';

  @override
  String get profileDisplayName => 'Tên hiển thị';

  @override
  String get profilePhone => 'Số điện thoại';

  @override
  String get profileDateOfBirth => 'Ngày sinh';

  @override
  String get profileClearDateOfBirth => 'Xoá ngày sinh';

  @override
  String get profileSaved => 'Đã lưu hồ sơ';

  @override
  String get profileMember => 'Thành viên gia đình';
}
