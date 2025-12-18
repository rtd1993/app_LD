import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'dart:typed_data';
import 'firebase_options.dart';
import 'config/app_theme.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'services/firebase_service.dart';
import 'screens/home_screen.dart';

/// Handler GLOBALE per messaggi Firebase in background
/// DEVE essere top-level function (fuori da qualsiasi classe)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Inizializza Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  
  debugPrint('🔥 [BACKGROUND] Messaggio ricevuto: ${message.messageId}');
  debugPrint('📦 [BACKGROUND] Data: ${message.data}');
  
  // Estrai titolo e body dai data
  final String title = message.data['title'] ?? message.data['titolo'] ?? 'Notifica';
  final String body = message.data['body'] ?? message.data['messaggio'] ?? '';
  
  debugPrint('📧 [BACKGROUND] Titolo: $title');
  debugPrint('📝 [BACKGROUND] Corpo: $body');
  
  // CRITICO: Inizializza il plugin di notifiche locali
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = 
      FlutterLocalNotificationsPlugin();
  
  // Inizializza Android notification channel
  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  
  const InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
  );
  
  await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  
  // Crea il notification channel se non esiste
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'liberamente_donna_channel',
    'Notifiche LiberamenteDonna',
    description: 'Notifiche per prenotazioni, promemoria e aggiornamenti',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
    enableLights: true,
    showBadge: true,
  );
  
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);
  
  // Pattern di vibrazione: pausa, vibrazione, pausa, vibrazione
  final vibrationPattern = Int64List.fromList([0, 1000, 500, 1000]);
  
  final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'liberamente_donna_channel',
    'Notifiche LiberamenteDonna',
    channelDescription: 'Notifiche per prenotazioni, promemoria e aggiornamenti',
    importance: Importance.max,
    priority: Priority.max,
    playSound: true,
    sound: const RawResourceAndroidNotificationSound('notification'),
    enableVibration: true,
    vibrationPattern: vibrationPattern,
    enableLights: true,
    showWhen: true,
    ticker: 'Nuova notifica',
    icon: '@mipmap/ic_launcher',
    largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
    styleInformation: const BigTextStyleInformation(''),
    category: AndroidNotificationCategory.message,
    fullScreenIntent: true,
  );

  const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
    presentAlert: true,
    presentBadge: true,
    presentSound: true,
  );

  final NotificationDetails notificationDetails = NotificationDetails(
    android: androidDetails,
    iOS: iosDetails,
  );

  try {
    await flutterLocalNotificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      notificationDetails,
      payload: message.data.toString(),
    );
    debugPrint('✅ [BACKGROUND] Notifica mostrata nel system tray');
  } catch (e) {
    debugPrint('❌ [BACKGROUND] Errore mostrando notifica: $e');
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inizializza Firebase
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('✅ Firebase Core inizializzato');
  } catch (e) {
    debugPrint('❌ Errore inizializzazione Firebase Core: $e');
  }
  
  // IMPORTANTE: Registra il background handler PRIMA di tutto
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  debugPrint('✅ Background handler registrato');
  
  // Inizializza Firebase Messaging
  try {
    await FirebaseService().initialize();
    debugPrint('✅ Firebase Messaging inizializzato');
  } catch (e) {
    debugPrint('❌ Errore inizializzazione Firebase Messaging: $e');
  }
  
  // Inizializza localizzazione italiana
  await initializeDateFormatting('it_IT', null);
  
  runApp(const LiberamenteDonnaApp());
}

class LiberamenteDonnaApp extends StatelessWidget {
  const LiberamenteDonnaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LiberamenteDonna',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
      // Definisci routes named per navigazione
      routes: {
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const HomeScreen(),
      },
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    // Aspetta 1 secondo per mostrare lo splash
    await Future.delayed(const Duration(seconds: 1));

    // Controlla se l''utente � gi� loggato
    final isLoggedIn = await _authService.isLoggedIn();

    if (!mounted) return;

    // Naviga alla schermata appropriata
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => isLoggedIn ? const HomeScreen() : const LoginScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.primaryPink,
              AppTheme.primaryPurple,
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo/Icona
              Icon(
                Icons.fitness_center,
                size: 120,
                color: Colors.white,
              ),
              const SizedBox(height: 24),
              
              // Nome app
              Text(
                'LiberamenteDonna',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 48),
              
              // Loading indicator
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
