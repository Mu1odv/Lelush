import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'auth_models.dart';

class LocalAuthService {
  static const String _usersKey = 'lelush_users';
  static const String _sessionKey = 'lelush_session_user_id';

  static String normalizePhone(String input) {
    final String digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 9) {
      return '+998$digits';
    }

    if (digits.length == 12 && digits.startsWith('998')) {
      return '+$digits';
    }

    return input.trim();
  }

  static Future<List<UserAccount>> loadUsers() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String raw = prefs.getString(_usersKey) ?? '';
    if (raw.isEmpty) {
      return <UserAccount>[];
    }

    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(UserAccount.fromJson)
        .toList();
  }

  static Future<void> _saveUsers(List<UserAccount> users) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String payload = jsonEncode(
      users.map((UserAccount user) => user.toJson()).toList(),
    );
    await prefs.setString(_usersKey, payload);
  }

  static Future<UserAccount> registerUser({
    required RegisterType role,
    required String firstName,
    required String lastName,
    required String phone,
    required String password,
    required String city,
    String? speciality,
    int? experienceYears,
    String? serviceArea,
    String? about,
  }) async {
    final List<UserAccount> users = await loadUsers();
    final String normalizedPhone = normalizePhone(phone);
    final bool exists = users.any((UserAccount user) {
      return user.phone == normalizedPhone;
    });
    if (exists) {
      throw AuthException('Bu telefon raqam bilan hisob mavjud');
    }

    final UserAccount account = UserAccount(
      id: 'user-${DateTime.now().millisecondsSinceEpoch}',
      role: role,
      firstName: firstName,
      lastName: lastName,
      phone: normalizedPhone,
      password: password,
      city: city,
      speciality: speciality,
      experienceYears: experienceYears,
      serviceArea: serviceArea,
      about: about,
    );

    users.add(account);
    await _saveUsers(users);
    await setSession(account.id);
    return account;
  }

  static Future<UserAccount> login({
    required String phone,
    required String password,
  }) async {
    final List<UserAccount> users = await loadUsers();
    final String normalizedPhone = normalizePhone(phone);
    for (final UserAccount user in users) {
      if (user.phone == normalizedPhone) {
        if (user.password != password) {
          throw AuthException('Parol noto\'g\'ri');
        }

        await setSession(user.id);
        return user;
      }
    }

    throw AuthException('Bu telefon raqam bilan hisob topilmadi');
  }

  static Future<UserAccount> loginWithGoogle({
    required String googleAccount,
  }) async {
    final List<UserAccount> users = await loadUsers();
    for (final UserAccount user in users) {
      if (user.googleAccount == googleAccount) {
        await setSession(user.id);
        return user;
      }
    }
    throw AuthException('Bu Google hisob bilan bog\'langan profil topilmadi');
  }

  static Future<void> updatePassword({
    required String phone,
    required String newPassword,
  }) async {
    final List<UserAccount> users = await loadUsers();
    final String normalizedPhone = normalizePhone(phone);
    final int index = users.indexWhere(
      (UserAccount user) => user.phone == normalizedPhone,
    );
    if (index == -1) {
      throw AuthException('Bu telefon raqam bilan hisob topilmadi');
    }

    final UserAccount updated = users[index].copyWith(password: newPassword);
    users[index] = updated;
    await _saveUsers(users);
  }

  static Future<UserAccount?> getSessionUser() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? userId = prefs.getString(_sessionKey);
    if (userId == null) {
      return null;
    }

    final List<UserAccount> users = await loadUsers();
    for (final UserAccount user in users) {
      if (user.id == userId) {
        return user;
      }
    }

    return null;
  }

  static Future<UserAccount?> getUserById(String userId) async {
    final List<UserAccount> users = await loadUsers();
    for (final UserAccount user in users) {
      if (user.id == userId) {
        return user;
      }
    }

    return null;
  }

  static Future<void> setSession(String userId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, userId);
  }

  static Future<void> clearSession() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  static Future<UserAccount> updateUser({
    required String userId,
    required String firstName,
    required String lastName,
    required String phone,
    required String password,
    String? avatarBase64,
    String? googleAccount,
  }) async {
    final List<UserAccount> users = await loadUsers();
    final int index = users.indexWhere((UserAccount user) => user.id == userId);
    if (index == -1) {
      throw AuthException('Foydalanuvchi topilmadi');
    }

    final String normalizedPhone = normalizePhone(phone);
    final bool phoneInUse = users.any((UserAccount user) {
      return user.id != userId && user.phone == normalizedPhone;
    });
    if (phoneInUse) {
      throw AuthException('Bu telefon raqam bilan boshqa hisob mavjud');
    }

    final UserAccount updated = users[index].copyWith(
      firstName: firstName,
      lastName: lastName,
      phone: normalizedPhone,
      password: password,
      avatarBase64: avatarBase64,
      googleAccount: googleAccount ?? users[index].googleAccount,
    );
    users[index] = updated;
    await _saveUsers(users);
    await setSession(updated.id);
    return updated;
  }
}
