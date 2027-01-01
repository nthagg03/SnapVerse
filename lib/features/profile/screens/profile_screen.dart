import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../providers/auth_provider.dart';
import '../../../routes/app_routes.dart';
import '../../friends/screens/friends_screen.dart';
import '../../friends/services/friend_service.dart';
import '../../history/services/history_service.dart';
import '../services/profile_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ProfileService _profileService = ProfileService.instance;
  final AuthProvider _authProvider = AuthProvider.instance;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _profileService.addListener(_onStateChanged);
    _authProvider.addListener(_onStateChanged);
    HistoryService.instance.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    _profileService.removeListener(_onStateChanged);
    _authProvider.removeListener(_onStateChanged);
    HistoryService.instance.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  void _copyLink() {
    final username = _profileService.currentProfile.username;
    Clipboard.setData(ClipboardData(text: 'snapverse.app/$username'));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Đã sao chép liên kết profile!'),
        backgroundColor: const Color(0xFF1E3A2B),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _pickAvatar() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked == null) return;
      await _profileService.updateProfile(avatar: picked.path);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Đã cập nhật ảnh đại diện!'),
          backgroundColor: const Color(0xFF1E3A2B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Không thể chọn ảnh từ thư viện.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  void _showEditFieldDialog({
    required String title,
    required String initialValue,
    required String hint,
    required Future<void> Function(String value) onSave,
  }) {
    final ctrl = TextEditingController(text: initialValue);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(color: Colors.white)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.white38),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.white24),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFFFB800)),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () async {
              final value = ctrl.text.trim();
              if (value.isEmpty) return;
              Navigator.pop(ctx);
              await onSave(value);
            },
            child: const Text(
              'Lưu',
              style: TextStyle(
                color: Color(0xFFFFB800),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Xóa tài khoản', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Hành động này sẽ đăng xuất và xóa phiên tài khoản hiện tại trên máy.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _authProvider.logout();
              if (!mounted) return;
              Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.login,
                (route) => false,
              );
            },
            child: const Text(
              'Xóa tài khoản',
              style: TextStyle(
                color: Color(0xFFFF4B4B),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _shareLink() {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Mở menu chia sẻ liên kết Locket!'),
        backgroundColor: const Color(0xFF1E3A2B),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Đăng xuất', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Bạn có chắc chắn muốn đăng xuất khỏi tài khoản?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _authProvider.logout();
              if (!mounted) return;
              Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.login,
                (route) => false,
              );
            },
            child: const Text(
              'Đăng xuất',
              style: TextStyle(
                color: Color(0xFFFF4B4B),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8, top: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }


  Widget _buildCardContainer({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2B2B2E),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: List.generate(children.length, (index) {
          return Column(
            children: [
              children[index],
              if (index < children.length - 1)
                const Divider(
                  height: 1,
                  thickness: 0.6,
                  color: Colors.white10,
                  indent: 16,
                  endIndent: 16,
                ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildTileItem({
    required IconData icon,
    required String title,
    String? badgeText,
    Color? textColor,
    Color? iconColor,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap ?? () {},
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(
              icon,
              color: iconColor ?? Colors.white70,
              size: 20,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: textColor ?? Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (badgeText != null) ...[
              const Text('💛 ', style: TextStyle(fontSize: 12)),
              Text(
                badgeText,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 4),
            ],
            const Icon(
              Icons.chevron_right_rounded,
              color: Colors.white38,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }


  bool _isPopping = false;

  void _popToCamera() {
    if (_isPopping) return;
    _isPopping = true;
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    }
  }


  Widget _buildAvatarImage(String avatarPath) {
    if (avatarPath.startsWith('lib/') || avatarPath.startsWith('assets/')) {
      return Image.asset(
        avatarPath,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _avatarFallback(),
      );
    }
    if (avatarPath.isNotEmpty) {
      final file = File(avatarPath);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _avatarFallback(),
        );
      }
    }
    return Image.asset(
      'lib/assets/imgs/XCXS0510.JPG',
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _avatarFallback(),
    );
  }

  Widget _avatarFallback() {
    return Container(
      color: const Color(0xFF3B3C40),
      child: const Icon(
        Icons.person_rounded,
        color: Colors.white,
        size: 48,
      ),
    );
  }

  Widget _buildStatBadge(String value, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFFFFB800),
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: Colors.white60, fontSize: 12),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profileService.currentProfile;
    final authEmail = _authProvider.currentUser?.email;
    final postCount = HistoryService.instance.photos.length;
    final streakDays = HistoryService.instance.streakDays;

    return Scaffold(
      backgroundColor: const Color(0xFF1C1C1E),
      body: NotificationListener<ScrollNotification>(
        onNotification: (scrollNotification) {
          if (scrollNotification.metrics.pixels < -15 ||
              (scrollNotification is OverscrollNotification &&
                  scrollNotification.overscroll < -5)) {
            _popToCamera();
            return true;
          }
          return false;
        },
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onVerticalDragEnd: (details) {
            if ((details.primaryVelocity ?? 0) > 80) {
              _popToCamera();
            }
          },
          child: SafeArea(
            child: Column(
              children: [
                // Top Drag Handle Bar (Tap or drag down to return to camera)
                GestureDetector(
                  onTap: _popToCamera,
                  onVerticalDragEnd: (details) {
                    if ((details.primaryVelocity ?? 0) > 50) {
                      _popToCamera();
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    color: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: Container(
                        width: 38,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2.5),
                        ),
                      ),
                    ),
                  ),
                ),


              // Main Scrollable Content
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    // Profile Header (Avatar + Name + Username)
                    Center(
                      child: Column(
                        children: [

                          GestureDetector(
                            onTap: _pickAvatar,
                            child: Container(
                              width: 104,
                              height: 104,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFFFFB800),
                                  width: 3.5,
                                ),
                              ),
                              child: ClipOval(
                                child: _buildAvatarImage(profile.avatar),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            profile.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 4),
                          GestureDetector(
                            onTap: _copyLink,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'snapverse.app/${profile.username}',
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.link_rounded,
                                  color: Colors.white54,
                                  size: 14,
                                ),
                              ],
                            ),
                          ),
                          if (authEmail != null && authEmail.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              authEmail,
                              style: const TextStyle(
                                color: Colors.white38,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          if (profile.bio.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              profile.bio,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2B2B2E),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildStatBadge(
                                  '${FriendService.instance.friendCount}',
                                  'Bạn bè',
                                ),
                                const SizedBox(width: 28),
                                _buildStatBadge('$postCount', 'Ảnh'),
                                const SizedBox(width: 28),
                                _buildStatBadge('${streakDays}d', 'Chuỗi'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Action Buttons Row (Friends, Copy Link, Share Link)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Friends button
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const FriendsScreen(),
                              ),
                            );
                          },
                          child: Column(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF2C2C2E),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.people_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(height: 8),
                              AnimatedBuilder(
                                animation: FriendService.instance,
                                builder: (context, _) {
                                  return Text(
                                    '${FriendService.instance.friendCount} người bạn',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                        // Copy Link button
                        GestureDetector(
                          onTap: _copyLink,
                          child: Column(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF2C2C2E),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.link_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Sao chép liên kết',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Share Link button
                        GestureDetector(
                          onTap: _shareLink,
                          child: Column(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF2C2C2E),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.ios_share_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Chia sẻ liên kết',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Section: Tổng quát

                    _buildSectionHeader('Tổng quát'),
                    _buildCardContainer(
                      children: [
                        _buildTileItem(
                          icon: Icons.translate_rounded,
                          title: 'Dịch tiếng Trung (YOLOv8)',
                          iconColor: const Color(0xFFFFB800),
                          onTap: () =>
                              Navigator.pushNamed(context, AppRoutes.translate),
                        ),
                        _buildTileItem(
                          icon: Icons.settings_outlined,
                          title: 'Cài đặt & Thông báo',
                          onTap: () =>
                              Navigator.pushNamed(context, AppRoutes.settings),
                        ),
                        _buildTileItem(
                          icon: Icons.widgets_outlined,
                          title: 'Widget màn hình chính',
                          onTap: () =>
                              Navigator.pushNamed(context, AppRoutes.homeWidget),
                        ),
                        _buildTileItem(
                          icon: Icons.text_fields_rounded,
                          title: 'Sửa tên',
                          onTap: () => _showEditFieldDialog(
                            title: 'Sửa tên hiển thị',
                            initialValue: profile.name,
                            hint: 'Nhập tên của bạn',
                            onSave: (val) async {
                              await _profileService.updateProfile(name: val);
                            },
                          ),
                        ),
                        _buildTileItem(
                          icon: Icons.edit_note_rounded,
                          title: 'Sửa tiểu sử',
                          onTap: () => _showEditFieldDialog(
                            title: 'Sửa tiểu sử',
                            initialValue: profile.bio,
                            hint: 'Giới thiệu ngắn về bạn',
                            onSave: (val) async {
                              await _profileService.updateProfile(bio: val);
                            },
                          ),
                        ),
                        _buildTileItem(
                          icon: Icons.account_circle_outlined,
                          title: 'Edit profile photo',
                          onTap: _pickAvatar,
                        ),
                      ],
                    ),

                    // Section: Quyền riêng tư và dữ liệu
                    _buildSectionHeader('Quyền riêng tư'),
                    _buildCardContainer(
                      children: [
                        _buildTileItem(
                          icon: Icons.back_hand_outlined,
                          title: 'Quyền riêng tư và dữ liệu',
                          onTap: () =>
                              Navigator.pushNamed(context, AppRoutes.settings),
                        ),
                      ],
                    ),

                    // Section: Vùng nguy hiểm
                    _buildSectionHeader('Vùng nguy hiểm'),
                    _buildCardContainer(
                      children: [
                        _buildTileItem(
                          icon: Icons.delete_outline_rounded,
                          title: 'Xóa tài khoản',
                          textColor: const Color(0xFFFF4B4B),
                          iconColor: const Color(0xFFFF4B4B),
                          onTap: _showDeleteAccountDialog,
                        ),
                        _buildTileItem(
                          icon: Icons.logout_rounded,
                          title: 'Đăng xuất',
                          onTap: _showLogoutDialog,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
}



