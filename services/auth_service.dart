import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/cliente.dart';
import '../config/api_config.dart';

/// Service per gestione autenticazione con persistenza
class AuthService {
  // Chiavi per SharedPreferences
  static const String _keyToken = 'auth_token';
  static const String _keyClienteId = 'cliente_id';
  static const String _keyClienteEmail = 'cliente_email';
  static const String _keyClienteNome = 'cliente_nome';
  static const String _keyFcmToken = 'fcm_token';
  
  // Cache in memoria per performance
  static String? _cachedToken;
  static int? _cachedClienteId;
  
  /// Salva dati login in storage persistente
  Future<void> saveLoginData({
    required String token,
    required Cliente cliente,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      await prefs.setString(_keyToken, token);
      await prefs.setInt(_keyClienteId, cliente.id);
      await prefs.setString(_keyClienteEmail, cliente.email ?? '');
      await prefs.setString(_keyClienteNome, cliente.nomeCompleto ?? '');
      
      // Aggiorna cache
      _cachedToken = token;
      _cachedClienteId = cliente.id;
      
      print('✅ Dati login salvati persistentemente');
      print('   Token: ${token.substring(0, 20)}...');
      print('   Cliente ID: ${cliente.id}');
      print('   Email: ${cliente.email}');
    } catch (e) {
      print('❌ Errore salvataggio login: $e');
    }
  }
  
  /// Salva token FCM per notifiche push
  Future<void> saveFcmToken(String fcmToken) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyFcmToken, fcmToken);
      print('✅ FCM Token salvato: ${fcmToken.substring(0, 20)}...');
    } catch (e) {
      print('❌ Errore salvataggio FCM token: $e');
    }
  }
  
  /// Recupera token FCM salvato
  Future<String?> getFcmToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keyFcmToken);
    } catch (e) {
      print('❌ Errore recupero FCM token: $e');
      return null;
    }
  }
  
  /// Recupera token JWT (con cache)
  Future<String?> getToken() async {
    // Usa cache se disponibile
    if (_cachedToken != null) {
      return _cachedToken;
    }
    
    try {
      final prefs = await SharedPreferences.getInstance();
      _cachedToken = prefs.getString(_keyToken);
      return _cachedToken;
    } catch (e) {
      print('❌ Errore recupero token: $e');
      return null;
    }
  }
  
  /// Verifica se utente è loggato
  Future<bool> isLoggedIn() async {
    final token = await getToken();
    final isLogged = token != null && token.isNotEmpty;
    print('🔐 Check login: ${isLogged ? "LOGGATO" : "NON LOGGATO"}');
    return isLogged;
  }
  
  /// Recupera ID cliente (con cache)
  Future<int?> getClienteId() async {
    // Usa cache se disponibile
    if (_cachedClienteId != null) {
      return _cachedClienteId;
    }
    
    try {
      final prefs = await SharedPreferences.getInstance();
      _cachedClienteId = prefs.getInt(_keyClienteId);
      return _cachedClienteId;
    } catch (e) {
      print('❌ Errore recupero cliente ID: $e');
      return null;
    }
  }
  
  /// Recupera email cliente
  Future<String?> getClienteEmail() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keyClienteEmail);
    } catch (e) {
      print('❌ Errore recupero email: $e');
      return null;
    }
  }
  
  /// Recupera nome cliente
  Future<String?> getClienteNome() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keyClienteNome);
    } catch (e) {
      print('❌ Errore recupero nome: $e');
      return null;
    }
  }
  
  /// Recupera dati completi cliente da API
  Future<Cliente?> getCurrentUser() async {
    try {
      final token = await getToken();
      if (token == null) return null;
      
      // Chiamata all'API dashboard (contiene dati cliente)
      final response = await http.get(
        Uri.parse(ApiConfig.dashboardHome),
        headers: ApiConfig.headersWithToken(token),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data']['cliente'] != null) {
          return Cliente.fromJson(data['data']['cliente']);
        }
      }
      return null;
    } catch (e) {
      print('❌ Errore recupero current user: $e');
      return null;
    }
  }
  
  /// Logout - cancella tutti i dati e rimuove FCM token dal server
  Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Rimuovi tutte le chiavi
      await prefs.remove(_keyToken);
      await prefs.remove(_keyClienteId);
      await prefs.remove(_keyClienteEmail);
      await prefs.remove(_keyClienteNome);
      await prefs.remove(_keyFcmToken);
      
      // Pulisci cache
      _cachedToken = null;
      _cachedClienteId = null;
      
      print('🚪 Logout completato');
    } catch (e) {
      print('❌ Errore logout: $e');
    }
  }
  
  /// Cancella tutto (per testing/reset completo)
  Future<void> clearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      
      // Pulisci cache
      _cachedToken = null;
      _cachedClienteId = null;
      
      print('🧹 Storage pulito completamente');
    } catch (e) {
      print('❌ Errore pulizia storage: $e');
    }
  }
}