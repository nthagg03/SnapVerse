import 'package:flutter/foundation.dart';

import '../models/profile_model.dart';

class ProfileService extends ChangeNotifier {
  static final ProfileService instance = ProfileService();

  ProfileService() {
    _profile = ProfileModel(
      name: 'Đàm Thế Tân',
      username: 'td206',
      avatar: 'lib/assets/imgs/XCXS0510.JPG',
      bio: 'Yêu thích chia sẻ khoảnh khắc đẹp với bạn bè 📸',
      friendCount: 4,
      postCount: 12,
      streakDays: 7,
      joinedAt: DateTime(2025, 9, 1),
    );
  }

  late ProfileModel _profile;

  ProfileModel get currentProfile => _profile;

  Future<ProfileModel> getProfile() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _profile;
  }

  Future<ProfileModel> updateProfile({
    String? name,
    String? bio,
    String? avatar,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _profile = _profile.copyWith(
      name: name,
      bio: bio,
      avatar: avatar,
    );
    notifyListeners();
    return _profile;
  }
}
