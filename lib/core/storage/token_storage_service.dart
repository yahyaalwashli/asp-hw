import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class TokenStorageService extends GetxService {
  static const String _accessTokenKey = 'accessToken';
  static const String _refreshTokenKey = 'refreshToken';
  static const String _userEmailKey = 'userEmail';
  static const String _userFullNameKey = 'userFullName';

  late final GetStorage _box;

  Future<TokenStorageService> init() async {
    await GetStorage.init();
    _box = GetStorage();
    return this;
  }

  String? get accessToken => _box.read<String>(_accessTokenKey);
  String? get refreshToken => _box.read<String>(_refreshTokenKey);
  String? get userEmail => _box.read<String>(_userEmailKey);
  String? get userFullName => _box.read<String>(_userFullNameKey);

  bool get hasToken {
    final token = accessToken;
    return token != null && token.trim().isNotEmpty;
  }

  Future<void> saveSession({
    required String accessToken,
    String? refreshToken,
    required String userEmail,
    String? fullName,
  }) async {
    await _box.write(_accessTokenKey, accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _box.write(_refreshTokenKey, refreshToken);
    } else {
      await _box.remove(_refreshTokenKey);
    }
    await _box.write(_userEmailKey, userEmail);
    if (fullName != null && fullName.isNotEmpty) {
      await _box.write(_userFullNameKey, fullName);
    }
  }

  Future<void> clearSession() async {
    await _box.remove(_accessTokenKey);
    await _box.remove(_refreshTokenKey);
    await _box.remove(_userEmailKey);
    await _box.remove(_userFullNameKey);
  }
}
