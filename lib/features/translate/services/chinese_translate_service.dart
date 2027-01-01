import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../models/translation_models.dart';

class ChineseTranslateService extends ChangeNotifier {
  static final ChineseTranslateService instance = ChineseTranslateService();

  ChineseTranslateService({String? initialServerUrl})
      : _serverBaseUrl = _normalizeUrl(
          initialServerUrl ?? _defaultServerUrl(),
        );

  String _serverBaseUrl;
  bool _isServerOnline = false;
  String _activeModelName = 'yolov8n.pt';
  final List<ImageTranslationResult> _history = [];

  String get serverBaseUrl => _serverBaseUrl;
  bool get isServerOnline => _isServerOnline;
  String get activeModelName => _activeModelName;
  List<ImageTranslationResult> get history => List.unmodifiable(_history);

  static String _defaultServerUrl() {
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  static String _normalizeUrl(String url) {
    var trimmed = url.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  void setServerBaseUrl(String url) {
    final normalized = _normalizeUrl(url);
    if (normalized.isEmpty) return;
    _serverBaseUrl = normalized;
    notifyListeners();
  }

  Future<bool> checkServerHealth() async {
    if (kIsWeb) {
      _isServerOnline = false;
      notifyListeners();
      return false;
    }

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 3);
    try {
      final uri = Uri.parse('$_serverBaseUrl/health');
      final request = await client.getUrl(uri).timeout(
            const Duration(seconds: 3),
          );
      final response = await request.close().timeout(
            const Duration(seconds: 3),
          );
      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic>) {
          final model = decoded['model'];
          if (model != null && model.toString().isNotEmpty) {
            _activeModelName = model.toString();
          }
        }
        _isServerOnline = true;
      } else {
        _isServerOnline = false;
      }
    } catch (_) {
      _isServerOnline = false;
    } finally {
      client.close(force: true);
    }
    notifyListeners();
    return _isServerOnline;
  }

  Future<ImageTranslationResult> translateImage({
    required Uint8List imageBytes,
    String? imagePath,
    double confidenceThreshold = 0.25,
    bool includePinyin = true,
  }) async {
    if (!kIsWeb) {
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 4);
      try {
        final uri = Uri.parse('$_serverBaseUrl/api/v1/translate-image');
        final boundary =
            '----LocketYoloV8Boundary${DateTime.now().microsecondsSinceEpoch}';
        final multipartBytes = _buildMultipartBody(
          boundary: boundary,
          imageBytes: imageBytes,
          filename: _extractFilename(imagePath),
          confidenceThreshold: confidenceThreshold,
          includePinyin: includePinyin,
        );

        final request = await client.postUrl(uri).timeout(
              const Duration(seconds: 5),
            );
        request.headers.set(
          HttpHeaders.contentTypeHeader,
          'multipart/form-data; boundary=$boundary',
        );
        request.contentLength = multipartBytes.length;
        request.add(multipartBytes);

        final response = await request.close().timeout(
              const Duration(seconds: 15),
            );
        final body = await response.transform(utf8.decoder).join();

        if (response.statusCode == 200) {
          final decoded = jsonDecode(body);
          if (decoded is Map<String, dynamic>) {
            final result = ImageTranslationResult.fromJson(
              decoded,
              imagePath: imagePath,
              imageBytes: imageBytes,
              isFallback: false,
            );
            _activeModelName = result.modelName;
            _isServerOnline = true;
            _history.insert(0, result);
            notifyListeners();
            return result;
          }
        }
        _isServerOnline = false;
      } catch (_) {
        _isServerOnline = false;
      } finally {
        client.close(force: true);
      }
    } else {
      _isServerOnline = false;
    }

    final fallback = _buildOfflineFallbackResult(
      imageBytes: imageBytes,
      imagePath: imagePath,
      includePinyin: includePinyin,
    );
    _history.insert(0, fallback);
    notifyListeners();
    return fallback;
  }

  String _extractFilename(String? imagePath) {
    if (imagePath == null || imagePath.trim().isEmpty) {
      return 'capture.jpg';
    }
    final normalized = imagePath.replaceAll('\\', '/');
    final idx = normalized.lastIndexOf('/');
    final name = idx >= 0 ? normalized.substring(idx + 1) : normalized;
    return name.isEmpty ? 'capture.jpg' : name;
  }

  Uint8List _buildMultipartBody({
    required String boundary,
    required Uint8List imageBytes,
    required String filename,
    required double confidenceThreshold,
    required bool includePinyin,
  }) {
    final builder = BytesBuilder(copy: false);

    void writeString(String value) {
      builder.add(utf8.encode(value));
    }

    // conf field
    writeString('--$boundary\r\n');
    writeString('Content-Disposition: form-data; name="conf"\r\n\r\n');
    writeString('${confidenceThreshold.toStringAsFixed(2)}\r\n');

    // include_pinyin field
    writeString('--$boundary\r\n');
    writeString('Content-Disposition: form-data; name="include_pinyin"\r\n\r\n');
    writeString('${includePinyin ? 'true' : 'false'}\r\n');

    // file part
    writeString('--$boundary\r\n');
    writeString(
      'Content-Disposition: form-data; name="file"; filename="$filename"\r\n',
    );
    writeString('Content-Type: image/jpeg\r\n\r\n');
    builder.add(imageBytes);
    writeString('\r\n--$boundary--\r\n');

    return builder.toBytes();
  }

  ImageTranslationResult _buildOfflineFallbackResult({
    required Uint8List imageBytes,
    String? imagePath,
    required bool includePinyin,
  }) {
    final scenes = _offlineDemoScenes;
    final seed = imageBytes.isEmpty
        ? (imagePath?.length ?? 0)
        : (imageBytes.length + imageBytes.first + imageBytes.last);
    final scene = scenes[seed % scenes.length];

    final regions = scene
        .asMap()
        .entries
        .map(
          (entry) => TranslatedRegion(
            id: 'demo_${entry.key}',
            chineseText: entry.value.chinese,
            pinyin: includePinyin ? entry.value.pinyin : '',
            vietnameseText: entry.value.vietnamese,
            confidence: entry.value.confidence,
            yoloLabel: entry.value.yoloLabel,
            bbox: entry.value.bbox,
          ),
        )
        .toList();

    return ImageTranslationResult(
      id: 'tr_demo_${DateTime.now().millisecondsSinceEpoch}',
      imagePath: imagePath,
      imageBytes: imageBytes,
      modelName: _activeModelName,
      engine: 'offline_demo_fallback',
      isFallback: true,
      processingTimeMs: 145 + (seed % 90),
      createdAt: DateTime.now(),
      regions: regions,
      fullChineseText: regions.map((r) => r.chineseText).join(' '),
      fullPinyin: includePinyin
          ? regions.map((r) => r.pinyin).where((s) => s.isNotEmpty).join(' ')
          : '',
      fullVietnameseText: regions.map((r) => r.vietnameseText).join('\n'),
    );
  }

  void deleteHistoryItem(String id) {
    _history.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  void clearHistory() {
    _history.clear();
    notifyListeners();
  }
}

class _DemoSceneItem {
  final String chinese;
  final String pinyin;
  final String vietnamese;
  final double confidence;
  final String yoloLabel;
  final NormalizedBBox bbox;

  const _DemoSceneItem({
    required this.chinese,
    required this.pinyin,
    required this.vietnamese,
    required this.confidence,
    required this.yoloLabel,
    required this.bbox,
  });
}

const List<List<_DemoSceneItem>> _offlineDemoScenes = [
  // Quán trà sữa / Thực đơn
  [
    _DemoSceneItem(
      chinese: '欢迎光临',
      pinyin: 'huān yíng guāng lín',
      vietnamese: 'Chào mừng quý khách',
      confidence: 0.94,
      yoloLabel: 'sign',
      bbox: NormalizedBBox(x: 0.14, y: 0.10, width: 0.72, height: 0.13),
    ),
    _DemoSceneItem(
      chinese: '珍珠奶茶 大杯',
      pinyin: 'zhēn zhū nǎi chá dà bēi',
      vietnamese: 'Trà sữa trân châu cỡ lớn',
      confidence: 0.91,
      yoloLabel: 'menu',
      bbox: NormalizedBBox(x: 0.10, y: 0.42, width: 0.80, height: 0.13),
    ),
    _DemoSceneItem(
      chinese: '少糖 去冰 18元',
      pinyin: 'shǎo táng qù bīng 18 yuán',
      vietnamese: 'Ít đường, không đá • 18 tệ',
      confidence: 0.88,
      yoloLabel: 'text',
      bbox: NormalizedBBox(x: 0.12, y: 0.68, width: 0.76, height: 0.13),
    ),
  ],
  // Biển chỉ dẫn đường phố / Nhà ga
  [
    _DemoSceneItem(
      chinese: '地铁站 出口',
      pinyin: 'dì tiě zhàn chū kǒu',
      vietnamese: 'Lối ra ga tàu điện ngầm',
      confidence: 0.95,
      yoloLabel: 'sign',
      bbox: NormalizedBBox(x: 0.12, y: 0.14, width: 0.76, height: 0.14),
    ),
    _DemoSceneItem(
      chinese: '注意安全 慢行',
      pinyin: 'zhù yì ān quán màn xíng',
      vietnamese: 'Chú ý an toàn, đi chậm',
      confidence: 0.89,
      yoloLabel: 'notice',
      bbox: NormalizedBBox(x: 0.15, y: 0.46, width: 0.70, height: 0.13),
    ),
    _DemoSceneItem(
      chinese: '禁止吸烟',
      pinyin: 'jìn zhǐ xī yān',
      vietnamese: 'Cấm hút thuốc',
      confidence: 0.92,
      yoloLabel: 'warning',
      bbox: NormalizedBBox(x: 0.22, y: 0.72, width: 0.56, height: 0.12),
    ),
  ],
  // Nhà hàng ẩm thực Trung Hoa
  [
    _DemoSceneItem(
      chinese: '招牌牛肉面',
      pinyin: 'zhāo pái niú ròu miàn',
      vietnamese: 'Mì bò đặc trưng',
      confidence: 0.93,
      yoloLabel: 'menu',
      bbox: NormalizedBBox(x: 0.14, y: 0.12, width: 0.72, height: 0.13),
    ),
    _DemoSceneItem(
      chinese: '小笼包 今日特价',
      pinyin: 'xiǎo lóng bāo jīn rì tè jià',
      vietnamese: 'Tiểu long bao ưu đãi hôm nay',
      confidence: 0.90,
      yoloLabel: 'text',
      bbox: NormalizedBBox(x: 0.08, y: 0.43, width: 0.84, height: 0.13),
    ),
    _DemoSceneItem(
      chinese: '正在营业 欢迎品尝',
      pinyin: 'zhèng zài yíng yè huān yíng pǐn cháng',
      vietnamese: 'Đang mở cửa, mời thưởng thức',
      confidence: 0.87,
      yoloLabel: 'sign',
      bbox: NormalizedBBox(x: 0.08, y: 0.70, width: 0.84, height: 0.13),
    ),
  ],
];
