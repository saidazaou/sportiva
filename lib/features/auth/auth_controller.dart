import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:uuid/uuid.dart';

import '../../core/utils/password_hasher.dart';
import '../../data/models/models.dart';
import '../../data/remote/supabase_service.dart';
import '../../data/repositories/user_repository.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Dati raccolti in fase di registrazione.
class RegistrationData {
  const RegistrationData({
    required this.name,
    required this.email,
    required this.password,
    this.age,
    this.favoriteSportId = 'football',
    this.level = ExerciseLevel.beginner,
    this.goal = 'Migliorare la tecnica',
    this.parentalConsent = false,
  });

  final String name;
  final String email;
  final String password;
  final int? age;
  final String favoriteSportId;
  final ExerciseLevel level;
  final String goal;
  final bool parentalConsent;
}

/// Gestisce login, registrazione e sessione.
/// - Con Supabase configurato usa Supabase Auth (password mai salvate in locale).
/// - Senza Supabase usa account locali con password protette da PBKDF2.
///   Il PRIMO account creato sul dispositivo riceve il ruolo amministratore.
class AuthController extends ChangeNotifier {
  AuthController(this.users, this.remote);

  final UserRepository users;
  final SupabaseService remote;
  static const _uuid = Uuid();

  AppUser? _user;
  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get isAdmin => _user?.isAdmin ?? false;
  bool get isOnlineMode => remote.isEnabled;

  /// Ripristina l'ultima sessione all'avvio.
  Future<void> restore() async {
    if (remote.isEnabled) {
      final u = remote.currentUser;
      if (u != null) {
        _user = await users.getUser(u.id) ?? await _cacheRemoteUser(u, null);
        _refreshRoleInBackground(u.id);
      }
    } else {
      final id = await users.currentUserId();
      if (id != null) _user = await users.getUser(id);
    }
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final mail = email.trim().toLowerCase();
    if (remote.isEnabled) {
      try {
        final res = await remote.client.auth.signInWithPassword(email: mail, password: password);
        final u = res.user;
        if (u == null) throw const AuthException('Accesso non riuscito.');
        _user = await _cacheRemoteUser(u, null);
        final remoteProfile = await _safe(() => remote.fetchProfile(u.id));
        if (remoteProfile != null) await users.saveProfile(remoteProfile);
      } on sb.AuthException catch (e) {
        throw AuthException(_translate(e.message));
      }
    } else {
      final u = await users.findByEmail(mail);
      if (u == null || !PasswordHasher.verify(password, u.salt, u.passwordHash)) {
        throw const AuthException('Email o password non corretti.');
      }
      _user = u;
      await users.setCurrentUserId(u.id);
    }
    notifyListeners();
  }

  Future<void> register(RegistrationData d) async {
    final mail = d.email.trim().toLowerCase();
    if (d.password.length < 8) throw const AuthException('La password deve avere almeno 8 caratteri.');
    AppUser created;
    if (remote.isEnabled) {
      try {
        final res = await remote.client.auth.signUp(email: mail, password: d.password, data: {'display_name': d.name});
        final u = res.user;
        if (u == null) throw const AuthException('Registrazione non riuscita.');
        if (res.session == null) {
          throw const AuthException('Ti abbiamo inviato un\'email di conferma. Conferma l\'indirizzo e poi accedi.');
        }
        created = await _cacheRemoteUser(u, d.name);
      } on sb.AuthException catch (e) {
        throw AuthException(_translate(e.message));
      }
    } else {
      if (await users.findByEmail(mail) != null) {
        throw const AuthException('Esiste già un account con questa email su questo dispositivo.');
      }
      final isFirst = await users.countLocalUsers() == 0;
      final salt = PasswordHasher.newSalt();
      created = AppUser(
        id: _uuid.v4(),
        email: mail,
        displayName: d.name.trim(),
        role: isFirst ? UserRole.admin : UserRole.user,
        salt: salt,
        passwordHash: PasswordHasher.hash(d.password, salt),
        createdAt: DateTime.now(),
      );
      await users.saveUser(created);
      await users.setCurrentUserId(created.id);
    }
    final profile = UserProfile(
      userId: created.id,
      displayName: d.name.trim(),
      age: d.age,
      favoriteSportId: d.favoriteSportId,
      level: d.level,
      goal: d.goal,
      parentalConsent: d.parentalConsent,
      updatedAt: DateTime.now(),
    );
    await users.saveProfile(profile);
    await users.setGoal(created.id, GoalType.weeklySessions, 3);
    if (remote.isEnabled && profile.canSync) await _safe(() => remote.pushProfile(profile));
    _user = created;
    notifyListeners();
  }

  Future<void> logout() async {
    if (remote.isEnabled) await _safe(() => remote.client.auth.signOut());
    await users.setCurrentUserId(null);
    _user = null;
    notifyListeners();
  }

  Future<void> updateDisplayName(String name) async {
    final u = _user;
    if (u == null) return;
    _user = u.copyWith(displayName: name);
    await users.saveUser(_user!);
    notifyListeners();
  }

  Future<AppUser> _cacheRemoteUser(sb.User u, String? name) async {
    final existing = await users.getUser(u.id);
    final user = AppUser(
      id: u.id,
      email: u.email ?? '',
      displayName: name ?? existing?.displayName ?? (u.userMetadata?['display_name'] as String?) ?? 'Atleta',
      role: existing?.role ?? UserRole.user,
      isRemote: true,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    await users.saveUser(user);
    _refreshRoleInBackground(u.id);
    return user;
  }

  /// Il ruolo viene sempre letto dal server (tabella user_profiles).
  void _refreshRoleInBackground(String userId) {
    _safe(() => remote.fetchRole(userId)).then((role) async {
      if (role == null || _user?.id != userId || _user?.role == role) return;
      _user = _user!.copyWith(role: role);
      await users.saveUser(_user!);
      notifyListeners();
    });
  }

  static Future<T?> _safe<T>(Future<T> Function() f) async {
    try {
      return await f();
    } catch (_) {
      return null;
    }
  }

  static String _translate(String msg) {
    final m = msg.toLowerCase();
    if (m.contains('invalid login')) return 'Email o password non corretti.';
    if (m.contains('already registered')) return 'Esiste già un account con questa email.';
    if (m.contains('email not confirmed')) return 'Conferma prima il tuo indirizzo email.';
    return msg;
  }
}
