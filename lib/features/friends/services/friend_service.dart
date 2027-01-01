import 'package:flutter/foundation.dart';
import '../models/friend_model.dart';

class FriendService extends ChangeNotifier {
  static final FriendService instance = FriendService._internal();
  factory FriendService() => instance;

  FriendService._internal() {
    _seedFriends();
    _seedSuggestions();
    _seedIncomingRequests();
  }

  final List<FriendModel> _friends = [];
  final List<FriendSuggestionModel> _suggestions = [];
  final List<FriendRequestModel> _incomingRequests = [];
  final List<FriendRequestModel> _outgoingRequests = [];

  List<FriendModel> get friends => List.unmodifiable(_friends);
  List<FriendSuggestionModel> get suggestions => List.unmodifiable(_suggestions);
  List<FriendRequestModel> get incomingRequests =>
      List.unmodifiable(_incomingRequests);
  List<FriendRequestModel> get outgoingRequests =>
      List.unmodifiable(_outgoingRequests);
  int get friendCount => _friends.length;

  void _seedFriends() {
    _friends.addAll([
      FriendModel(
        id: 'f1',
        name: 'Wxrdie 👹',
        avatar: 'W',
        badgeEmoji: '👹',
        friendsSince: DateTime.now(),
      ),
      FriendModel(
        id: 'f4',
        name: 'VuPhuong',
        avatar: 'V',
        friendsSince: DateTime.now(),
      ),
      FriendModel(
        id: 'f6',
        name: 'Nam',
        avatar: 'N',
        friendsSince: DateTime.now(),
      ),
      FriendModel(
        id: 'f7',
        name: 'MCK 🎤',
        avatar: 'M',
        badgeEmoji: '🎤',
        friendsSince: DateTime.now(),
      ),
      FriendModel(
        id: 'f8',
        name: 'TLinh 👑',
        avatar: 'T',
        badgeEmoji: '👑',
        friendsSince: DateTime.now(),
      ),
      ...List.generate(
        15,
        (index) => FriendModel(
          id: 'f_extra_$index',
          name: 'Bạn Locket ${index + 1}',
          avatar: '${index + 1}',
          friendsSince: DateTime.now(),
        ),
      ),
    ]);
  }

  void _seedSuggestions() {
    _suggestions.addAll([
      FriendSuggestionModel(
        id: 's1',
        name: 'Ộbitô',
        avatar: 'Ô',
        subtitle: '2+ người bạn chung ✨',
        mutualFriends: 2,
      ),
      FriendSuggestionModel(
        id: 's2',
        name: 'stevejobVN',
        avatar: 'ST',
        subtitle: '2+ người bạn chung ✨',
        mutualFriends: 2,
      ),
      FriendSuggestionModel(
        id: 's3',
        name: 'Bảnh',
        avatar: 'KB',
        subtitle: 'Đã có trên Locket 💛',
        mutualFriends: 0,
      ),
      FriendSuggestionModel(
        id: 's4',
        name: 'Phong Ly',
        avatar: 'PL',
        subtitle: 'Đã có trên Locket 💛',
        mutualFriends: 0,
      ),
    ]);
  }

  void _seedIncomingRequests() {
    _incomingRequests.addAll([
      FriendRequestModel(
        id: 'req_1',
        fromUserId: 'u_req_1',
        fromUserName: 'Minh Anh',
        fromUserAvatar: 'M',
        sentAt: DateTime.now().subtract(const Duration(minutes: 25)),
      ),
      FriendRequestModel(
        id: 'req_2',
        fromUserId: 'u_req_2',
        fromUserName: 'Hải Đăng',
        fromUserAvatar: 'H',
        sentAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      FriendRequestModel(
        id: 'req_3',
        fromUserId: 'u_req_3',
        fromUserName: 'Khánh Linh',
        fromUserAvatar: 'K',
        sentAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
    ]);
  }

  Future<List<FriendModel>> getFriends() async {
    return List.from(_friends);
  }

  Future<List<FriendSuggestionModel>> getSuggestions() async {
    return List.from(_suggestions);
  }

  Future<List<FriendRequestModel>> getIncomingRequests() async {
    return List.from(_incomingRequests);
  }

  Future<List<FriendRequestModel>> getOutgoingRequests() async {
    return List.from(_outgoingRequests);
  }

  Future<void> acceptRequest(String requestId) async {
    final idx = _incomingRequests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;
    final req = _incomingRequests.removeAt(idx);
    _friends.insert(
      0,
      FriendModel(
        id: 'f_${req.fromUserId}',
        name: req.fromUserName,
        avatar: req.fromUserAvatar,
        friendsSince: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  Future<void> declineRequest(String requestId) async {
    _incomingRequests.removeWhere((r) => r.id == requestId);
    notifyListeners();
  }

  Future<void> sendFriendRequest(String suggestionId) async {
    final idx = _suggestions.indexWhere((s) => s.id == suggestionId);
    if (idx == -1) return;
    final target = _suggestions.removeAt(idx);
    _outgoingRequests.insert(
      0,
      FriendRequestModel(
        id: 'out_${target.id}_${DateTime.now().millisecondsSinceEpoch}',
        fromUserId: target.id,
        fromUserName: target.name,
        fromUserAvatar: target.avatar,
        sentAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void addFriendFromSuggestion(FriendSuggestionModel suggestion) {
    _suggestions.removeWhere((s) => s.id == suggestion.id);
    _friends.insert(
      0,
      FriendModel(
        id: 'f_${suggestion.id}',
        name: suggestion.name,
        avatar: suggestion.avatar,
        friendsSince: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void addFriendByName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _friends.insert(
      0,
      FriendModel(
        id: 'f_custom_${DateTime.now().millisecondsSinceEpoch}',
        name: trimmed,
        avatar: trimmed[0].toUpperCase(),
        friendsSince: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  Future<void> removeFriend(String friendId) async {
    _friends.removeWhere((f) => f.id == friendId);
    notifyListeners();
  }
}

