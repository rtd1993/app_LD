import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:async';

import '../config/app_theme.dart';
import '../services/notification_service.dart';
import '../models/notifica.dart';

class NotificheScreen extends StatefulWidget {
  const NotificheScreen({super.key});

  @override
  State<NotificheScreen> createState() => _NotificheScreenState();
}

class _NotificheScreenState extends State<NotificheScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  final _notificationService = NotificationService();
  

  List<Notifica> _tutte = [];
  List<Notifica> _nonLette = [];

  bool _isLoading = true;
  String? _errorMessage;
  
  // Stream subscription per notifiche realtime
  StreamSubscription<Map<String, dynamic>>? _notificheSubscription;
  AppLifecycleState? _lastLifecycleState;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 2, vsync: this);
    _loadNotifiche();
    _setupNotificationListener();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    _notificheSubscription?.cancel();
    super.dispose();
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('🔄 NotificheScreen Lifecycle: $state');
    
    // Se l'app torna in foreground, ricarica le notifiche
    if (_lastLifecycleState != null &&
        (_lastLifecycleState == AppLifecycleState.paused ||
         _lastLifecycleState == AppLifecycleState.inactive ||
         _lastLifecycleState == AppLifecycleState.hidden) &&
        state == AppLifecycleState.resumed) {
      debugPrint('✅ NotificheScreen - Ricarico notifiche...');
      _loadNotifiche();
    }
    
    _lastLifecycleState = state;
  }

  /// Setup del listener per notifiche in tempo reale
  void _setupNotificationListener() {
    _notificheSubscription = _notificationService.notificheStream.listen(
      (event) {
        if (mounted) {
          if (event['type'] == 'new_notification') {
            // Nuova notifica ricevuta - ricarica la lista
            print('📩 UI: Nuova notifica ricevuta, aggiorno lista...');
            _loadNotifiche();
          } else if (event['type'] == 'refresh_needed') {
            // Refresh richiesto (es. app aperta da notifica)
            print('🔄 UI: Refresh richiesto, aggiorno lista...');
            _loadNotifiche();
          }
        }
      },
      onError: (error) {
        print('Errore stream notifiche: $error');
      },
    );
  }

  Future<void> _loadNotifiche() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _notificationService.getNotifiche();

      if (result['success'] == true && mounted) {
        setState(() {
          _tutte = result['notifiche'] as List<Notifica>;
          _nonLette = _tutte.where((n) => !n.letta).toList();
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = result['message'] ?? 'Errore caricamento notifiche';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Errore: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _segnaComeLetta(Notifica notifica) async {
    if (notifica.letta) return;

    final result = await _notificationService.segnaComeLetta(notifica.id);

    if (result['success'] == true && mounted) {
      // Ricarica lista
      _loadNotifiche();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notifica segnata come letta'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  Future<void> _segnaTutteComeLette() async {
    if (_nonLette.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Segna tutte come lette'),
        content: Text(
          'Vuoi segnare tutte le ${_nonLette.length} notifiche non lette come lette?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Conferma'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final result = await _notificationService.segnaTutteComeLette();

    if (result['success'] == true && mounted) {
      _loadNotifiche();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tutte le notifiche segnate come lette'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifiche'),
        actions: [
          if (_nonLette.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.done_all),
              tooltip: 'Segna tutte come lette',
              onPressed: _segnaTutteComeLette,
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(
              icon: const Icon(Icons.notifications),
              text: 'Tutte (${_tutte.length})',
              iconMargin: const EdgeInsets.only(bottom: 4),
            ),
            Tab(
              icon: const Icon(Icons.notifications_active),
              text: 'Non lette (${_nonLette.length})',
              iconMargin: const EdgeInsets.only(bottom: 4),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? _buildError()
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildNotificheList(_tutte, showAll: true),
                    _buildNotificheList(_nonLette, showAll: false),
                  ],
                ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            _errorMessage ?? 'Errore sconosciuto',
            style: TextStyle(color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _loadNotifiche,
            icon: const Icon(Icons.refresh),
            label: const Text('Riprova'),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificheList(List<Notifica> notifiche, {required bool showAll}) {
    if (notifiche.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              showAll ? Icons.notifications_none : Icons.notifications_off,
              size: 80,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              showAll
                  ? 'Nessuna notifica'
                  : 'Nessuna notifica non letta',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[500],
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              showAll
                  ? 'Le notifiche appariranno qui quando disponibili'
                  : 'Tutte le notifiche sono state lette',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[400],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadNotifiche,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: notifiche.length,
        itemBuilder: (context, index) {
          final notifica = notifiche[index];
          return _buildNotificaCard(notifica);
        },
      ),
    );
  }

  Widget _buildNotificaCard(Notifica notifica) {
    final prioritaColor = _getPrioritaColor(notifica.priorita);
    final tipoIcon = _getTipoIcon(notifica.tipo);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: notifica.isNonLetta ? 3 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: notifica.isNuova
            ? BorderSide(color: AppTheme.primaryPink, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: () => _segnaComeLetta(notifica),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: notifica.isNonLetta
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white,
                      prioritaColor.withOpacity(0.05),
                    ],
                  )
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: tipo + priorità + data
                Row(
                  children: [
                    // Icona tipo
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: prioritaColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        tipoIcon,
                        color: prioritaColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Titolo
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            notifica.titolo,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: notifica.isNonLetta
                                  ? FontWeight.bold
                                  : FontWeight.w600,
                              color: notifica.isNonLetta
                                  ? Colors.black87
                                  : Colors.grey[700],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatTipo(notifica.tipo),
                            style: TextStyle(
                              fontSize: 12,
                              color: prioritaColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Badge priorità
                    if (notifica.isPrioritaAlta)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'URGENTE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    // Indicatore non letta
                    if (notifica.isNonLetta)
                      Container(
                        margin: const EdgeInsets.only(left: 8),
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryPink,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                // Messaggio
                Text(
                  notifica.messaggio,
                  style: TextStyle(
                    fontSize: 14,
                    color: notifica.isNonLetta
                        ? Colors.black87
                        : Colors.grey[600],
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                // Footer: data
                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      size: 14,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatData(notifica.dataCreazione),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[500],
                      ),
                    ),
                    const Spacer(),
                    if (notifica.letta && notifica.dataLettura != null)
                      Row(
                        children: [
                          Icon(
                            Icons.done_all,
                            size: 14,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Letta ${_formatDataBreve(notifica.dataLettura!)}',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[400],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _getPrioritaColor(String priorita) {
    switch (priorita) {
      case 'alta':
        return Colors.red;
      case 'media':
        return Colors.orange;
      case 'bassa':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  IconData _getTipoIcon(String tipo) {
    switch (tipo) {
      case 'lezione_modificata':
        return Icons.edit_calendar;
      case 'lezione_cancellata':
        return Icons.event_busy;
      case 'abbonamento_scadenza':
        return Icons.card_membership;
      case 'certificato_scadenza':
        return Icons.medical_services;
      case 'quota_scadenza':
        return Icons.payment;
      case 'messaggio_operatore':
        return Icons.campaign;
      default:
        return Icons.notifications;
    }
  }

  String _formatTipo(String tipo) {
    switch (tipo) {
      case 'lezione_modificata':
        return 'Lezione modificata';
      case 'lezione_cancellata':
        return 'Lezione cancellata';
      case 'abbonamento_scadenza':
        return 'Abbonamento in scadenza';
      case 'certificato_scadenza':
        return 'Certificato medico in scadenza';
      case 'quota_scadenza':
        return 'Quota associativa in scadenza';
      case 'messaggio_operatore':
        return 'Messaggio';
      default:
        return 'Notifica';
    }
  }

  String _formatData(DateTime data) {
    final now = DateTime.now();
    final diff = now.difference(data);

    if (diff.inMinutes < 1) {
      return 'Proprio ora';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes} min fa';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} ${diff.inHours == 1 ? 'ora' : 'ore'} fa';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} ${diff.inDays == 1 ? 'giorno' : 'giorni'} fa';
    } else {
      return DateFormat('dd/MM/yyyy HH:mm').format(data);
    }
  }

  String _formatDataBreve(DateTime data) {
    final now = DateTime.now();
    final diff = now.difference(data);

    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m fa';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h fa';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}g fa';
    } else {
      return DateFormat('dd/MM').format(data);
    }
  }
}
