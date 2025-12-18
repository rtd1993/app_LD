import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/cliente.dart';
import '../models/abbonamento.dart';
import '../models/prenotazione.dart';
import '../models/palinsesto_corso.dart';
import 'auth_service.dart';

/// Service per comunicazione con API REST
class ApiService {
  final _authService = AuthService();
  
  // ========== AUTH ==========
  
  /// Login cliente
  Future<Map<String, dynamic>> login({
    required String username,
    required String password,
  }) async {
    try {
      print('Login: $username');
      
      final response = await http.post(
        Uri.parse(ApiConfig.login),
        headers: ApiConfig.headers,
        body: jsonEncode({
          'username': username,
          'password': password,
        }),
      ).timeout(ApiConfig.connectionTimeout);
      
      print('Login response: ${response.statusCode}');
      
      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'token': data['data']['token'],
          'cliente': Cliente.fromJson(data['data']['user']),
          'primo_accesso': data['data']['primo_accesso'] ?? false,
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Errore durante il login',
        };
      }
    } catch (e) {
      print('Errore login: $e');
      return {
        'success': false,
        'message': 'Errore di connessione. Verifica la tua connessione internet.',
      };
    }
  }
  
  /// Cambio password cliente
  Future<Map<String, dynamic>> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');
      
      print('Change password');
      
      final response = await http.post(
        Uri.parse(ApiConfig.changePassword),
        headers: ApiConfig.headersWithToken(token),
        body: jsonEncode({
          'old_password': oldPassword,
          'new_password': newPassword,
        }),
      ).timeout(ApiConfig.connectionTimeout);
      
      print('Change password response: ${response.statusCode}');
      
      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Password modificata con successo',
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Errore durante il cambio password',
        };
      }
    } catch (e) {
      print('Errore changePassword: $e');
      return {
        'success': false,
        'message': 'Errore di connessione.',
      };
    }
  }
  
  /// Aggiorna FCM Token per notifiche push
  Future<bool> updateFcmToken(String fcmToken) async {
    try {
      final token = await _authService.getToken();
      if (token == null) {
        print('❌ updateFcmToken: Token non trovato');
        return false;
      }
      
      print('📱 Aggiornamento FCM Token: ${fcmToken.substring(0, 20)}...');
      
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/account/fcm_token.php'),
        headers: ApiConfig.headersWithToken(token),
        body: jsonEncode({
          'fcm_token': fcmToken,
        }),
      ).timeout(ApiConfig.connectionTimeout);
      
      print('FCM Token response: ${response.statusCode}');
      
      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['success'] == true) {
        print('✅ FCM Token aggiornato sul server');
        return true;
      } else {
        print('⚠️ Errore aggiornamento FCM Token: ${data['message']}');
        return false;
      }
    } catch (e) {
      print('❌ Errore updateFcmToken: $e');
      return false;
    }
  }
  
  // ========== NOTIFICHE FISSATE ==========
  
  /// Recupera notifiche fissate attive dalla dashboard
  Future<List<Map<String, dynamic>>> getNotificheFissate() async {
    try {
      final token = await _authService.getToken();
      if (token == null) {
        print('⚠️ Token auth non trovato');
        return [];
      }
      
      print('📌 Caricamento notifiche fissate...');
      
      final response = await http.get(
        Uri.parse(ApiConfig.notificheFissate),
        headers: ApiConfig.headersWithToken(token),
      ).timeout(ApiConfig.connectionTimeout);
      
      print('Notifiche fissate response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['notifiche'] != null) {
          final notifiche = List<Map<String, dynamic>>.from(data['notifiche']);
          print('✅ Caricate ${notifiche.length} notifiche fissate');
          return notifiche;
        }
      }
      
      print('⚠️ Nessuna notifica fissata trovata');
      return [];
    } catch (e) {
      print('❌ Errore getNotificheFissate: $e');
      return [];
    }
  }
  
  // ========== DETTAGLIO CORSO ==========
  
  /// Recupera dettaglio completo corso per modal
  Future<Map<String, dynamic>?> getDettaglioCorso(int idCorso) async {
    try {
      final token = await _authService.getToken();
      if (token == null) {
        print('⚠️ Token auth non trovato');
        return null;
      }
      
      print('🎓 Caricamento dettaglio corso ID: $idCorso');
      
      final response = await http.get(
        Uri.parse('${ApiConfig.dettaglioCorso}?id_corso=$idCorso'),
        headers: ApiConfig.headersWithToken(token),
      ).timeout(ApiConfig.connectionTimeout);
      
      print('Dettaglio corso response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          print('✅ Dettaglio corso caricato');
          return data['data'];
        }
      }
      
      print('⚠️ Corso non trovato');
      return null;
    } catch (e) {
      print('❌ Errore getDettaglioCorso: $e');
      return null;
    }
  }
  
  /// Recupero password via email
  Future<void> forgotPassword(String email) async {
    try {
      print('Forgot Password: $email');
      
      final response = await http.post(
        Uri.parse(ApiConfig.forgotPassword),
        headers: ApiConfig.headers,
        body: jsonEncode({'email': email}),
      ).timeout(ApiConfig.connectionTimeout);
      
      print('Forgot password response: ${response.statusCode}');
      
      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['success'] == true) {
        return;
      }
      
      throw Exception(data['message'] ?? 'Errore recupero password');
    } catch (e) {
      print('Errore forgotPassword: $e');
      rethrow;
    }
  }
  
  // ========== DASHBOARD ==========
  
  /// Recupera dati per dashboard home
  Future<Map<String, dynamic>> getDashboardHome() async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');
      
      print('GET Dashboard Home');
      
      final response = await http.get(
        Uri.parse(ApiConfig.dashboardHome),
        headers: ApiConfig.headersWithToken(token),
      ).timeout(ApiConfig.receiveTimeout);
      
      print('Dashboard response: ${response.statusCode}');
      print('Dashboard body: ${response.body}');
      
      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'data': data['data'],
        };
      }
      
      throw Exception(data['message'] ?? 'Errore recupero dashboard');
    } catch (e) {
      print('Errore getDashboardHome: $e');
      rethrow;
    }
  }
  
  // ========== PALINSESTO ==========
  
  /// Recupera palinsesto corsi per una data specifica
  Future<List<PalinsestoCorso>> getPalinsesto({String? data}) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');
      
      final queryParams = <String, String>{
        if (data != null) 'data': data,
      };
      
      final uri = Uri.parse(ApiConfig.palinsesto).replace(
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );
      
      print('GET Palinsesto: $uri');
      
      final response = await http.get(
        uri,
        headers: ApiConfig.headersWithToken(token),
      ).timeout(ApiConfig.receiveTimeout);
      
      final jsonData = jsonDecode(response.body);
      
      if (response.statusCode == 200 && jsonData['success'] == true) {
        final List<dynamic> palinsestoJson = jsonData['data']['palinsesto'];
        return palinsestoJson.map((json) => PalinsestoCorso.fromJson(json)).toList();
      }
      
      throw Exception(jsonData['message'] ?? 'Errore recupero palinsesto');
    } catch (e) {
      print('Errore getPalinsesto: $e');
      rethrow;
    }
  }
  
  /// Ottiene la lista delle persone prenotate per un corso
  Future<Map<String, dynamic>> getPrenotati(int idPalinsesto) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');
      
      final uri = Uri.parse(ApiConfig.prenotati).replace(
        queryParameters: {'id_palinsesto': idPalinsesto.toString()},
      );
      
      print('GET Prenotati: $uri');
      
      final response = await http.get(
        uri,
        headers: ApiConfig.headersWithToken(token),
      ).timeout(ApiConfig.receiveTimeout);
      
      final jsonData = jsonDecode(response.body);
      
      if (response.statusCode == 200 && jsonData['success'] == true) {
        return jsonData['data'];
      }
      
      throw Exception(jsonData['message'] ?? 'Errore recupero lista prenotati');
    } catch (e) {
      print('Errore getPrenotati: $e');
      rethrow;
    }
  }
  
  // ========== PRENOTAZIONI ==========
  
  /// Lista prenotazioni cliente
  Future<List<Prenotazione>> getPrenotazioni({
    String? stato,
    bool future = false,
  }) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');
      
      final queryParams = <String, String>{
        if (stato != null) 'stato': stato,
        if (future) 'future': 'true',
      };
      
      final uri = Uri.parse(ApiConfig.prenotazioniLista).replace(
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );
      
      print('GET Prenotazioni: $uri');
      
      final response = await http.get(
        uri,
        headers: ApiConfig.headersWithToken(token),
      ).timeout(ApiConfig.receiveTimeout);
      
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body.substring(0, response.body.length > 500 ? 500 : response.body.length)}');
      
      // Controlla se la risposta contiene HTML invece di JSON
      if (response.body.trim().startsWith('<') || response.body.contains('<br')) {
        throw Exception('Il server ha restituito un errore HTML invece di JSON. Possibile errore PHP nel backend.');
      }
      
      final jsonData = jsonDecode(response.body);
      
      if (response.statusCode == 200 && jsonData['success'] == true) {
        final List<dynamic> prenotazioniJson = jsonData['data']['prenotazioni'];
        return prenotazioniJson.map((json) => Prenotazione.fromJson(json)).toList();
      }
      
      throw Exception(jsonData['message'] ?? 'Errore recupero prenotazioni');
    } catch (e) {
      print('Errore getPrenotazioni: $e');
      rethrow;
    }
  }
  
  /// Crea nuova prenotazione
  Future<Map<String, dynamic>> creaPrenotazione(int idPalinsesto) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');
      
      print('POST Crea Prenotazione: palinsesto=$idPalinsesto');
      
      final response = await http.post(
        Uri.parse(ApiConfig.prenotazioniCrea),
        headers: ApiConfig.headersWithToken(token),
        body: jsonEncode({
          'id_palinsesto': idPalinsesto,
        }),
      ).timeout(ApiConfig.receiveTimeout);
      
      final jsonData = jsonDecode(response.body);
      
      if (response.statusCode == 200 && jsonData['success'] == true) {
        return {'success': true, 'data': jsonData['data']};
      }
      
      throw Exception(jsonData['message'] ?? 'Errore creazione prenotazione');
    } catch (e) {
      print('Errore creaPrenotazione: $e');
      rethrow;
    }
  }
  
  /// Cancella prenotazione esistente
  Future<Map<String, dynamic>> cancellaPrenotazione(int idPrenotazione) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');
      
      print('DELETE Cancella Prenotazione: id=$idPrenotazione');
      
      final response = await http.post(
        Uri.parse(ApiConfig.prenotazioniCancella),
        headers: ApiConfig.headersWithToken(token),
        body: jsonEncode({'id_prenotazione': idPrenotazione}),
      ).timeout(ApiConfig.receiveTimeout);
      
      final jsonData = jsonDecode(response.body);
      
      if (response.statusCode == 200 && jsonData['success'] == true) {
        return {'success': true, 'data': jsonData['data']};
      }
      
      throw Exception(jsonData['message'] ?? 'Errore cancellazione prenotazione');
    } catch (e) {
      print('Errore cancellaPrenotazione: $e');
      rethrow;
    }
  }
  
  // ========== PROFILO ==========
  
  /// Recupera profilo completo cliente
  Future<Map<String, dynamic>> getProfilo() async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');
      
      print('GET Profilo');
      
      final response = await http.get(
        Uri.parse(ApiConfig.profilo),
        headers: ApiConfig.headersWithToken(token),
      ).timeout(ApiConfig.receiveTimeout);
      
      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'cliente': Cliente.fromJson(data['data']['cliente']),
          'abbonamento': data['data']['abbonamento'] != null && data['data']['abbonamento'] is Map
              ? Abbonamento.fromJson(data['data']['abbonamento'])
              : null,
          'statistiche': data['data']['statistiche'],
          'accessi_settimanali': data['data']['accessi_settimanali'],
        };
      }
      
      throw Exception(data['message'] ?? 'Errore recupero profilo');
    } catch (e) {
      print('Errore getProfilo: $e');
      rethrow;
    }
  }
  
  /// Aggiorna dati profilo cliente (email, telefono)
  Future<Cliente> aggiornaProfilo({
    String? email,
    String? telefono,
  }) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');
      
      print('PUT Aggiorna Profilo');
      
      final body = <String, dynamic>{};
      if (email != null) body['email'] = email;
      if (telefono != null) body['telefono'] = telefono;
      
      final response = await http.put(
        Uri.parse(ApiConfig.aggiornaProfilo),
        headers: ApiConfig.headersWithToken(token),
        body: jsonEncode(body),
      ).timeout(ApiConfig.receiveTimeout);
      
      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['success'] == true) {
        return Cliente.fromJson(data['data']);
      }
      
      throw Exception(data['message'] ?? 'Errore aggiornamento profilo');
    } catch (e) {
      print('Errore aggiornaProfilo: $e');
      rethrow;
    }
  }
  
  /// Upload foto profilo
  Future<String> uploadFoto(String filePath) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');
      
      print('POST Upload Foto: $filePath');
      
      var request = http.MultipartRequest('POST', Uri.parse(ApiConfig.uploadFoto));
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromPath('foto', filePath));
      
      final streamedResponse = await request.send().timeout(ApiConfig.receiveTimeout);
      final response = await http.Response.fromStream(streamedResponse);
      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['success'] == true) {
        return data['data']['foto'];
      }
      
      throw Exception(data['message'] ?? 'Errore upload foto');
    } catch (e) {
      print('Errore uploadFoto: $e');
      rethrow;
    }
  }
  
  /// Upload certificato medico con data scadenza
  Future<Map<String, dynamic>> uploadCertificato({
    required String filePath,
    required String dataScadenza, // YYYY-MM-DD
  }) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');
      
      print('POST Upload Certificato: $filePath, scadenza: $dataScadenza');
      
      var request = http.MultipartRequest('POST', Uri.parse(ApiConfig.uploadCertificato));
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromPath('certificato', filePath));
      request.fields['data_scadenza'] = dataScadenza;
      
      print('Invio richiesta a: ${ApiConfig.uploadCertificato}');
      
      final streamedResponse = await request.send().timeout(ApiConfig.uploadTimeout);
      final response = await http.Response.fromStream(streamedResponse);
      
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');
      
      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'certificato_path': data['data']['certificato_medico_foto'],
          'scadenza': data['data']['certificato_medico_scadenza'],
          'giorni_rimanenti': data['data']['giorni_rimanenti'],
        };
      }
      
      throw Exception(data['message'] ?? 'Errore upload certificato');
    } catch (e) {
      print('Errore uploadCertificato: $e');
      rethrow;
    }
  }

  /// Cambia password
  Future<void> cambiaPassword(String oldPassword, String newPassword) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');
      
      print('POST Cambia Password');
      
      final response = await http.post(
        Uri.parse(ApiConfig.changePassword),
        headers: ApiConfig.headersWithToken(token),
        body: jsonEncode({
          'old_password': oldPassword,
          'new_password': newPassword,
        }),
      ).timeout(ApiConfig.receiveTimeout);
      
      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['success'] == true) {
        return;
      }
      
      throw Exception(data['message'] ?? 'Errore cambio password');
    } catch (e) {
      print('Errore cambiaPassword: $e');
      rethrow;
    }
  }
  
  /// Aggiorna FCM Token per notifiche push
  Future<bool> updateFcmToken(String? fcmToken) async {
    try {
      final token = await _authService.getToken();
      if (token == null) {
        print('⚠️ updateFcmToken: Token JWT non trovato');
        return false;
      }
      
      // Se fcmToken è null o vuoto, lo rimuoviamo dal server
      final tokenToSend = fcmToken ?? '';
      
      print('POST Update FCM Token: ${tokenToSend.isNotEmpty ? "${tokenToSend.substring(0, 20)}..." : "RIMOZIONE"}');
      
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/account/fcm_token.php'),
        headers: ApiConfig.headersWithToken(token),
        body: jsonEncode({
          'fcm_token': tokenToSend,
        }),
      ).timeout(ApiConfig.receiveTimeout);
      
      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['success'] == true) {
        print('✅ FCM Token ${tokenToSend.isNotEmpty ? "aggiornato" : "rimosso"} sul server');
        return true;
      }
      
      print('⚠️ Errore aggiornamento FCM Token: ${data["message"]}');
      return false;
    } catch (e) {
      print('❌ Errore updateFcmToken: $e');
      return false;
    }
  }
  
  // ========== TEST ==========
  
  /// Test connessione API
  Future<bool> testConnection() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConfig.test),
        headers: ApiConfig.headers,
      ).timeout(const Duration(seconds: 10));
      
      final data = jsonDecode(response.body);
      return response.statusCode == 200 && data['success'] == true;
    } catch (e) {
      print('Errore test connection: $e');
      return false;
    }
  }
}
