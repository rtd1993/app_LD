import 'dart:async';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = 
      FlutterLocalNotificationsPlugin();
  
  String? _token;
  final _messageController = StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get onMessage => _messageController.stream;

  /// Inizializza Firebase e richiede permessi
  Future<void> initialize() async {
    try {
      // Richiedi permessi notifiche
      NotificationSettings settings = await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      debugPrint('� Firebase: Permessi notifiche: ${settings.authorizationStatus}');

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        debugPrint('✅ Firebase: Permessi concessi');
      } else if (settings.authorizationStatus == AuthorizationStatus.provisional) {
        debugPrint('⚠️ Firebase: Permessi provvisori');
      } else {
        debugPrint('❌ Firebase: Permessi negati');
      }

      // Configura notification channel Android
      await _setupAndroidNotificationChannel();

      // NOTA: Il background handler è registrato nel main.dart
      // Non serve registrarlo qui

      // Handler per messaggi quando app è in foreground
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('🔥 Foreground Message: ${message.messageId}');
        debugPrint('📦 Data: ${message.data}');
        debugPrint('📬 Notification: ${message.notification?.title}');
        
        // Estrai titolo e body: prima da notification, poi da data
        final String title = message.notification?.title ?? 
                            message.data['title'] ?? 
                            message.data['titolo'] ?? 
                            'Notifica';
        final String body = message.notification?.body ?? 
                           message.data['body'] ?? 
                           message.data['messaggio'] ?? 
                           '';
        
        debugPrint('📧 Titolo: $title');
        debugPrint('📝 Corpo: $body');
        
        // CRITICO: Mostra notifica locale in foreground
        // Android NON mostra automaticamente notification quando app è aperta
        _showLocalNotification(title, body, message.data);

        _messageController.add({
          'notification': {
            'title': title,
            'body': body,
          },
          'data': message.data,
        });
      });

      // Handler per tap su notifica quando app è in background
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('📱 Notification Tapped (Background): ${message.messageId}');
        
        final String title = message.data['title'] ?? message.data['titolo'] ?? 'Notifica';
        final String body = message.data['body'] ?? message.data['messaggio'] ?? '';
        
        _messageController.add({
          'notification': {
            'title': title,
            'body': body,
          },
          'data': message.data,
          'opened': true,
        });
      });

      // Controlla se app è stata aperta da una notifica (quando era terminated)
      RemoteMessage? initialMessage = await _firebaseMessaging.getInitialMessage();
      if (initialMessage != null) {
        debugPrint('🔥 Notification Tapped (Terminated): ${initialMessage.messageId}');
        
        final String title = initialMessage.data['title'] ?? initialMessage.data['titolo'] ?? 'Notifica';
        final String body = initialMessage.data['body'] ?? initialMessage.data['messaggio'] ?? '';
        
        _messageController.add({
          'notification': {
            'title': title,
            'body': body,
          },
          'data': initialMessage.data,
          'opened': true,
        });
      }

      debugPrint('✅ FirebaseService: Inizializzato correttamente');
      
    } catch (e) {
      debugPrint('❌ FirebaseService: Errore inizializzazione: $e');
    }
  }

  /// Configura il notification channel Android con suono e priorità
  Future<void> _setupAndroidNotificationChannel() async {
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'liberamente_donna_channel', // ID univoco del canale
      'Notifiche LiberamenteDonna', // Nome visibile all'utente
      description: 'Notifiche per prenotazioni, promemoria e aggiornamenti',
      importance: Importance.max, // Cambiato da high a max
      playSound: true,
      sound: RawResourceAndroidNotificationSound('notification'), // Suono personalizzato o default
      enableVibration: true,
      enableLights: true,
      showBadge: true,
      ledColor: Color.fromARGB(255, 255, 0, 0), // LED rosso
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // Inizializza flutter_local_notifications
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint('🔔 Notifica cliccata: ${response.payload}');
        // Gestisci il tap sulla notifica
      },
    );

    debugPrint('✅ Android Notification Channel configurato');
  }

  /// Mostra notifica locale con suono nel system tray
  Future<void> _showLocalNotification(
    String title,
    String body,
    Map<String, dynamic> data,
  ) async {
    debugPrint('🔔 Mostrando notifica locale: $title');
    
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'liberamente_donna_channel',
      'Notifiche LiberamenteDonna',
      channelDescription: 'Notifiche per prenotazioni, promemoria e aggiornamenti',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
      enableLights: true,
      showWhen: true,
      ticker: 'Nuova notifica',
      icon: '@mipmap/ic_launcher',
      category: AndroidNotificationCategory.message,
      visibility: NotificationVisibility.public,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    try {
      final notificationId = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      debugPrint('📱 Notification ID: $notificationId');
      
      await _localNotifications.show(
        notificationId,
        title,
        body,
        notificationDetails,
        payload: data.toString(),
      );
      debugPrint('✅ Notifica mostrata nel system tray');
    } catch (e) {
      debugPrint('❌ Errore mostrando notifica: $e');
      // Prova con configurazione minima
      try {
        const simpleDetails = AndroidNotificationDetails(
          'liberamente_donna_channel',
          'Notifiche LiberamenteDonna',
          importance: Importance.max,
          priority: Priority.max,
        );
        await _localNotifications.show(
          DateTime.now().millisecondsSinceEpoch ~/ 1000,
          title,
          body,
          const NotificationDetails(android: simpleDetails),
        );
        debugPrint('✅ Notifica mostrata con configurazione semplificata');
      } catch (e2) {
        debugPrint('❌ Errore anche con configurazione semplificata: $e2');
      }
    }
  }

  /// Ottieni il token FCM del dispositivo
  Future<String?> getToken() async {
    try {
      _token = await _firebaseMessaging.getToken();
      debugPrint('🔑 FCM Token: $_token');
      
      // Listener per refresh del token
      _firebaseMessaging.onTokenRefresh.listen((newToken) {
        _token = newToken;
        debugPrint('🔄 FCM Token aggiornato: $newToken');
        // TODO: Invia il nuovo token al backend
      });
      
      return _token;
    } catch (e) {
      debugPrint('❌ Errore recupero token: $e');
      return null;
    }
  }

  /// Sottoscrivi a un topic
  Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      debugPrint('✅ Sottoscritto al topic: $topic');
    } catch (e) {
      debugPrint('❌ Errore sottoscrizione topic $topic: $e');
    }
  }

  /// Annulla sottoscrizione da un topic
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      debugPrint('✅ Rimosso da topic: $topic');
    } catch (e) {
      debugPrint('❌ Errore rimozione topic $topic: $e');
    }
  }

  /// Richiesta permessi notifiche (per compatibilità)
  Future<bool> requestNotificationPermissions() async {
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    return settings.authorizationStatus == AuthorizationStatus.authorized;
  }

  /// Mostra notifica locale manuale (per testing e compatibilità)
  Future<void> showLocalNotification({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    await _showLocalNotification(title, body, data ?? {});
  }

  /// Test notifica
  Future<void> testLocalNotification() async {
    await showLocalNotification(
      title: 'Test Notifica',
      body: 'Questa è una notifica di test!',
    );
  }

  void dispose() {
    _messageController.close();
  }
}
