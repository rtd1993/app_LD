import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/notifica.dart';
import '../models/preferenze_notifiche.dart';
import 'auth_service.dart';

/// Service per gestione notifiche
class NotificationService {
  
  final _authService = AuthService();

  // Cache per badge count
  int _badgeCount = 0;
  int get badgeCount => _badgeCount;

  // Stream controller per notifiche in tempo reale
  final _notificheStreamController = StreamController<Map<String, dynamic>>.broadcast();
  
  /// Stream delle notifiche in tempo reale
  Stream<Map<String, dynamic>> get notificheStream => _notificheStreamController.stream;

  // ========== REALTIME NOTIFICATIONS ==========

  /// Notifica che è arrivata una nuova notifica (chiamato da FirebaseService)
  void notifyNewNotification(Map<String, dynamic> notificationData) {
    print('📩 Nuova notifica ricevuta: ${notificationData['title']}');
    
    // Aggiorna badge count
    incrementBadgeCount();
    
    // Invia evento nel stream per aggiornare la UI
    _notificheStreamController.add({
      'type': 'new_notification',
      'data': notificationData,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  /// Forza aggiornamento lista notifiche (per UI)
  void refreshNotifications() {
    _notificheStreamController.add({
      'type': 'refresh_needed',
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  /// Chiudi il stream controller
  void dispose() {
    _notificheStreamController.close();
  }

  // ========== LISTA NOTIFICHE ==========

  /// Ottieni lista notifiche con filtri
  Future<Map<String, dynamic>> getNotifiche({
    int? limite,
    bool? soloNonLette,
    String? tipo,
  }) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');

      print('Get notifiche: limite=$limite, soloNonLette=$soloNonLette, tipo=$tipo');

      // Costruisci query params
      final queryParams = <String, String>{};
      if (limite != null) queryParams['limite'] = limite.toString();
      if (soloNonLette == true) queryParams['solo_non_lette'] = 'true';
      if (tipo != null && tipo.isNotEmpty) queryParams['tipo'] = tipo;

      final uri = Uri.parse(ApiConfig.notificheLista)
          .replace(queryParameters: queryParams);

      final response = await http.get(
        uri,
        headers: ApiConfig.headersWithToken(token),
      ).timeout(ApiConfig.connectionTimeout);

      print('Notifiche response: ${response.statusCode}');
      print('Notifiche body: ${response.body}');

      try {
        final data = jsonDecode(response.body);
        
        print('Notifiche data parsed: $data');

        if (response.statusCode == 200 && data['success'] == true) {
          final notificheResponse = NotificheResponse.fromJson(data);
          
          print('NotificheResponse creato: $notificheResponse');
          
          // Aggiorna badge count
          _badgeCount = notificheResponse.nonLette;
          
          return {
            'success': true,
            'notifiche': notificheResponse.notifiche,
            'totale': notificheResponse.totale,
            'non_lette': notificheResponse.nonLette,
            'ha_nuove': notificheResponse.haNuove,
          };
        } else {
          return {
            'success': false,
            'message': data['message'] ?? 'Errore recupero notifiche',
          };
        }
      } catch (parseError) {
        print('Errore parsing notifiche: $parseError');
        print('Response body era: ${response.body}');
        return {
          'success': false,
          'message': 'Errore parsing dati: $parseError',
        };
      }
    } catch (e) {
      print('Errore get notifiche: $e');
      return {
        'success': false,
        'message': 'Errore di connessione',
      };
    }
  }

  /// Ottieni ultime N notifiche (per badge campanella)
  Future<List<Notifica>> getUltimeNotifiche({int limite = 5}) async {
    try {
      final result = await getNotifiche(limite: limite);
      if (result['success'] == true) {
        return result['notifiche'] as List<Notifica>;
      }
      return [];
    } catch (e) {
      print('Errore get ultime notifiche: $e');
      return [];
    }
  }

  /// Ottieni ultima notifica (per HomeScreen)
  Future<Notifica?> getUltimaNotifica() async {
    try {
      final notifiche = await getUltimeNotifiche(limite: 1);
      return notifiche.isNotEmpty ? notifiche.first : null;
    } catch (e) {
      print('Errore get ultima notifica: $e');
      return null;
    }
  }

  /// Ottieni solo notifiche non lette
  Future<List<Notifica>> getNotificheNonLette({int? limite}) async {
    try {
      final result = await getNotifiche(
        limite: limite,
        soloNonLette: true,
      );
      if (result['success'] == true) {
        return result['notifiche'] as List<Notifica>;
      }
      return [];
    } catch (e) {
      print('Errore get notifiche non lette: $e');
      return [];
    }
  }

  /// Ottieni count notifiche non lette (per badge)
  Future<int> getCountNonLette() async {
    try {
      final result = await getNotifiche(limite: 1); // Solo per avere il count
      if (result['success'] == true) {
        _badgeCount = result['non_lette'] as int;
        return _badgeCount;
      }
      return 0;
    } catch (e) {
      print('Errore get count non lette: $e');
      return 0;
    }
  }

  // ========== SEGNA COME LETTA ==========

  /// Segna una notifica come letta
  Future<Map<String, dynamic>> segnaComeLetta(int idNotifica) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');

      print('Segna come letta: notifica $idNotifica');

      final response = await http.put(
        Uri.parse(ApiConfig.notificheSegnaLetta),
        headers: ApiConfig.headersWithToken(token),
        body: jsonEncode({
          'id_notifica': idNotifica,
          'letta': true,
        }),
      ).timeout(ApiConfig.connectionTimeout);

      print('Segna letta response: ${response.statusCode}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        // Decrementa badge count
        if (_badgeCount > 0) _badgeCount--;
        
        return {
          'success': true,
          'message': data['message'] ?? 'Notifica segnata come letta',
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Errore aggiornamento notifica',
        };
      }
    } catch (e) {
      print('Errore segna come letta: $e');
      return {
        'success': false,
        'message': 'Errore di connessione',
      };
    }
  }

  /// Segna tutte le notifiche come lette
  Future<Map<String, dynamic>> segnaTutteComeLette() async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');

      print('Segna tutte come lette');

      final response = await http.put(
        Uri.parse(ApiConfig.notificheSegnaLetta),
        headers: ApiConfig.headersWithToken(token),
        body: jsonEncode({
          'tutte': true,
        }),
      ).timeout(ApiConfig.connectionTimeout);

      print('Segna tutte lette response: ${response.statusCode}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        // Azzera badge count
        _badgeCount = 0;
        
        return {
          'success': true,
          'message': data['message'] ?? 'Tutte le notifiche segnate come lette',
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Errore aggiornamento notifiche',
        };
      }
    } catch (e) {
      print('Errore segna tutte come lette: $e');
      return {
        'success': false,
        'message': 'Errore di connessione',
      };
    }
  }

  // ========== PREFERENZE ==========

  /// Ottieni preferenze notifiche
  Future<Map<String, dynamic>> getPreferenze() async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');

      print('Get preferenze notifiche');

      final response = await http.get(
        Uri.parse(ApiConfig.notifichePreferenze),
        headers: ApiConfig.headersWithToken(token),
      ).timeout(ApiConfig.connectionTimeout);

      print('Preferenze response: ${response.statusCode}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final preferenze = PreferenzeNotifiche.fromJson(data['data']);
        
        return {
          'success': true,
          'preferenze': preferenze,
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Errore recupero preferenze',
        };
      }
    } catch (e) {
      print('Errore get preferenze: $e');
      return {
        'success': false,
        'message': 'Errore di connessione',
      };
    }
  }

  /// Aggiorna preferenze notifiche (generico)
  Future<Map<String, dynamic>> aggiornaPreferenze(Map<String, dynamic> preferenze) async {
    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('Token non trovato');

      print('Aggiorna preferenze notifiche: $preferenze');

      final response = await http.put(
        Uri.parse(ApiConfig.notifichePreferenze),
        headers: ApiConfig.headersWithToken(token),
        body: jsonEncode(preferenze),
      ).timeout(ApiConfig.connectionTimeout);

      print('Aggiorna preferenze response: ${response.statusCode}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': 'Preferenze aggiornate',
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Errore aggiornamento preferenze',
        };
      }
    } catch (e) {
      print('Errore aggiorna preferenze: $e');
      return {
        'success': false,
        'message': 'Errore di connessione',
      };
    }
  }

  /// Aggiorna device token per push notifications
  Future<Map<String, dynamic>> aggiornaDeviceToken({
    required String deviceToken,
    required String devicePlatform,
  }) async {
    return await aggiornaPreferenze({
      'device_token': deviceToken,
      'device_platform': devicePlatform,
    });
  }

  // ========== UTILITY ==========

  /// Reset badge count (chiamare dopo aver visualizzato le notifiche)
  void resetBadgeCount() {
    _badgeCount = 0;
  }

  /// Incrementa badge count (chiamare quando arriva push notification)
  void incrementBadgeCount() {
    _badgeCount++;
  }
}
