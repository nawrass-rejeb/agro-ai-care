import 'package:bcrypt/bcrypt.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import 'database_service.dart';

class AuthResult {
  final bool success;
  final AppUser? user;
  final String? error;
  AuthResult({required this.success, this.user, this.error});
}

class AuthService {
  // Singleton
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final _db = DatabaseService();
  final _secureStorage = const FlutterSecureStorage();
  final _uuid = const Uuid();

  static const _keyUserId = 'current_user_id';

  // Hachage bcrypt
  String _hashPassword(String password) {
    final salt = BCrypt.gensalt(logRounds: 10);
    return BCrypt.hashpw(password, salt);
  }

  bool _verifyPassword(String password, String storedHash) {
    return BCrypt.checkpw(password, storedHash);
  }

  // Inscription
  Future<AuthResult> register(String name, String email, String password) async {
    final existing = await _db.getUserByEmail(email);
    if (existing != null) {
      return AuthResult(success: false, error: 'Cet email est déjà utilisé.');
    }
    
    final user = AppUser(
      id: _uuid.v4(),
      name: name,
      email: email,
      createdAt: DateTime.now(),
    );

    await _db.insertUser(user, _hashPassword(password));
    await _secureStorage.write(key: _keyUserId, value: user.id);
    return AuthResult(success: true, user: user);
  }

  // Connexion
  Future<AuthResult> login(String email, String password, {bool remember = false}) async {
    final row = await _db.getUserByEmail(email);
    if (row == null) {
      return AuthResult(success: false, error: 'Email introuvable.');
    }

    final storedHash = row['password_hash'] as String;
    if (!_verifyPassword(password, storedHash)) {
      return AuthResult(success: false, error: 'Mot de passe incorrect.');
    }

    final user = AppUser.fromMap(row);
    await _secureStorage.write(key: _keyUserId, value: user.id);
    return AuthResult(success: true, user: user);
  }

  // Déconnexion
  Future<void> logout() async => await _secureStorage.delete(key: _keyUserId);

  // Récupération de la session (Méthode utilisée par le Provider)
  Future<AppUser?> getLoggedInUser() async {
    final userId = await _secureStorage.read(key: _keyUserId);
    if (userId == null) return null;
    return _db.getUserById(userId);
  }

  Future<bool> isLoggedIn() async => (await _secureStorage.read(key: _keyUserId)) != null;
}