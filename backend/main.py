"""FastAPI server for YOLOv8 Chinese image translation."""

from __future__ import annotations

import asyncio
import logging

from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

from translator_pipeline import ChineseImageTranslatorPipeline

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("locket_yolov8_translator")

app = FastAPI(
    title="Locket YOLOv8 Chinese Image Translator",
    description="API phát hiện vùng chữ bằng YOLOv8, OCR tiếng Trung (EasyOCR), sinh Pinyin và dịch sang tiếng Việt.",
    version="1.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

pipeline = ChineseImageTranslatorPipeline()


class TranslateTextRequest(BaseModel):
    text: str
    include_pinyin: bool = True


@app.get("/health")
async def health() -> dict[str, object]:
    """Kiểm tra trạng thái server và mô hình YOLOv8/EasyOCR."""
    return {
        "status": "ok",
        "model": pipeline.model_path,
        "yolo_loaded": pipeline.yolo_loaded,
        "ocr_ready": pipeline.ocr_ready,
    }


@app.post("/api/v1/translate-image")
async def translate_image(
    file: UploadFile = File(...),
    conf: float = Form(0.25),
    include_pinyin: bool = Form(True),
) -> dict[str, object]:
    """Nhận ảnh upload, chạy YOLOv8 + EasyOCR + Pinyin + dịch Trung → Việt."""
    try:
        image_bytes = await file.read()
    except Exception as exc:
        raise HTTPException(status_code=400, detail=f"Không đọc được file ảnh: {exc}") from exc

    if not image_bytes:
        raise HTTPException(status_code=400, detail="File ảnh rỗng")

    clamped_conf = max(0.05, min(0.95, float(conf)))

    try:
        result = await asyncio.to_thread(
            pipeline.translate_image,
            image_bytes,
            clamped_conf,
            include_pinyin,
        )
        return result
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except Exception as exc:
        logger.exception("Image translation failed")
        raise HTTPException(status_code=500, detail=f"Lỗi xử lý ảnh: {exc}") from exc


@app.post("/api/v1/translate-text")
async def translate_text(payload: TranslateTextRequest) -> dict[str, object]:
    """Dịch nhanh một đoạn văn bản tiếng Trung kèm Pinyin."""
    if not payload.text.strip():
        raise HTTPException(status_code=400, detail="Nội dung text không được để trống")
    try:
        return await asyncio.to_thread(
            pipeline.translate_text,
            payload.text,
            payload.include_pinyin,
        )
    except Exception as exc:
        logger.exception("Text translation failed")
        raise HTTPException(status_code=500, detail=f"Lỗi dịch văn bản: {exc}") from exc
