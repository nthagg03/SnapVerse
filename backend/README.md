# Backend Dịch Tiếng Trung Qua Hình Ảnh (FastAPI + YOLOv8)

Server Python nhận ảnh từ ứng dụng Flutter **SnapVerse**, thực hiện pipeline:

`Ảnh đầu vào` → **YOLOv8** (phát hiện vùng/đối tượng chứa chữ) → **EasyOCR** (`ch_sim`, `en`) → **Pinyin** (`pypinyin`) → **Dịch Tiếng Việt** (`deep-translator` + từ điển offline dự phòng) → trả JSON tọa độ `bbox` chuẩn hóa `[0..1]`.

## 1. Cài đặt môi trường

Yêu cầu Python 3.10+.

```bash
cd backend
python -m venv .venv
```

Kích hoạt virtualenv:

- Windows PowerShell:
  ```powershell
  .\.venv\Scripts\Activate.ps1
  ```
- macOS / Linux:
  ```bash
  source .venv/bin/activate
  ```

Cài thư viện:

```bash
pip install -r requirements.txt
```

> Lần chạy đầu tiên, `ultralytics` sẽ tự tải trọng số mặc định `yolov8n.pt` và `easyocr` sẽ tải bộ model OCR `ch_sim` + `en`.

## 2. Chạy server

```bash
uvicorn main:app --host 0.0.0.0 --port 8000
```

Kiểm tra nhanh:

- Swagger UI: `http://127.0.0.1:8000/docs`
- Health check: `http://127.0.0.1:8000/health`

## 3. Kết nối từ Flutter App

| Môi trường chạy app | Địa chỉ nhập trong app |
|---|---|
| Android Emulator | `http://10.0.2.2:8000` (mặc định) |
| iOS Simulator / Windows / macOS | `http://127.0.0.1:8000` |
| Điện thoại thật (cùng Wi-Fi) | `http://<IP_LAN_MAY_TINH>:8000` |

> Nếu chưa bật server, ứng dụng Flutter sẽ tự động chuyển sang chế độ **Demo Offline** để bạn vẫn xem được luồng khoanh vùng bounding box, Pinyin, bản dịch tiếng Việt và gửi ảnh kèm caption.

## 4. Thay thế trọng số YOLOv8 chuyên biệt cho chữ tiếng Trung

Pipeline hỗ trợ gắn bất kỳ model YOLOv8 (`.pt`) nào đã train cho phát hiện vùng chữ tiếng Trung (ví dụ `chinese_text_yolov8s.pt`) thông qua biến môi trường `YOLO_MODEL_PATH`:

- Windows PowerShell:
  ```powershell
  $env:YOLO_MODEL_PATH="models/chinese_text_yolov8s.pt"
  uvicorn main:app --host 0.0.0.0 --port 8000
  ```
- macOS / Linux:
  ```bash
  YOLO_MODEL_PATH=models/chinese_text_yolov8s.pt uvicorn main:app --host 0.0.0.0 --port 8000
  ```

## 5. API Endpoints

### `GET /health`
Trả về trạng thái server:
```json
{
  "status": "ok",
  "model": "yolov8n.pt",
  "yolo_loaded": true,
  "ocr_ready": true
}
```

### `POST /api/v1/translate-image`
`multipart/form-data`:
- `file`: ảnh (`image/jpeg` hoặc `image/png`)
- `conf`: ngưỡng confidence YOLOv8 (mặc định `0.25`)
- `include_pinyin`: `true` | `false` (mặc định `true`)

### `POST /api/v1/translate-text`
`application/json`:
```json
{
  "text": "你好，欢迎光临",
  "include_pinyin": true
}
```
