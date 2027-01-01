import 'dart:typed_data';

class NormalizedBBox {
  final double x;
  final double y;
  final double width;
  final double height;

  const NormalizedBBox({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  static double _clamp01(dynamic raw, {double fallback = 0.0}) {
    if (raw is num) {
      return raw.toDouble().clamp(0.0, 1.0);
    }
    if (raw is String) {
      final parsed = double.tryParse(raw);
      if (parsed != null) return parsed.clamp(0.0, 1.0);
    }
    return fallback.clamp(0.0, 1.0);
  }

  factory NormalizedBBox.fromJson(Map<String, dynamic> json) {
    final x = _clamp01(json['x']);
    final y = _clamp01(json['y']);
    final rawW = _clamp01(json['width'], fallback: 0.2);
    final rawH = _clamp01(json['height'], fallback: 0.08);
    final maxW = (1.0 - x).clamp(0.0, 1.0);
    final maxH = (1.0 - y).clamp(0.0, 1.0);
    return NormalizedBBox(
      x: x,
      y: y,
      width: rawW.clamp(0.0, maxW),
      height: rawH.clamp(0.0, maxH),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'x': x,
      'y': y,
      'width': width,
      'height': height,
    };
  }
}

class TranslatedRegion {
  final String id;
  final String chineseText;
  final String pinyin;
  final String vietnameseText;
  final double confidence;
  final String yoloLabel;
  final NormalizedBBox bbox;

  const TranslatedRegion({
    required this.id,
    required this.chineseText,
    required this.pinyin,
    required this.vietnameseText,
    required this.confidence,
    required this.yoloLabel,
    required this.bbox,
  });

  factory TranslatedRegion.fromJson(Map<String, dynamic> json) {
    final rawConf = json['confidence'];
    final conf = rawConf is num ? rawConf.toDouble().clamp(0.0, 1.0) : 0.0;
    final rawBBox = json['bbox'];
    final bboxMap = rawBBox is Map<String, dynamic>
        ? rawBBox
        : (rawBBox is Map ? Map<String, dynamic>.from(rawBBox) : <String, dynamic>{});

    return TranslatedRegion(
      id: (json['id'] ?? '').toString(),
      chineseText: (json['chinese_text'] ?? '').toString(),
      pinyin: (json['pinyin'] ?? '').toString(),
      vietnameseText: (json['vietnamese_text'] ?? '').toString(),
      confidence: conf,
      yoloLabel: (json['yolo_label'] ?? 'text').toString(),
      bbox: NormalizedBBox.fromJson(bboxMap),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'chinese_text': chineseText,
      'pinyin': pinyin,
      'vietnamese_text': vietnameseText,
      'confidence': confidence,
      'yolo_label': yoloLabel,
      'bbox': bbox.toJson(),
    };
  }
}

class ImageTranslationResult {
  final String id;
  final String? imagePath;
  final Uint8List? imageBytes;
  final String modelName;
  final String engine;
  final bool isFallback;
  final int processingTimeMs;
  final DateTime createdAt;
  final List<TranslatedRegion> regions;
  final String fullChineseText;
  final String fullPinyin;
  final String fullVietnameseText;

  const ImageTranslationResult({
    required this.id,
    this.imagePath,
    this.imageBytes,
    required this.modelName,
    required this.engine,
    required this.isFallback,
    required this.processingTimeMs,
    required this.createdAt,
    required this.regions,
    required this.fullChineseText,
    required this.fullPinyin,
    required this.fullVietnameseText,
  });

  factory ImageTranslationResult.fromJson(
    Map<String, dynamic> json, {
    String? id,
    String? imagePath,
    Uint8List? imageBytes,
    bool isFallback = false,
  }) {
    final rawRegions = json['regions'];
    final parsedRegions = <TranslatedRegion>[];
    if (rawRegions is List) {
      for (final item in rawRegions) {
        if (item is Map<String, dynamic>) {
          parsedRegions.add(TranslatedRegion.fromJson(item));
        } else if (item is Map) {
          parsedRegions.add(TranslatedRegion.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    final rawTime = json['processing_time_ms'];
    final timeMs = rawTime is num ? rawTime.toInt() : 0;

    final zh = (json['full_chinese_text'] ??
            parsedRegions.map((r) => r.chineseText).join(' '))
        .toString()
        .trim();
    final py = (json['full_pinyin'] ??
            parsedRegions
                .map((r) => r.pinyin)
                .where((s) => s.isNotEmpty)
                .join(' '))
        .toString()
        .trim();
    final vi = (json['full_vietnamese_text'] ??
            parsedRegions.map((r) => r.vietnameseText).join('\n'))
        .toString()
        .trim();

    return ImageTranslationResult(
      id: id ?? 'tr_${DateTime.now().millisecondsSinceEpoch}',
      imagePath: imagePath,
      imageBytes: imageBytes,
      modelName: (json['model'] ?? 'yolov8n.pt').toString(),
      engine: (json['engine'] ?? 'yolov8+easyocr').toString(),
      isFallback: isFallback,
      processingTimeMs: timeMs,
      createdAt: DateTime.now(),
      regions: parsedRegions,
      fullChineseText: zh,
      fullPinyin: py,
      fullVietnameseText: vi,
    );
  }

  /// Tạo caption ngắn gọn (tối đa 120 ký tự) để gửi kèm ảnh trên SendPhotoScreen.
  String buildLocketCaption() {
    final vi = fullVietnameseText.replaceAll('\n', ' • ').trim();
    final zh = fullChineseText.replaceAll('\n', ' ').trim();
    if (vi.isEmpty && zh.isEmpty) {
      return 'Đã dịch bằng YOLOv8';
    }
    final combined = vi.isEmpty
        ? zh
        : (zh.isEmpty ? vi : '$vi ($zh)');
    if (combined.length <= 120) {
      return combined;
    }
    if (vi.length <= 120) {
      return vi;
    }
    return '${vi.substring(0, 117)}...';
  }
}
