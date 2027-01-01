<div align="center">

# 📸 SnapVerse + Dịch Tiếng Trung YOLOv8

*Ứng dụng chia sẻ ảnh phong cách Locket Widget kết hợp tính năng dịch tiếng Trung qua hình ảnh sử dụng **YOLOv8 + EasyOCR**.*

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)
![YOLOv8](https://img.shields.io/badge/AI-YOLOv8%20%2B%20EasyOCR-FFB800?logoColor=black)
![FastAPI](https://img.shields.io/badge/Backend-FastAPI-009688?logo=fastapi&logoColor=white)
![Status](https://img.shields.io/badge/Status-Completed%20%28Mock%20%2B%20YOLOv8%20API%29-success)

</div>

---

# 📖 Giới thiệu dự án

**SnapVerse** là ứng dụng chia sẻ ảnh nhanh được phát triển bằng **Flutter** (tách phiên bản mới từ dự án nhóm LTTBDD). Ngoài các luồng cốt lõi kiểu Locket (Camera, gửi ảnh kèm caption, lịch kỷ niệm theo tháng, feed ảnh dọc, bạn bè, trò chuyện, hồ sơ, cài đặt, widget màn hình chính), dự án tích hợp sâu tính năng **Dịch Tiếng Trung qua Hình Ảnh bằng YOLOv8**:

```text
Ảnh (Camera / Thư viện / Feed)
   → YOLOv8 (phát hiện vùng/đối tượng chứa chữ)
   → EasyOCR (ch_sim + en) nhận diện chữ Hán
   → pypinyin sinh phiên âm Pinyin có dấu thanh
   → Dịch sang Tiếng Việt (GoogleTranslator + từ điển offline dự phòng)
   → Overlay bản dịch trực tiếp trên ảnh & gửi kèm làm caption Locket
```

---

# 👨‍💻 Nhóm phát triển

| STT | Họ tên | Mã sinh viên | GitHub | Vai trò |
|-----|--------|--------------|--------|---------|
| 1 | Nguyễn Xuân Thắng | 24100529 | [nthagg03](https://github.com/nthagg03) | Team Leader |
| 2 | Đàm Thế Tân | 24100270 | [TanDam06](https://github.com/TanDam06) | Developer |
| 3 | Trần Phương Nam | 24100511 | [Trannam2k6](https://github.com/Trannam2k6) | Developer |

---

# ✨ Tính năng đã hoàn thiện

- **Xác thực (Auth)**: Splash, Landing, đăng ký/đăng nhập theo email, xác nhận mật khẩu, quên mật khẩu (`ResetPasswordScreen`), đồng bộ phiên đăng nhập qua `AuthProvider`.
- **Camera**: Xem trước camera thật, chuyển camera trước/sau, bật/tắt flash, phóng to `1× / 2×`, chọn ảnh từ thư viện (`image_picker`), nút chuyển nhanh chế độ **Locket ↔ Dịch Trung**.
- **Dịch Tiếng Trung qua Hình Ảnh (YOLOv8)** (`lib/features/translate/`):
  - Kết nối backend **FastAPI + Ultralytics YOLOv8 + EasyOCR** (`POST /api/v1/translate-image`).
  - **Tự động chuyển sang Demo Offline** nếu chưa bật server để vẫn trình diễn đầy đủ bounding box, Pinyin và bản dịch tiếng Việt.
  - 3 chế độ hiển thị ảnh: **Phủ bản dịch** | **Khung YOLOv8** | **Ảnh gốc**.
  - Hiển thị danh sách từng vùng chữ kèm nhãn YOLOv8, độ tin cậy, chữ Hán, Pinyin (ẩn/hiện), tiếng Việt và nút sao chép.
  - Cấu hình URL server trực tiếp trong ứng dụng (từ badge trạng thái trên màn hình dịch hoặc trong `Cài đặt`).
  - **Gửi ảnh kèm bản dịch** trực tiếp sang `SendPhotoScreen` với caption điền sẵn.
- **Lịch sử & Kỷ niệm**: Lịch ảnh động từ tháng cũ nhất đến tháng hiện tại, nhấn vào từng ảnh để xem chi tiết / xóa, xem dạng danh sách (`CalendarScreen`), tính chuỗi ngày (`streakDays`) động, nút dịch nhanh `中→Vi` ngay trên `HistoryFeedScreen`.
- **Bạn bè**: Danh sách bạn bè, tìm kiếm, **Lời mời kết bạn** (Chấp nhận / Từ chối), đề xuất kết bạn, thêm/xóa bạn đồng bộ toàn app.
- **Trò chuyện (Chat)**: Đồng bộ tin nhắn trực tiếp với `FakeChatRepository` / `ChatService`, trả lời ảnh từ `HistoryFeedScreen`, nút FAB tạo cuộc trò chuyện mới.
- **Hồ sơ & Cài đặt**: Hiển thị & chỉnh sửa tên, tiểu sử, ảnh đại diện (từ thư viện), thống kê thực (bạn bè, ảnh, chuỗi ngày), cấu hình thông báo/riêng tư/máy chủ YOLOv8, đăng xuất & xóa phiên.
- **Widget màn hình chính**: Giao diện quản lý & làm mới dữ liệu qua `home_widget`.

---

# 🏗 Cấu trúc dự án

```text
├── backend/                          # Python FastAPI + YOLOv8 + EasyOCR server
│   ├── main.py                       # REST API endpoints (/health, /api/v1/translate-image, /api/v1/translate-text)
│   ├── translator_pipeline.py        # Pipeline YOLOv8 -> EasyOCR -> Pinyin -> Dịch Việt
│   ├── requirements.txt
│   └── README.md
├── lib/
│   ├── assets/imgs/
│   ├── core/                         # services, theme, utils, widgets
│   ├── features/
│   │   ├── auth/
│   │   ├── camera/                   # Camera + SendPhotoScreen (tích hợp Dịch Trung)
│   │   ├── chat/
│   │   ├── feed/
│   │   ├── friends/                  # Quản lý bạn bè & lời mời kết bạn
│   │   ├── history/                  # Lịch động, Feed dọc, Chi tiết ảnh
│   │   ├── home_widget/
│   │   ├── profile/
│   │   ├── reactions/
│   │   ├── settings/
│   │   ├── splash/
│   │   └── translate/                # Tính năng Dịch Tiếng Trung (YOLOv8)
│   │       ├── models/translation_models.dart
│   │       ├── services/chinese_translate_service.dart
│   │       ├── widgets/translated_image_overlay.dart
│   │       └── screens/chinese_translate_screen.dart
│   ├── models/
│   ├── providers/
│   ├── repositories/
│   ├── routes/app_routes.dart
│   ├── main.dart
│   └── main_shell.dart
├── test/                             # Unit & widget tests (bao gồm chinese_translate_service_test.dart)
└── pubspec.yaml
```

---

# 🚀 Hướng dẫn chạy dự án

## 1. Chạy ứng dụng Flutter

```bash
git clone https://github.com/nthagg03/SnapVerse.git
cd SnapVerse
flutter pub get
flutter run
```

Chạy kiểm tra mã nguồn và unit tests:

```bash
flutter analyze
flutter test
```

## 2. Chạy Backend YOLOv8 Dịch Tiếng Trung (tuỳ chọn)

Xem chi tiết tại [backend/README.md](backend/README.md):

```bash
cd backend
python -m venv .venv
# Windows PowerShell:
.\.venv\Scripts\Activate.ps1
# macOS / Linux:
# source .venv/bin/activate

pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8000
```

Cấu hình địa chỉ trong app Flutter:
- **Android Emulator**: `http://10.0.2.2:8000` (mặc định)
- **iOS Simulator / Desktop**: `http://127.0.0.1:8000`
- **Thiết bị thật cùng Wi-Fi**: `http://<IP_LAN_MAY_TINH>:8000`

> Lưu ý: Bạn có thể thay thế trọng số YOLOv8 chuyên biệt cho nhận diện chữ tiếng Trung bằng biến môi trường `YOLO_MODEL_PATH=/path/to/best.pt`.

---

# 📄 License

Dự án được thực hiện phục vụ mục đích học tập cho học phần Lập trình Thiết bị Di động (2025–2026).
