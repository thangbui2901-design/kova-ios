# Hướng dẫn build file `.ipa` và cài Kova lên iPhone (từ Windows)

Vì Apple chỉ cho phép biên dịch ứng dụng iOS bằng Xcode trên macOS, dự án **Kova** đã được cấu hình sẵn workflow tự động chạy trên máy ảo macOS của **GitHub Actions** (miễn phí).

## Bước 1 — Đẩy mã nguồn lên GitHub
1. Tạo 1 repository mới trên GitHub (ví dụ `kova-ios` — có thể để Public để build macOS miễn phí không giới hạn, hoặc Private dùng quota miễn phí hàng tháng).
2. Mở PowerShell tại `d:\App` và chạy:
   ```powershell
   git remote add origin https://github.com/<ten-github-cua-ban>/kova-ios.git
   git push -u origin main
   ```

## Bước 2 — Tải file `Kova-iOS-v1.0.0.ipa`
1. Vào tab **Actions** trên GitHub repository của bạn.
2. Chọn workflow **Build Kova iOS IPA** (sẽ tự động chạy ngay sau khi bạn `git push`, mất khoảng 3–4 phút).
3. Khi dấu tích xanh hiện lên, cuộn xuống mục **Artifacts** và bấm tải **Kova-iOS-IPA**, giải nén lấy file `Kova-iOS-v1.0.0.ipa`.

## Bước 3 — Cài file `.ipa` lên iPhone (không cần Apple Developer \$99)
- **Cách dễ nhất trên Windows (Sideloadly):**
  1. Cài [Sideloadly](https://sideloadly.io/) + iTunes (bản tải từ apple.com, không phải Microsoft Store) trên Windows.
  2. Cắm iPhone vào máy tính bằng cáp USB, chọn **Tin cậy máy tính này**.
  3. Kéo thả file `Kova-iOS-v1.0.0.ipa` vào Sideloadly, nhập Apple ID của bạn và bấm **Start**.
  4. Trên iPhone: vào **Cài đặt → Cài đặt chung → Quản lý VPN & Thiết bị** → chọn email Apple ID của bạn → bấm **Tin cậy**.
  5. Mở **Kova** và trải nghiệm Face ID thật cùng biểu tượng Sáng/Tối gốc trên màn hình chính iPhone!

- **Hoặc dùng AltStore / SideStore / TrollStore:** Chỉ cần mở file `Kova-iOS-v1.0.0.ipa` trực tiếp bằng ứng dụng đó.
- **Nếu muốn dùng Codemagic thay GitHub Actions:** Dự án đã có sẵn file `codemagic.yaml` ở thư mục gốc, chỉ cần kết nối repo trên [codemagic.io](https://codemagic.io) (miễn phí 500 phút macOS M2/tháng).
