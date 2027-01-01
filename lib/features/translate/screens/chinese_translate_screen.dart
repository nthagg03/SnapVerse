import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/utils/date_utils.dart';
import '../../../routes/app_routes.dart';
import '../../camera/screens/send_photo_screen.dart';
import '../models/translation_models.dart';
import '../services/chinese_translate_service.dart';
import '../widgets/translated_image_overlay.dart';

class ChineseTranslateScreen extends StatefulWidget {
  const ChineseTranslateScreen({
    super.key,
    this.initialImageBytes,
    this.initialImagePath,
  });

  final Uint8List? initialImageBytes;
  final String? initialImagePath;

  @override
  State<ChineseTranslateScreen> createState() => _ChineseTranslateScreenState();
}

class _ChineseTranslateScreenState extends State<ChineseTranslateScreen> {
  final ChineseTranslateService _service = ChineseTranslateService.instance;
  final ImagePicker _picker = ImagePicker();

  Uint8List? _currentBytes;
  String? _currentPath;
  ImageTranslationResult? _result;
  bool _isScanning = false;
  bool _showPinyin = true;
  String? _selectedRegionId;
  TranslateOverlayMode _overlayMode = TranslateOverlayMode.translatedOverlay;

  @override
  void initState() {
    super.initState();
    _service.addListener(_onServiceChanged);
    _service.checkServerHealth();

    if (widget.initialImageBytes != null && widget.initialImageBytes!.isNotEmpty) {
      _currentBytes = widget.initialImageBytes;
      _currentPath = widget.initialImagePath;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _analyzeImage(
            bytes: widget.initialImageBytes!,
            path: widget.initialImagePath,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceChanged);
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _analyzeImage({
    required Uint8List bytes,
    String? path,
  }) async {
    setState(() {
      _currentBytes = bytes;
      _currentPath = path;
      _isScanning = true;
      _selectedRegionId = null;
    });

    final result = await _service.translateImage(
      imageBytes: bytes,
      imagePath: path,
      includePinyin: true,
    );

    if (!mounted) return;
    setState(() {
      _result = result;
      _isScanning = false;
      if (result.regions.isNotEmpty) {
        _selectedRegionId = result.regions.first.id;
      }
    });
  }

  Future<void> _pickFromGallery() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      await _analyzeImage(bytes: bytes, path: picked.path);
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Không thể mở thư viện ảnh trên thiết bị này.', isError: true);
    }
  }

  Future<void> _useSampleImage() async {
    try {
      final data = await rootBundle.load('lib/assets/imgs/testimg.jpg');
      final bytes = data.buffer.asUint8List();
      if (!mounted) return;
      await _analyzeImage(bytes: bytes, path: 'lib/assets/imgs/testimg.jpg');
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Không tải được ảnh mẫu.', isError: true);
    }
  }

  void _openSendWithCaption() {
    final bytes = _currentBytes;
    final res = _result;
    if (bytes == null || res == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SendPhotoScreen(
          imageBytes: bytes,
          imagePath: _currentPath,
          initialCaption: res.buildLocketCaption(),
        ),
      ),
    );
  }

  void _copyText(String text, {String label = 'Đã sao chép bản dịch'}) {
    if (text.trim().isEmpty) return;
    Clipboard.setData(ClipboardData(text: text.trim()));
    HapticFeedback.lightImpact();
    _showSnackBar(label);
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : const Color(0xFF7F77DD),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  void _showServerConfigSheet() {
    final urlCtrl = TextEditingController(text: _service.serverBaseUrl);
    bool checking = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF13132A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Cấu hình YOLOv8 Server',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Android Emulator: http://10.0.2.2:8000\n'
                    'Điện thoại thật cùng Wi-Fi: http://<IP_LAN>:8000',
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: urlCtrl,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'http://10.0.2.2:8000',
                      hintStyle: const TextStyle(color: Colors.white38),
                      filled: true,
                      fillColor: const Color(0xFF0A0A14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFF2A2A44)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFF2A2A44)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: Color(0xFFFFB800),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: checking
                          ? null
                          : () async {
                              setModalState(() => checking = true);
                              _service.setServerBaseUrl(urlCtrl.text);
                              final ok = await _service.checkServerHealth();
                              if (!ctx.mounted) return;
                              setModalState(() => checking = false);
                              Navigator.pop(ctx);
                              _showSnackBar(
                                ok
                                    ? 'Kết nối thành công YOLOv8 (${_service.activeModelName})'
                                    : 'Không kết nối được server — đang dùng Demo Offline',
                                isError: !ok,
                              );
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFFB800),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      icon: checking
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.black,
                              ),
                            )
                          : const Icon(Icons.wifi_tethering_rounded),
                      label: Text(
                        checking ? 'Đang kiểm tra...' : 'Kiểm tra kết nối',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openHistoryResult(ImageTranslationResult item) {
    setState(() {
      _currentBytes = item.imageBytes;
      _currentPath = item.imagePath;
      _result = item;
      _selectedRegionId = item.regions.isNotEmpty ? item.regions.first.id : null;
      _overlayMode = TranslateOverlayMode.translatedOverlay;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A14),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: _currentBytes == null && _result == null
                  ? _buildEntryView()
                  : _buildResultView(),
            ),
            if (_currentBytes != null && _result != null) _buildBottomActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    final online = _service.isServerOnline;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 14, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dịch Tiếng Trung',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'YOLOv8 • OCR → Pinyin → Việt',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _showServerConfigSheet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF13132A),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: online
                      ? const Color(0xFF4CAF50)
                      : const Color(0xFFFFB800).withValues(alpha: 0.7),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: online
                          ? const Color(0xFF4CAF50)
                          : const Color(0xFFFFB800),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    online ? 'YOLOv8 Online' : 'Offline Demo',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryView() {
    final history = _service.history;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        // Hero pipeline card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1D1840), Color(0xFF13132A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF2A2A44)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFB800).withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.translate_rounded,
                      color: Color(0xFFFFB800),
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dịch ảnh Trung → Việt',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Nhận diện vùng chữ bằng YOLOv8',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _PipelineStep(label: 'Ảnh'),
                    Icon(Icons.arrow_forward_rounded, color: Colors.white38, size: 16),
                    _PipelineStep(label: 'YOLOv8', highlight: true),
                    Icon(Icons.arrow_forward_rounded, color: Colors.white38, size: 16),
                    _PipelineStep(label: 'OCR + Pinyin'),
                    Icon(Icons.arrow_forward_rounded, color: Colors.white38, size: 16),
                    _PipelineStep(label: 'Tiếng Việt'),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Primary actions
        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton.icon(
            onPressed: _pickFromGallery,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFFB800),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(27),
              ),
            ),
            icon: const Icon(Icons.photo_library_rounded),
            label: const Text(
              'Chọn ảnh từ thư viện',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _useSampleImage,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF7F77DD)),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                label: const Text(
                  'Dùng ảnh mẫu',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  } else {
                    Navigator.pushReplacementNamed(context, AppRoutes.home);
                  }
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF2A2A44)),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                icon: const Icon(Icons.camera_alt_rounded, size: 18),
                label: const Text(
                  'Chụp Camera',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),

        // Recent translation history
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Lịch sử dịch gần đây',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (history.isNotEmpty)
              TextButton(
                onPressed: _service.clearHistory,
                child: const Text(
                  'Xóa tất cả',
                  style: TextStyle(color: Colors.white54, fontSize: 12.5),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (history.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF13132A),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF2A2A44)),
            ),
            child: const Column(
              children: [
                Icon(Icons.history_rounded, color: Colors.white24, size: 40),
                SizedBox(height: 8),
                Text(
                  'Chưa có ảnh nào được dịch',
                  style: TextStyle(color: Colors.white54, fontSize: 14),
                ),
              ],
            ),
          )
        else
          ...history.map((item) => _buildHistoryTile(item)),
      ],
    );
  }

  Widget _buildHistoryTile(ImageTranslationResult item) {
    return InkWell(
      onTap: () => _openHistoryResult(item),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF13132A),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF2A2A44)),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 56,
                height: 56,
                child: item.imageBytes != null
                    ? Image.memory(item.imageBytes!, fit: BoxFit.cover)
                    : Container(
                        color: const Color(0xFF1D1840),
                        child: const Icon(Icons.translate_rounded, color: Colors.white54),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.fullChineseText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFFFB800),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.fullVietnameseText.replaceAll('\n', ' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${item.regions.length} vùng • ${item.isFallback ? "Demo Offline" : item.modelName} • ${AppDateUtils.formatTimestamp(item.createdAt)}',
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: Colors.white38,
                size: 20,
              ),
              onPressed: () => _service.deleteHistoryItem(item.id),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultView() {
    final result = _result;
    final regions = result?.regions ?? const <TranslatedRegion>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      children: [
        TranslatedImageOverlay(
          imageBytes: _currentBytes,
          imagePath: _currentPath,
          regions: regions,
          mode: _overlayMode,
          selectedRegionId: _selectedRegionId,
          isScanning: _isScanning,
          onRegionTap: (region) {
            setState(() => _selectedRegionId = region.id);
          },
        ),
        const SizedBox(height: 12),

        // 3-mode switcher
        _buildModeSwitcher(),

        // Offline fallback banner
        if (result != null && result.isFallback) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF2B2210),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFFFB800).withValues(alpha: 0.6),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFFFFB800),
                  size: 18,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Đang chạy chế độ Demo Offline (chưa kết nối YOLOv8 server)',
                    style: TextStyle(color: Colors.white, fontSize: 12.5),
                  ),
                ),
                TextButton(
                  onPressed: _showServerConfigSheet,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFFFB800),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                  ),
                  child: const Text(
                    'Cấu hình',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],

        if (result != null) ...[
          const SizedBox(height: 14),
          _buildSummaryCard(result),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                'Các vùng phát hiện (${result.regions.length})',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                '${result.processingTimeMs} ms • ${result.modelName}',
                style: const TextStyle(color: Colors.white54, fontSize: 11.5),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (result.regions.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF13132A),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF2A2A44)),
              ),
              child: const Text(
                'Không phát hiện vùng chữ tiếng Trung nào trong ảnh.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60),
              ),
            )
          else
            ...result.regions.asMap().entries.map(
                  (entry) => _buildRegionTile(entry.key, entry.value),
                ),
        ],
      ],
    );
  }

  Widget _buildModeSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF13132A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF2A2A44)),
      ),
      child: Row(
        children: [
          _buildModeChip(
            label: 'Phủ bản dịch',
            mode: TranslateOverlayMode.translatedOverlay,
          ),
          _buildModeChip(
            label: 'Khung YOLOv8',
            mode: TranslateOverlayMode.yoloBoxes,
          ),
          _buildModeChip(
            label: 'Ảnh gốc',
            mode: TranslateOverlayMode.original,
          ),
        ],
      ),
    );
  }

  Widget _buildModeChip({
    required String label,
    required TranslateOverlayMode mode,
  }) {
    final active = _overlayMode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _overlayMode = mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFFFB800) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.black : Colors.white70,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(ImageTranslationResult result) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF13132A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF2A2A44)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Bản dịch tổng hợp',
                style: TextStyle(
                  color: Color(0xFFFFB800),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _showPinyin = !_showPinyin),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _showPinyin
                        ? const Color(0xFF7F77DD).withValues(alpha: 0.3)
                        : Colors.white10,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _showPinyin ? 'Ẩn Pinyin' : 'Hiện Pinyin',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: () => _copyText(
                  '${result.fullChineseText}\n'
                  '${_showPinyin && result.fullPinyin.isNotEmpty ? '${result.fullPinyin}\n' : ''}'
                  '${result.fullVietnameseText}',
                ),
                icon: const Icon(
                  Icons.copy_rounded,
                  color: Colors.white70,
                  size: 18,
                ),
                tooltip: 'Sao chép',
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(6),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (result.fullChineseText.isNotEmpty)
            Text(
              result.fullChineseText,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          if (_showPinyin && result.fullPinyin.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              result.fullPinyin,
              style: const TextStyle(
                color: Color(0xFFB5AFFA),
                fontSize: 13.5,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          if (result.fullVietnameseText.isNotEmpty) ...[
            const Divider(color: Colors.white12, height: 18),
            Text(
              result.fullVietnameseText,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                height: 1.4,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRegionTile(int index, TranslatedRegion region) {
    final isSelected = _selectedRegionId == region.id;
    final confPct = (region.confidence * 100).round();

    return InkWell(
      onTap: () => setState(() => _selectedRegionId = region.id),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF231F42)
              : const Color(0xFF13132A),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFFFB800)
                : const Color(0xFF2A2A44),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFFFFB800)
                    : const Color(0xFF2A2A44),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Text(
                '${index + 1}',
                style: TextStyle(
                  color: isSelected ? Colors.black : Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF7F77DD).withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${region.yoloLabel} • $confPct%',
                          style: const TextStyle(
                            color: Color(0xFFB5AFFA),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    region.chineseText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (_showPinyin && region.pinyin.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      region.pinyin,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12.5,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    region.vietnameseText,
                    style: const TextStyle(
                      color: Color(0xFFFFB800),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(
                Icons.copy_rounded,
                color: Colors.white54,
                size: 18,
              ),
              onPressed: () => _copyText(
                '${region.chineseText} (${region.pinyin}) → ${region.vietnameseText}',
                label: 'Đã sao chép vùng #${index + 1}',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActions() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        color: Color(0xFF0A0A14),
        border: Border(top: BorderSide(color: Color(0xFF1F1F36))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton.icon(
              onPressed: _isScanning ? null : _openSendWithCaption,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFFB800),
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              icon: const Icon(Icons.send_rounded, size: 20),
              label: const Text(
                'Gửi ảnh kèm bản dịch',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isScanning ? null : _pickFromGallery,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFF2A2A44)),
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(21),
                    ),
                  ),
                  icon: const Icon(Icons.photo_library_rounded, size: 17),
                  label: const Text('Chọn ảnh khác', style: TextStyle(fontSize: 13)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isScanning || _currentBytes == null
                      ? null
                      : () => _analyzeImage(
                            bytes: _currentBytes!,
                            path: _currentPath,
                          ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFF7F77DD)),
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(21),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Quét lại', style: TextStyle(fontSize: 13)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PipelineStep extends StatelessWidget {
  const _PipelineStep({
    required this.label,
    this.highlight = false,
  });

  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: highlight
            ? const Color(0xFFFFB800).withValues(alpha: 0.2)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: highlight
            ? Border.all(color: const Color(0xFFFFB800), width: 1)
            : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: highlight ? const Color(0xFFFFB800) : Colors.white70,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
