"""YOLOv8 + EasyOCR + Pinyin + Vietnamese translation pipeline."""

from __future__ import annotations

import io
import logging
import os
import re
import time
from typing import Any

import numpy as np
from PIL import Image, UnidentifiedImageError

logger = logging.getLogger(__name__)

_CHINESE_CHAR_RE = re.compile(r"[\u4e00-\u9fff]")

_OFFLINE_DICT: dict[str, str] = {
    "你好": "Xin chào",
    "谢谢": "Cảm ơn",
    "欢迎": "Chào mừng",
    "欢迎光临": "Chào mừng quý khách",
    "营业中": "Đang mở cửa",
    "出口": "Lối ra",
    "入口": "Lối vào",
    "菜单": "Thực đơn",
    "结账": "Thanh toán",
    "买单": "Tính tiền",
    "咖啡": "Cà phê",
    "奶茶": "Trà sữa",
    "珍珠奶茶": "Trà sữa trân châu",
    "牛肉面": "Mì bò",
    "蛋炒饭": "Cơm chiên trứng",
    "麻辣烫": "Lẩu cay Malatang",
    "饺子": "Sủi cảo",
    "小笼包": "Tiểu long bao",
    "红烧肉": "Thịt kho tàu",
    "冰红茶": "Trà chanh đá",
    "注意安全": "Chú ý an toàn",
    "禁止吸烟": "Cấm hút thuốc",
    "洗手间": "Nhà vệ sinh",
    "地铁站": "Ga tàu điện ngầm",
    "北京": "Bắc Kinh",
    "上海": "Thượng Hải",
    "价格": "Giá tiền",
    "元": "Nhân dân tệ",
    "折扣": "Giảm giá",
    "半价": "Giảm nửa giá",
    "慢行": "Đi chậm",
    "请勿拍照": "Vui lòng không chụp ảnh",
    "小心台阶": "Cẩn thận bậc thang",
    "今日特价": "Ưu đãi đặc biệt hôm nay",
    "招牌菜": "Món đặc trưng",
    "不要辣": "Không cay",
    "微辣": "Cay nhẹ",
    "大杯": "Cỡ lớn",
    "中杯": "Cỡ vừa",
    "少糖": "Ít đường",
    "去冰": "Không đá",
    "早上好": "Chào buổi sáng",
    "晚上好": "Chào buổi tối",
    "再见": "Tạm biệt",
    "多少钱": "Bao nhiêu tiền?",
}


def _contains_chinese(text: str) -> bool:
    return bool(_CHINESE_CHAR_RE.search(text))


def _clamp01(value: float) -> float:
    return max(0.0, min(1.0, float(value)))


def _box_iou(a: tuple[int, int, int, int], b: tuple[int, int, int, int]) -> float:
    ax1, ay1, ax2, ay2 = a
    bx1, by1, bx2, by2 = b
    ix1 = max(ax1, bx1)
    iy1 = max(ay1, by1)
    ix2 = min(ax2, bx2)
    iy2 = min(ay2, by2)
    iw = max(0, ix2 - ix1)
    ih = max(0, iy2 - iy1)
    inter = iw * ih
    if inter <= 0:
        return 0.0
    area_a = max(0, ax2 - ax1) * max(0, ay2 - ay1)
    area_b = max(0, bx2 - bx1) * max(0, by2 - by1)
    union = area_a + area_b - inter
    return inter / union if union > 0 else 0.0


def _polygon_to_xyxy(polygon: list[Any], offset_x: int = 0, offset_y: int = 0) -> tuple[int, int, int, int]:
    xs = [float(pt[0]) + offset_x for pt in polygon]
    ys = [float(pt[1]) + offset_y for pt in polygon]
    return int(round(min(xs))), int(round(min(ys))), int(round(max(xs))), int(round(max(ys)))


def _offline_translate(text: str) -> str:
    cleaned = text.strip()
    if cleaned in _OFFLINE_DICT:
        return _OFFLINE_DICT[cleaned]
    matched_parts: list[str] = []
    remaining = cleaned
    for zh, vi in sorted(_OFFLINE_DICT.items(), key=lambda kv: len(kv[0]), reverse=True):
        if zh in remaining:
            matched_parts.append(f"{vi} ({zh})")
            remaining = remaining.replace(zh, " ")
    if matched_parts:
        return " • ".join(matched_parts)
    return f"[Bản dịch offline chưa có sẵn] {cleaned}"


class ChineseImageTranslatorPipeline:
    """Pipeline kết hợp YOLOv8 phát hiện vùng, EasyOCR nhận diện chữ Hán, pypinyin và dịch Việt."""

    def __init__(self, model_path: str | None = None) -> None:
        self.model_path = (model_path or os.getenv("YOLO_MODEL_PATH") or "yolov8n.pt").strip()
        self.yolo_model: Any = None
        self.ocr_reader: Any = None
        self.yolo_loaded: bool = False
        self.ocr_ready: bool = False
        self._translator: Any = None

    def _ensure_yolo(self) -> Any:
        if self.yolo_model is not None:
            return self.yolo_model
        try:
            from ultralytics import YOLO

            logger.info("Loading YOLOv8 model from %s", self.model_path)
            self.yolo_model = YOLO(self.model_path)
            self.yolo_loaded = True
        except Exception as exc:
            logger.warning("Could not load YOLOv8 model '%s': %s", self.model_path, exc)
            self.yolo_loaded = False
            self.yolo_model = None
        return self.yolo_model

    def _ensure_ocr(self) -> Any:
        if self.ocr_reader is not None:
            return self.ocr_reader
        try:
            import easyocr

            gpu = False
            try:
                import torch

                gpu = bool(torch.cuda.is_available())
            except Exception:
                gpu = False
            logger.info("Loading EasyOCR reader (ch_sim, en), gpu=%s", gpu)
            self.ocr_reader = easyocr.Reader(["ch_sim", "en"], gpu=gpu)
            self.ocr_ready = True
        except Exception as exc:
            logger.warning("Could not initialize EasyOCR: %s", exc)
            self.ocr_ready = False
            self.ocr_reader = None
        return self.ocr_reader

    def _to_pinyin(self, text: str) -> str:
        try:
            from pypinyin import Style, lazy_pinyin

            return " ".join(lazy_pinyin(text, style=Style.TONE)).strip()
        except Exception as exc:
            logger.debug("pypinyin failed: %s", exc)
            return ""

    def _translate_zh_to_vi(self, text: str) -> str:
        cleaned = text.strip()
        if not cleaned:
            return ""
        try:
            from deep_translator import GoogleTranslator

            if self._translator is None:
                self._translator = GoogleTranslator(source="zh-CN", target="vi")
            translated = self._translator.translate(cleaned)
            if translated and translated.strip():
                return translated.strip()
        except Exception as exc:
            logger.debug("GoogleTranslator unavailable, falling back to dict: %s", exc)
        return _offline_translate(cleaned)

    def translate_text(self, text: str, include_pinyin: bool = True) -> dict[str, Any]:
        cleaned = text.strip()
        if not cleaned:
            return {
                "chinese_text": "",
                "pinyin": "",
                "vietnamese_text": "",
            }
        return {
            "chinese_text": cleaned,
            "pinyin": self._to_pinyin(cleaned) if include_pinyin else "",
            "vietnamese_text": self._translate_zh_to_vi(cleaned),
        }

    def _detect_yolo_boxes(
        self, img_np: np.ndarray, conf_threshold: float, width: int, height: int
    ) -> list[dict[str, Any]]:
        model = self._ensure_yolo()
        if model is None:
            return []
        boxes_out: list[dict[str, Any]] = []
        results = model.predict(img_np, conf=conf_threshold, verbose=False)
        for result in results:
            names = getattr(result, "names", {}) or {}
            boxes = getattr(result, "boxes", None)
            if boxes is None:
                continue
            for box in boxes:
                xyxy = box.xyxy[0].tolist()
                x1 = max(0, min(width - 1, int(round(xyxy[0]))))
                y1 = max(0, min(height - 1, int(round(xyxy[1]))))
                x2 = max(x1 + 1, min(width, int(round(xyxy[2]))))
                y2 = max(y1 + 1, min(height, int(round(xyxy[3]))))
                conf = float(box.conf[0].item()) if box.conf is not None else 0.0
                cls_id = int(box.cls[0].item()) if box.cls is not None else -1
                label = str(names.get(cls_id, "region"))
                boxes_out.append(
                    {
                        "xyxy": (x1, y1, x2, y2),
                        "conf": conf,
                        "label": label,
                    }
                )
        return boxes_out

    def _run_ocr_on_crop(
        self,
        ocr: Any,
        img_np: np.ndarray,
        xyxy: tuple[int, int, int, int],
        yolo_label: str,
        yolo_conf: float,
        padding: int = 8,
    ) -> list[dict[str, Any]]:
        h, w = img_np.shape[:2]
        x1, y1, x2, y2 = xyxy
        cx1 = max(0, x1 - padding)
        cy1 = max(0, y1 - padding)
        cx2 = min(w, x2 + padding)
        cy2 = min(h, y2 + padding)
        if cx2 <= cx1 or cy2 <= cy1:
            return []
        crop = img_np[cy1:cy2, cx1:cx2]
        candidates: list[dict[str, Any]] = []
        for polygon, text, ocr_conf in ocr.readtext(crop):
            cleaned = str(text).strip()
            if not cleaned:
                continue
            gx1, gy1, gx2, gy2 = _polygon_to_xyxy(polygon, offset_x=cx1, offset_y=cy1)
            gx1 = max(0, min(w - 1, gx1))
            gy1 = max(0, min(h - 1, gy1))
            gx2 = max(gx1 + 1, min(w, gx2))
            gy2 = max(gy1 + 1, min(h, gy2))
            combined_conf = float(ocr_conf) * 0.7 + float(yolo_conf) * 0.3
            candidates.append(
                {
                    "text": cleaned,
                    "xyxy": (gx1, gy1, gx2, gy2),
                    "confidence": _clamp01(combined_conf),
                    "yolo_label": yolo_label,
                    "from_yolo": True,
                }
            )
        return candidates

    def translate_image(
        self,
        image_bytes: bytes,
        conf_threshold: float = 0.25,
        include_pinyin: bool = True,
    ) -> dict[str, Any]:
        if not image_bytes:
            raise ValueError("Empty image payload")

        start = time.perf_counter()
        try:
            pil_image = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        except (UnidentifiedImageError, OSError) as exc:
            raise ValueError(f"Invalid image data: {exc}") from exc

        img_np = np.array(pil_image)
        height, width = img_np.shape[:2]

        yolo_boxes = self._detect_yolo_boxes(img_np, conf_threshold, width, height)
        ocr = self._ensure_ocr()

        raw_candidates: list[dict[str, Any]] = []
        if ocr is not None:
            # 1) Run OCR inside each YOLOv8 detected region
            for box in yolo_boxes:
                try:
                    crop_items = self._run_ocr_on_crop(
                        ocr=ocr,
                        img_np=img_np,
                        xyxy=box["xyxy"],
                        yolo_label=box["label"],
                        yolo_conf=box["conf"],
                    )
                    raw_candidates.extend(crop_items)
                except Exception as exc:
                    logger.debug("Crop OCR error for box %s: %s", box, exc)

            # 2) Run full-image OCR so text outside COCO objects is never missed
            try:
                for polygon, text, ocr_conf in ocr.readtext(img_np):
                    cleaned = str(text).strip()
                    if not cleaned:
                        continue
                    xyxy = _polygon_to_xyxy(polygon)
                    x1 = max(0, min(width - 1, xyxy[0]))
                    y1 = max(0, min(height - 1, xyxy[1]))
                    x2 = max(x1 + 1, min(width, xyxy[2]))
                    y2 = max(y1 + 1, min(height, xyxy[3]))
                    full_box = (x1, y1, x2, y2)

                    duplicate = False
                    for existing in raw_candidates:
                        if _box_iou(existing["xyxy"], full_box) > 0.45:
                            duplicate = True
                            if float(ocr_conf) > existing["confidence"] and not existing["from_yolo"]:
                                existing["text"] = cleaned
                                existing["confidence"] = _clamp01(float(ocr_conf))
                            break

                    if not duplicate:
                        # Associate with overlapping YOLOv8 box if present
                        matched_label = "text"
                        for box in yolo_boxes:
                            if _box_iou(box["xyxy"], full_box) > 0.15:
                                matched_label = box["label"]
                                break
                        raw_candidates.append(
                            {
                                "text": cleaned,
                                "xyxy": full_box,
                                "confidence": _clamp01(float(ocr_conf)),
                                "yolo_label": matched_label,
                                "from_yolo": matched_label != "text",
                            }
                        )
            except Exception as exc:
                logger.warning("Full-image OCR failed: %s", exc)

        # Prefer regions containing Chinese characters when present
        zh_candidates = [c for c in raw_candidates if _contains_chinese(c["text"])]
        selected = zh_candidates if zh_candidates else raw_candidates

        # Sort top-to-bottom, then left-to-right
        selected.sort(key=lambda item: (item["xyxy"][1] // 24, item["xyxy"][0]))

        regions: list[dict[str, Any]] = []
        chinese_parts: list[str] = []
        pinyin_parts: list[str] = []
        vietnamese_parts: list[str] = []

        for idx, item in enumerate(selected):
            text_zh = item["text"]
            pinyin = self._to_pinyin(text_zh) if include_pinyin else ""
            text_vi = self._translate_zh_to_vi(text_zh)
            x1, y1, x2, y2 = item["xyxy"]

            bbox = {
                "x": _clamp01(x1 / width),
                "y": _clamp01(y1 / height),
                "width": _clamp01((x2 - x1) / width),
                "height": _clamp01((y2 - y1) / height),
            }

            regions.append(
                {
                    "id": f"reg_{idx}",
                    "chinese_text": text_zh,
                    "pinyin": pinyin,
                    "vietnamese_text": text_vi,
                    "confidence": round(float(item["confidence"]), 4),
                    "yolo_label": item["yolo_label"],
                    "bbox": bbox,
                }
            )
            chinese_parts.append(text_zh)
            if pinyin:
                pinyin_parts.append(pinyin)
            if text_vi:
                vietnamese_parts.append(text_vi)

        elapsed_ms = int(round((time.perf_counter() - start) * 1000))
        engine_name = (
            "yolov8+easyocr"
            if (self.yolo_loaded and self.ocr_ready)
            else ("easyocr_only" if self.ocr_ready else "yolov8_only")
        )

        return {
            "success": True,
            "model": self.model_path,
            "engine": engine_name,
            "image_width": width,
            "image_height": height,
            "processing_time_ms": elapsed_ms,
            "regions": regions,
            "full_chinese_text": " ".join(chinese_parts).strip(),
            "full_pinyin": " ".join(pinyin_parts).strip(),
            "full_vietnamese_text": "\n".join(vietnamese_parts).strip(),
        }
