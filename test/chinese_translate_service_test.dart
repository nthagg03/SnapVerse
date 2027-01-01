import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:snapverse/features/translate/models/translation_models.dart';
import 'package:snapverse/features/translate/services/chinese_translate_service.dart';

void main() {
  group('Translation Models', () {
    test('NormalizedBBox.fromJson clamps coordinates within 0..1', () {
      final box = NormalizedBBox.fromJson({
        'x': 0.8,
        'y': -0.2,
        'width': 0.5,
        'height': 1.4,
      });

      expect(box.x, equals(0.8));
      expect(box.y, equals(0.0));
      expect(box.width, closeTo(0.2, 0.0001));
      expect(box.height, equals(1.0));

      final map = box.toJson();
      expect(map['x'], equals(0.8));
      expect(map['y'], equals(0.0));
    });

    test('ImageTranslationResult.fromJson parses YOLOv8 FastAPI payload', () {
      final payload = <String, dynamic>{
        'success': true,
        'model': 'yolov8n.pt',
        'engine': 'yolov8+easyocr',
        'image_width': 1080,
        'image_height': 1080,
        'processing_time_ms': 320,
        'regions': [
          {
            'id': 'reg_0',
            'chinese_text': '欢迎光临',
            'pinyin': 'huān yíng guāng lín',
            'vietnamese_text': 'Chào mừng quý khách',
            'confidence': 0.94,
            'yolo_label': 'sign',
            'bbox': {'x': 0.1, 'y': 0.15, 'width': 0.6, 'height': 0.12},
          },
          {
            'id': 'reg_1',
            'chinese_text': '珍珠奶茶',
            'pinyin': 'zhēn zhū nǎi chá',
            'vietnamese_text': 'Trà sữa trân châu',
            'confidence': 0.89,
            'yolo_label': 'menu',
            'bbox': {'x': 0.15, 'y': 0.45, 'width': 0.5, 'height': 0.1},
          },
        ],
        'full_chinese_text': '欢迎光临 珍珠奶茶',
        'full_pinyin': 'huān yíng guāng lín zhēn zhū nǎi chá',
        'full_vietnamese_text': 'Chào mừng quý khách\nTrà sữa trân châu',
      };

      final result = ImageTranslationResult.fromJson(
        payload,
        imagePath: '/tmp/sign.jpg',
        isFallback: false,
      );

      expect(result.modelName, equals('yolov8n.pt'));
      expect(result.engine, equals('yolov8+easyocr'));
      expect(result.isFallback, isFalse);
      expect(result.processingTimeMs, equals(320));
      expect(result.regions.length, equals(2));
      expect(result.regions.first.chineseText, equals('欢迎光临'));
      expect(result.regions.first.pinyin, equals('huān yíng guāng lín'));
      expect(result.regions.first.vietnameseText, equals('Chào mừng quý khách'));
      expect(result.regions.first.yoloLabel, equals('sign'));

      final caption = result.buildLocketCaption();
      expect(caption, contains('Chào mừng quý khách'));
      expect(caption.length, lessThanOrEqualTo(120));
    });
  });

  group('ChineseTranslateService', () {
    test('setServerBaseUrl trims whitespace and trailing slashes and notifies',
        () {
      final service = ChineseTranslateService(
        initialServerUrl: 'http://127.0.0.1:8000///',
      );
      expect(service.serverBaseUrl, equals('http://127.0.0.1:8000'));

      var notified = 0;
      service.addListener(() => notified++);

      service.setServerBaseUrl('  http://192.168.1.10:8000/  ');
      expect(service.serverBaseUrl, equals('http://192.168.1.10:8000'));
      expect(notified, greaterThan(0));
    });

    test('translateImage falls back gracefully when server is unreachable',
        () async {
      final service = ChineseTranslateService(
        initialServerUrl: 'http://127.0.0.1:1',
      );
      final fakeBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]);

      final result = await service.translateImage(
        imageBytes: fakeBytes,
        imagePath: 'sample.jpg',
        includePinyin: true,
      );

      expect(result.isFallback, isTrue);
      expect(result.engine, equals('offline_demo_fallback'));
      expect(result.regions, isNotEmpty);
      expect(result.fullChineseText, isNotEmpty);
      expect(result.fullPinyin, isNotEmpty);
      expect(result.fullVietnameseText, isNotEmpty);

      for (final region in result.regions) {
        expect(region.bbox.x, inInclusiveRange(0.0, 1.0));
        expect(region.bbox.y, inInclusiveRange(0.0, 1.0));
        expect(region.bbox.width, inInclusiveRange(0.0, 1.0));
        expect(region.bbox.height, inInclusiveRange(0.0, 1.0));
        expect(region.confidence, inInclusiveRange(0.0, 1.0));
      }

      expect(service.history.length, equals(1));
      expect(service.history.first.id, equals(result.id));
    });

    test('deleteHistoryItem and clearHistory update history list', () async {
      final service = ChineseTranslateService(
        initialServerUrl: 'http://127.0.0.1:1',
      );
      final bytes1 = Uint8List.fromList([1, 2, 3, 4]);
      final bytes2 = Uint8List.fromList([5, 6, 7, 8]);

      final first = await service.translateImage(imageBytes: bytes1);
      final second = await service.translateImage(imageBytes: bytes2);

      expect(service.history.length, equals(2));

      service.deleteHistoryItem(first.id);
      expect(service.history.length, equals(1));
      expect(service.history.first.id, equals(second.id));

      service.clearHistory();
      expect(service.history, isEmpty);
    });
  });
}
