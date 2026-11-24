# Chạy Đi chợ thông minh trên Windows

Web quản trị chạy ở cổng **3001**, API ở **3002** và Flutter mở trên Chrome ở **7357**. Dùng ba cửa sổ PowerShell để các tiến trình chạy song song.

## 1. Backend

Bật Docker Desktop. Chạy từ PowerShell đầu tiên.

```powershell
Set-Location D:\smart-market\api
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
npm.cmd ci
docker compose up -d --wait
npm.cmd run migration:run
npm.cmd run seed
$env:APP_PORT = '3002'
$env:CORS_ORIGIN = 'http://localhost:3001,http://localhost:7357'
npm.cmd run start:dev
```

Docker chạy PostgreSQL, Redis và Mailpit. Migration tạo cấu trúc bảng. Seed thêm vai trò và quyền mặc định, giữ nguyên ID của quyền đã có. NestJS tiếp nhận request tại `http://localhost:3002/api/v1`.

Khi đăng ký hoặc đặt lại mật khẩu trên Mobile, mở [Mailpit](http://localhost:8025) để lấy mã 6 chữ số. Mailpit giữ thư trên máy trong môi trường phát triển. Khi triển khai, dùng tài khoản Resend và địa chỉ gửi đã xác minh qua `MARKET_RESEND_API_KEY` và `MARKET_MAIL_FROM`.

## 2. Web quản trị

Chạy phần sau trong PowerShell thứ hai. Tạo tài khoản quản trị ban đầu một lần bằng email mới. Nhập mật khẩu khi PowerShell hỏi.

```powershell
Set-Location D:\smart-market\api
$env:MARKET_ADMIN_EMAIL = Read-Host 'Email quản trị'
$adminPassword = Read-Host 'Mật khẩu quản trị từ 12 ký tự' -AsSecureString
$env:MARKET_ADMIN_PASSWORD = [System.Net.NetworkCredential]::new('', $adminPassword).Password
try { npm.cmd run admin:create } finally {
  Remove-Item Env:MARKET_ADMIN_PASSWORD, Env:MARKET_ADMIN_EMAIL
  Remove-Variable adminPassword
}
```

```powershell
Set-Location D:\smart-market\web
npm.cmd ci
$env:MARKET_API_URL = 'http://localhost:3002/api/v1'
npm.cmd run dev -- --port 3001
```

Đăng nhập tại [trang quản trị](http://localhost:3001). Trong mục **Tài khoản** có tìm kiếm, đổi vai trò, đổi trạng thái và xóa tài khoản. Các mục còn lại quản lý danh mục thực phẩm, đơn vị đo và xem nhật ký.

## 3. Mobile

Chạy trong PowerShell thứ ba. Nếu PowerShell đã nhận lệnh `flutter`, dùng phần lệnh bắt đầu từ `flutter pub get`.

```powershell
Set-Location D:\smart-market\mobile
$env:Path = 'D:\devtools\flutter\bin;D:\devtools\android-sdk\platform-tools;' + $env:Path
$env:PUB_CACHE = 'D:\devtools\pub-cache'
flutter pub get
flutter run -d chrome --web-port=7357 --dart-define=API_BASE_URL=http://localhost:3002/api/v1 --dart-define=USE_FAKE_API=false
```

Chrome hiển thị giao diện Flutter của người dùng. Đăng ký một tài khoản, xác thực mã trong Mailpit rồi đăng nhập. Tạo nhóm đầu tiên trong tab **Gia đình**. Tài khoản thứ hai có thể yêu cầu tham gia bằng mã mời, sau đó trưởng nhóm duyệt yêu cầu trên Mobile.

Với Android Emulator, thay `-d chrome --web-port=7357` bằng `-d <mã thiết bị>` và thay `localhost` bằng `10.0.2.2`. Dùng `flutter devices` để xem mã thiết bị. Bản phát hành yêu cầu URL API dùng HTTPS.

## Dừng ứng dụng

Nhấn `Ctrl+C` trong ba PowerShell đang chạy. Nếu muốn tạm dừng dịch vụ Docker và giữ dữ liệu, chạy `docker compose stop` trong thư mục `api`.
