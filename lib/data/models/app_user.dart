import 'enums.dart';
import 'json_utils.dart';

/// Account utente. In modalità locale la password è salvata solo come hash
/// PBKDF2 con salt; con Supabase l'autenticazione è gestita dal server e
/// questi campi restano vuoti.
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.displayName,
    this.role = UserRole.user,
    this.passwordHash = '',
    this.salt = '',
    this.isRemote = false,
    required this.createdAt,
  });

  final String id;
  final String email;
  final String displayName;
  final UserRole role;
  final String passwordHash;
  final String salt;
  final bool isRemote;
  final DateTime createdAt;

  bool get isAdmin => role == UserRole.admin;

  AppUser copyWith({String? displayName, UserRole? role}) => AppUser(
    id: id,
    email: email,
    displayName: displayName ?? this.displayName,
    role: role ?? this.role,
    passwordHash: passwordHash,
    salt: salt,
    isRemote: isRemote,
    createdAt: createdAt,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'email': email,
    'display_name': displayName,
    'role': role.name,
    'password_hash': passwordHash,
    'salt': salt,
    'is_remote': isRemote,
    'created_at': iso(createdAt),
  };

  factory AppUser.fromMap(Map<String, Object?> m) => AppUser(
    id: m['id'] as String,
    email: m['email'] as String? ?? '',
    displayName: m['display_name'] as String? ?? '',
    role: enumByName(UserRole.values, m['role'], UserRole.user),
    passwordHash: m['password_hash'] as String? ?? '',
    salt: m['salt'] as String? ?? '',
    isRemote: toBool(m['is_remote']),
    createdAt: toDate(m['created_at']),
  );
}
