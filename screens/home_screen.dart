import 'package:flutter/material.dart';
import 'dart:async';
import '../config/app_theme.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../services/firebase_service.dart';
import '../models/dashboard.dart';
import '../models/notifica.dart' as notifica_model;
import '../models/notifica_fissata.dart';
import '../services/auth_service.dart';
import '../widgets/notifica_fissata.dart';
import 'palinsesto_screen.dart';
import 'prenotazioni_screen.dart';
import 'notifiche_screen.dart';
import 'profilo_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _apiService = ApiService();
  final _authService = AuthService();
  final _notificationService = NotificationService();
  final _firebaseService = FirebaseService();
  
  DashboardHome? _dashboard;
  notifica_model.Notifica? _ultimaNotifica;
  List<NotificaFissata> _notificheFissate = [];
  int _badgeCount = 0;
  
  bool _isLoading = true;
  String? _errorMessage;
  String _nomeCliente = '';
  
  StreamSubscription<Map<String, dynamic>>? _firebaseSubscription;
  AppLifecycleState? _lastLifecycleState;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadDashboard();
    _loadNomeCliente();
    _loadUltimaNotifica();
    _loadNotificheFissate();
    _setupFirebaseListener();
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _firebaseSubscription?.cancel();
    super.dispose();
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('🔄 App Lifecycle: $state (precedente: $_lastLifecycleState)');
    
    // Se l'app torna in foreground da background/paused, ricarica i dati
    if (_lastLifecycleState != null &&
        (_lastLifecycleState == AppLifecycleState.paused ||
         _lastLifecycleState == AppLifecycleState.inactive ||
         _lastLifecycleState == AppLifecycleState.hidden) &&
        state == AppLifecycleState.resumed) {
      debugPrint('✅ App tornata in foreground - Ricarico dati...');
      _reloadAllData();
    }
    
    _lastLifecycleState = state;
  }
  
  void _setupFirebaseListener() {
    // Ascolta le notifiche Firebase (sia in foreground che quando viene aperta da background)
    _firebaseSubscription = _firebaseService.onMessage.listen((message) {
      debugPrint('🔔 Firebase message ricevuto in HomeScreen: $message');
      
      // Se la notifica è stata aperta (tap), ricarica tutto
      if (message['opened'] == true) {
        debugPrint('📱 Notifica aperta - Ricarico dati...');
        _reloadAllData();
      } else {
        // Notifica ricevuta in foreground - ricarica solo notifiche
        debugPrint('📬 Notifica in foreground - Ricarico notifiche...');
        _loadUltimaNotifica();
        _loadNotificheFissate();
      }
    });
  }
  
  Future<void> _reloadAllData() async {
    await Future.wait([
      _loadDashboard(),
      _loadUltimaNotifica(),
      _loadNotificheFissate(),
    ]);
  }

  Future<void> _loadNomeCliente() async {
    final nome = await _authService.getClienteNome();
    if (mounted) {
      setState(() => _nomeCliente = nome ?? 'Cliente');
    }
  }

  Future<void> _loadUltimaNotifica() async {
    try {
      final notifica = await _notificationService.getUltimaNotifica();
      final count = await _notificationService.getCountNonLette();
      
      if (mounted) {
        setState(() {
          _ultimaNotifica = notifica;
          _badgeCount = count;
        });
      }
    } catch (e) {
      // Silent fail - non è critico
    }
  }

  Future<void> _loadNotificheFissate() async {
    try {
      print('📌 Caricamento notifiche fissate...');
      final result = await _apiService.getNotificheFissate();
      
      if (mounted) {
        setState(() {
          _notificheFissate = result
              .map((json) => NotificaFissata.fromJson(json))
              .toList();
        });
        print('✅ Caricate ${_notificheFissate.length} notifiche fissate');
      }
    } catch (e) {
      print('❌ Errore caricamento notifiche fissate: $e');
      // Silent fail - non è critico
    }
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      print('🏠 Inizio caricamento dashboard...');
      final result = await _apiService.getDashboardHome();
      
      print('🏠 Risultato API: ${result['success']}');
      print('🏠 Data ricevuta: ${result['data']}');
      
      if (mounted && result['success'] == true) {
        print('🏠 Parsing DashboardHome...');
        final dashboard = DashboardHome.fromJson(result['data']);
        print('🏠 Dashboard parsed con successo!');
        
        setState(() {
          _dashboard = dashboard;
          _isLoading = false;
        });
        
        print('🏠 Dashboard impostata nello stato');
      }
    } catch (e, stackTrace) {
      print('❌ Errore in _loadDashboard: $e');
      print('❌ StackTrace: $stackTrace');
      
      // Se il token non è valido, redirect a login
      if (e.toString().contains('Token non trovato') || 
          e.toString().contains('Non autorizzato')) {
        if (mounted) {
          Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
            '/login',
            (route) => false,
          );
        }
        return;
      }
      
      if (mounted) {
        setState(() {
          _errorMessage = 'Errore caricamento dati: $e';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('LiberamenteDonna'),
        actions: [
          // Campanello notifiche
          IconButton(
            icon: Stack(
              children: [
                const Icon(Icons.notifications_outlined),
                if (_badgeCount > 0)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppTheme.errorColor,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        _badgeCount > 9 ? '9+' : _badgeCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NotificheScreen()),
              ).then((_) => _loadUltimaNotifica()); // Ricarica dopo aver visualizzato
            },
          ),
        ],
      ),
      drawer: _buildDrawer(context),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? _buildErrorWidget()
              : RefreshIndicator(
                  onRefresh: () async {
                    await Future.wait([
                      _loadDashboard(),
                      _loadUltimaNotifica(),
                      _loadNotificheFissate(),
                    ]);
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Saluto
                        _buildWelcomeSection(),
                        const SizedBox(height: 24),
                        
                        // Notifiche Fissate (PRIORITÀ MASSIMA)
                        if (_notificheFissate.isNotEmpty) ...[
                          _buildNotificheFissate(),
                          const SizedBox(height: 20),
                        ],
                        
                        // Ultima Notifica
                        if (_ultimaNotifica != null) ...[
                          _buildUltimaNotifica(_ultimaNotifica!),
                          const SizedBox(height: 16),
                        ],
                        
                        // Avvisi Scadenze
                        if (_dashboard?.hasAvvisi == true) ...[
                          _buildAvvisiScadenze(_dashboard!.avvisi),
                          const SizedBox(height: 16),
                        ],
                        
                        // Lezioni Oggi
                        if (_dashboard?.hasLezioniOggi == true) ...[
                          _buildLezioniOggi(_dashboard!.lezioniOggi),
                          const SizedBox(height: 16),
                        ],
                        
                        // Lista Attesa
                        if (_dashboard?.hasListaAttesa == true) ...[
                          _buildListaAttesa(_dashboard!.listaAttesa),
                          const SizedBox(height: 16),
                        ],
                        
                        // Messaggio se non ci sono dati
                        if (_dashboard != null &&
                            !_dashboard!.hasAvvisi &&
                            !_dashboard!.hasLezioniOggi &&
                            !_dashboard!.hasListaAttesa) ...[
                          _buildEmptyState(),
                        ],
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.primaryPink, AppTheme.primaryPurple],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Icon(
                  Icons.fitness_center,
                  size: 48,
                  color: Colors.white,
                ),
                const SizedBox(height: 8),
                Text(
                  _nomeCliente,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home),
            title: const Text('Home'),
            selected: true,
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.calendar_today),
            title: const Text('Palinsesto Corsi'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PalinsestoScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.event_available),
            title: const Text('Le Mie Prenotazioni'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PrenotazioniScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text('Notifiche'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NotificheScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.person),
            title: const Text('Profilo'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfiloScreen()),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: AppTheme.errorColor),
            title: const Text('Esci', style: TextStyle(color: AppTheme.errorColor)),
            onTap: () async {
              // Chiudi drawer prima del logout
              Navigator.of(context).pop();
              
              // Esegui logout
              await _authService.logout();
              
              // Naviga a login (usa navigatore root)
              if (mounted) {
                Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
                  '/login',
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeSection() {
    final ora = DateTime.now().hour;
    String saluto = 'Buongiorno';
    IconData salutoIcon = Icons.wb_sunny;
    if (ora >= 12 && ora < 18) {
      saluto = 'Buon pomeriggio';
      salutoIcon = Icons.wb_cloudy;
    } else if (ora >= 18) {
      saluto = 'Buonasera';
      salutoIcon = Icons.nights_stay;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.primaryPink,
            AppTheme.primaryPurple,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryPink.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(salutoIcon, color: Colors.white.withValues(alpha: 0.9), size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$saluto,',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    Text(
                      _nomeCliente,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_dashboard != null) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildQuickStat(
                      Icons.event_available,
                      '${_dashboard!.lezioniOggi.where((l) => !l.isCompletata).length}',
                      'Attive',
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 40,
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                  Expanded(
                    child: _buildQuickStat(
                      Icons.today,
                      '${_dashboard!.lezioniOggi.length}',
                      'Oggi',
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 40,
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                  Expanded(
                    child: _buildQuickStat(
                      Icons.hourglass_empty,
                      '${_dashboard!.listaAttesa.length}',
                      'In attesa',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNotificheFissate() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.campaign,
              color: Colors.amber.shade700,
              size: 28,
            ),
            const SizedBox(width: 10),
            Text(
              '📌 Messaggi Importanti',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...(_notificheFissate.map((notifica) => NotificaFissataWidget(
          notifica: notifica,
        ))),
      ],
    );
  }

  Widget _buildQuickStat(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 24),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.9),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildUltimaNotifica(notifica_model.Notifica notifica) {
    return Card(
      elevation: notifica.letta ? 1 : 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: notifica.isNuova
            ? BorderSide(color: AppTheme.primaryPink, width: 2)
            : BorderSide.none,
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: notifica.isNonLetta
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white,
                    AppTheme.primaryPink.withValues(alpha: 0.05),
                  ],
                )
              : null,
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primaryPink.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              notifica.isMessaggioOperatore
                  ? Icons.campaign
                  : notifica.isLezioneCancellata || notifica.isLezioneModificata
                      ? Icons.event_busy
                      : Icons.notifications,
              color: AppTheme.primaryPink,
              size: 24,
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  notifica.titolo,
                  style: TextStyle(
                    fontWeight: notifica.isNonLetta ? FontWeight.bold : FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ),
              if (notifica.isNonLetta)
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryPink,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Text(
                notifica.messaggio,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: notifica.isNonLetta ? Colors.black87 : Colors.grey[600],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _formatDataNotifica(notifica.dataCreazione),
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[500],
                ),
              ),
            ],
          ),
          trailing: IconButton(
            icon: const Icon(Icons.arrow_forward_ios, size: 16),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NotificheScreen()),
              ).then((_) => _loadUltimaNotifica());
            },
          ),
        ),
      ),
    );
  }

  String _formatDataNotifica(DateTime data) {
    final now = DateTime.now();
    final diff = now.difference(data);

    if (diff.inMinutes < 1) {
      return 'Proprio ora';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes} min fa';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} ${diff.inHours == 1 ? 'ora' : 'ore'} fa';
    } else if (diff.inDays == 1) {
      return 'Ieri';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} giorni fa';
    } else {
      return '${data.day}/${data.month}/${data.year}';
    }
  }

  Widget _buildAvvisiScadenze(List<Avviso> avvisi) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.warning_amber,
              color: AppTheme.errorColor,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              'Avvisi',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...avvisi.map((avviso) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                elevation: avviso.isPrioritaAlta ? 3 : 1,
                color: avviso.isPrioritaAlta
                    ? AppTheme.errorColor.withValues(alpha: 0.05)
                    : null,
                child: ListTile(
                  leading: Icon(
                    _getAvvisoIcon(avviso.tipo),
                    color: avviso.isPrioritaAlta
                        ? AppTheme.errorColor
                        : Colors.orange,
                  ),
                  title: Text(
                    avviso.titolo,
                    style: TextStyle(
                      fontWeight: avviso.isPrioritaAlta
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  subtitle: Text(avviso.messaggio),
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildLezioniOggi(List<LezioneOggi> lezioni) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryPink.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.today,
                color: AppTheme.primaryPink,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Lezioni di Oggi',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...lezioni.map((lezione) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    // Header con gradiente
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: lezione.isCompletata
                              ? [AppTheme.successColor.withValues(alpha: 0.7), AppTheme.successColor]
                              : [AppTheme.primaryPink.withValues(alpha: 0.7), AppTheme.primaryPink],
                        ),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            lezione.isCompletata ? Icons.check_circle : Icons.event_available,
                            color: Colors.white,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lezione.nomeCorso,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  lezione.isCompletata ? 'Completata' : 'Confermata',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Dettagli
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(Icons.access_time, size: 18, color: AppTheme.textSecondary),
                          const SizedBox(width: 8),
                          Text(
                            lezione.orarioCompleto,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(),
                          if (!lezione.isCompletata)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryPink.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.circle, size: 8, color: AppTheme.primaryPink),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Attiva',
                                    style: TextStyle(
                                      color: AppTheme.primaryPink,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildListaAttesa(List<LezioneOggi> lezioni) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.hourglass_empty,
              color: Colors.orange,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              'Lista Attesa',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...lezioni.map((lezione) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                color: Colors.orange.withValues(alpha: 0.05),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.orange.withValues(alpha: 0.2),
                    child: Icon(Icons.access_time, color: Colors.orange),
                  ),
                  title: Text(lezione.nomeCorso),
                  subtitle: Text(
                    '${_formatDate(lezione.dataLezione)} - ${lezione.orarioCompleto}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 80,
              color: AppTheme.successColor.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'Tutto OK!',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppTheme.successColor,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Nessun avviso o lezione programmata per oggi',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 80, color: AppTheme.errorColor),
            const SizedBox(height: 16),
            Text(
              'Errore',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Errore sconosciuto',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadDashboard,
              child: const Text('Riprova'),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getAvvisoIcon(String tipo) {
    switch (tipo) {
      case 'certificato_medico':
        return Icons.medical_services;
      case 'quota_associativa':
        return Icons.card_membership;
      case 'abbonamento':
        return Icons.calendar_today;
      case 'lezioni_esaurite':
      case 'lezioni_in_esaurimento':
        return Icons.fitness_center;
      default:
        return Icons.warning;
    }
  }

  String _formatDate(DateTime date) {
    final giorni = ['Dom', 'Lun', 'Mar', 'Mer', 'Gio', 'Ven', 'Sab'];
    final mesi = [
      'Gen',
      'Feb',
      'Mar',
      'Apr',
      'Mag',
      'Giu',
      'Lug',
      'Ago',
      'Set',
      'Ott',
      'Nov',
      'Dic'
    ];
    return '${giorni[date.weekday % 7]} ${date.day} ${mesi[date.month - 1]}';
  }
}
