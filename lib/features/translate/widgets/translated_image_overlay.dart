import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/translation_models.dart';

enum TranslateOverlayMode {
  translatedOverlay,
  yoloBoxes,
  original,
}

class TranslatedImageOverlay extends StatelessWidget {
  const TranslatedImageOverlay({
    super.key,
    this.imageBytes,
    this.imagePath,
    required this.regions,
    required this.mode,
    this.selectedRegionId,
    this.onRegionTap,
    this.isScanning = false,
  });

  final Uint8List? imageBytes;
  final String? imagePath;
  final List<TranslatedRegion> regions;
  final TranslateOverlayMode mode;
  final String? selectedRegionId;
  final ValueChanged<TranslatedRegion>? onRegionTap;
  final bool isScanning;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.0,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Container(
          color: const Color(0xFF13132A),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final height = constraints.maxHeight;

              return Stack(
                fit: StackFit.expand,
                children: [
                  _buildBaseImage(),

                  if (mode == TranslateOverlayMode.translatedOverlay)
                    ...regions.asMap().entries.map(
                          (entry) => _buildTranslatedBox(
                            index: entry.key,
                            region: entry.value,
                            maxWidth: width,
                            maxHeight: height,
                          ),
                        ),

                  if (mode == TranslateOverlayMode.yoloBoxes)
                    ...regions.asMap().entries.map(
                          (entry) => _buildYoloBox(
                            index: entry.key,
                            region: entry.value,
                            maxWidth: width,
                            maxHeight: height,
                          ),
                        ),

                  if (isScanning) _buildScanningOverlay(),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBaseImage() {
    if (imageBytes != null && imageBytes!.isNotEmpty) {
      return Image.memory(
        imageBytes!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _buildFallbackPlaceholder(),
      );
    }
    final path = imagePath;
    if (path != null && path.isNotEmpty) {
      if (path.startsWith('lib/') || path.startsWith('assets/')) {
        return Image.asset(
          path,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildFallbackPlaceholder(),
        );
      }
      final file = File(path);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildFallbackPlaceholder(),
        );
      }
    }
    return _buildFallbackPlaceholder();
  }

  Widget _buildFallbackPlaceholder() {
    return const Center(
      child: Icon(
        Icons.image_not_supported_rounded,
        color: Colors.white30,
        size: 56,
      ),
    );
  }

  Widget _buildTranslatedBox({
    required int index,
    required TranslatedRegion region,
    required double maxWidth,
    required double maxHeight,
  }) {
    final left = (region.bbox.x * maxWidth).clamp(4.0, maxWidth - 40);
    final top = (region.bbox.y * maxHeight).clamp(4.0, maxHeight - 28);
    final boxWidth = (region.bbox.width * maxWidth).clamp(64.0, maxWidth - left - 4);
    final boxHeight = (region.bbox.height * maxHeight).clamp(32.0, maxHeight - top - 4);
    final isSelected = selectedRegionId == region.id;

    return Positioned(
      left: left,
      top: top,
      width: boxWidth,
      height: boxHeight,
      child: GestureDetector(
        onTap: () => onRegionTap?.call(region),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xE8FFB800)
                : const Color(0xD60A0A14),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
                  ? Colors.white
                  : const Color(0xFFFFB800).withValues(alpha: 0.85),
              width: isSelected ? 2.2 : 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            region.vietnameseText.isEmpty
                ? region.chineseText
                : region.vietnameseText,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isSelected ? Colors.black : Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildYoloBox({
    required int index,
    required TranslatedRegion region,
    required double maxWidth,
    required double maxHeight,
  }) {
    final left = (region.bbox.x * maxWidth).clamp(2.0, maxWidth - 32);
    final top = (region.bbox.y * maxHeight).clamp(20.0, maxHeight - 24);
    final boxWidth = (region.bbox.width * maxWidth).clamp(40.0, maxWidth - left - 2);
    final boxHeight = (region.bbox.height * maxHeight).clamp(24.0, maxHeight - top - 2);
    final isSelected = selectedRegionId == region.id;
    final confPct = (region.confidence * 100).round();

    return Positioned(
      left: left,
      top: top - 18,
      child: GestureDetector(
        onTap: () => onRegionTap?.call(region),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF7F77DD)
                    : const Color(0xFFFFB800),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                  bottom: Radius.circular(2),
                ),
              ),
              child: Text(
                '#${index + 1} • ${region.yoloLabel} • $confPct%',
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Container(
              width: boxWidth,
              height: boxHeight,
              decoration: BoxDecoration(
                color: (isSelected
                        ? const Color(0xFF7F77DD)
                        : const Color(0xFFFFB800))
                    .withValues(alpha: 0.14),
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(8),
                  bottomLeft: Radius.circular(8),
                  bottomRight: Radius.circular(8),
                ),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF7F77DD)
                      : const Color(0xFFFFB800),
                  width: isSelected ? 2.4 : 1.8,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScanningOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.58),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF13132A),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFFB800), width: 1.5),
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 30,
                height: 30,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: Color(0xFFFFB800),
                ),
              ),
              SizedBox(height: 12),
              Text(
                'Đang nhận diện chữ Trung bằng YOLOv8...',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
