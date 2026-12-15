enum MarketUpdateArea {
  home(0),
  shopping(1),
  fridge(2),
  cooking(3),
  family(4);

  const MarketUpdateArea(this.tab);

  final int tab;
}

enum MarketUpdateScreen {
  s11('Tìm thực phẩm', MarketUpdateArea.shopping),
  s12('Duyệt theo danh mục', MarketUpdateArea.shopping),
  s17('Thêm nhanh vào danh sách', MarketUpdateArea.shopping),
  s14('Tạo danh sách đi chợ', MarketUpdateArea.shopping),
  s20('Chế độ đang đi chợ', MarketUpdateArea.shopping),
  s21('Ghi nhận đã mua', MarketUpdateArea.shopping),
  s22('Cảnh báo mua trùng', MarketUpdateArea.shopping),
  s23('Hoàn tất đi chợ', MarketUpdateArea.shopping),
  s24('Lịch sử danh sách', MarketUpdateArea.shopping),
  s26('Thêm thực phẩm', MarketUpdateArea.fridge),
  s29('Ghi nhận sử dụng / bỏ đi', MarketUpdateArea.fridge),
  s30('Nhập hàng vừa mua', MarketUpdateArea.fridge),
  s31('Cảnh báo hạn dùng', MarketUpdateArea.fridge),
  s34('Tìm công thức', MarketUpdateArea.cooking),
  s39('Chỉnh khẩu phần món ăn', MarketUpdateArea.cooking),
  s42('Thực đơn AI gợi ý', MarketUpdateArea.cooking),
  s43('Tổng hợp nguyên liệu', MarketUpdateArea.cooking),
  s44('Tạo danh sách từ phần thiếu', MarketUpdateArea.cooking),
  s46('Tạo nhóm gia đình', MarketUpdateArea.family),
  s48('Mời thành viên', MarketUpdateArea.family),
  s50('Quyền của thành viên', MarketUpdateArea.family),
  s54('Chi tiêu mua sắm', MarketUpdateArea.home),
  s55('Lịch sử giao dịch', MarketUpdateArea.home),
  s56('Thực phẩm tiêu thụ / lãng phí', MarketUpdateArea.home),
  s65('Danh sách chưa có món', MarketUpdateArea.shopping),
  s66('Mất kết nối', MarketUpdateArea.home),
  s67('Bạn không có quyền truy cập', MarketUpdateArea.home),
  n68('Trợ lý đi chợ AI', MarketUpdateArea.cooking),
  n69('Thực đơn AI đề xuất', MarketUpdateArea.cooking),
  n70('Nguyên liệu còn thiếu', MarketUpdateArea.cooking),
  n71('Xem lại và xác nhận lưu', MarketUpdateArea.cooking),
  n72('Kết quả lưu', MarketUpdateArea.cooking);

  const MarketUpdateScreen(this.title, this.area);

  final String title;
  final MarketUpdateArea area;
  String get code => name.toUpperCase();

  static MarketUpdateScreen? fromCode(String? code) =>
      values.where((screen) => screen.code == code?.toUpperCase()).firstOrNull;
}
