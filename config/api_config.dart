/// Configurazione API per l'app LiberamenteDonna
class ApiConfig {
  // Base URL del backend (server di produzione)
  static const String baseUrl = 'https://gestione.liberamentedonna.com/frontend/api';
  
  // Base URL per le immagini (locandine corsi, foto profilo, ecc.)
  static const String imagesBaseUrl = 'https://gestione.liberamentedonna.com/frontend';
  
  // Endpoints
  static const String login = '$baseUrl/auth/login.php';
  static const String changePassword = '$baseUrl/auth/change_password.php';
  static const String forgotPassword = '$baseUrl/auth/forgot_password.php';
  static const String dashboardHome = '$baseUrl/dashboard/home.php';
  static const String palinsesto = '$baseUrl/corsi/palinsesto.php';
  static const String prenotati = '$baseUrl/corsi/prenotati.php';
  static const String prenotazioniLista = '$baseUrl/prenotazioni/lista.php';
  static const String prenotazioniCrea = '$baseUrl/prenotazioni/crea.php';
  static const String prenotazioniCancella = '$baseUrl/prenotazioni/cancella.php';
  static const String profilo = '$baseUrl/cliente/profilo.php';
  static const String aggiornaProfilo = '$baseUrl/cliente/aggiorna_profilo.php';
  static const String uploadFoto = '$baseUrl/cliente/upload_foto.php';
  static const String uploadCertificato = '$baseUrl/cliente/upload_certificato.php';
  static const String notificheLista = '$baseUrl/notifiche/lista.php';
  static const String notificheSegnaLetta = '$baseUrl/notifiche/segna_letta.php';
  static const String notifichePreferenze = '$baseUrl/notifiche/preferenze.php';
  static const String notificheInvia = '$baseUrl/notifiche/invia.php';
  static const String notificheFissate = '$baseUrl/notifiche/fissate.php';
  static const String dettaglioCorso = '$baseUrl/corsi/dettaglio.php';
  static const String updateFcmToken = '$baseUrl/account/fcm_token.php';
  static const String test = '$baseUrl/test.php';
  
  // Headers
  static Map<String, String> get headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };
  
  static Map<String, String> headersWithToken(String token) => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
  };
  
  // Timeouts
  static const Duration connectionTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration uploadTimeout = Duration(seconds: 60);
}
