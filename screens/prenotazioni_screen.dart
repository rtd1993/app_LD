import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/app_theme.dart';
import '../services/api_service.dart';
import '../models/prenotazione.dart';

class PrenotazioniScreen extends StatefulWidget {
  const PrenotazioniScreen({super.key});

  @override
  State<PrenotazioniScreen> createState() => _PrenotazioniScreenState();
}

class _PrenotazioniScreenState extends State<PrenotazioniScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  final _apiService = ApiService();
  
  List<Prenotazione> _prenotazioniEffettuate = [];
  List<Prenotazione> _listaAttesa = [];
  List<Prenotazione> _storico = [];
  
  bool _isLoading = true;
  String? _errorMessage;
  
  // Filtri per storico
  DateTime? _storicoDataInizio;
  DateTime? _storicoDataFine;
  
  AppLifecycleState? _lastLifecycleState;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 3, vsync: this);
    
    // Imposta filtro storico: ultime 4 settimane (1 mese)
    final oggi = DateTime.now();
    _storicoDataFine = oggi;
    _storicoDataInizio = oggi.subtract(const Duration(days: 28));
    
    _loadPrenotazioni();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('🔄 PrenotazioniScreen Lifecycle: $state');
    
    // Se l'app torna in foreground, ricarica le prenotazioni
    if (_lastLifecycleState != null &&
        (_lastLifecycleState == AppLifecycleState.paused ||
         _lastLifecycleState == AppLifecycleState.inactive ||
         _lastLifecycleState == AppLifecycleState.hidden) &&
        state == AppLifecycleState.resumed) {
      debugPrint('✅ PrenotazioniScreen - Ricarico dati...');
      _loadPrenotazioni();
    }
    
    _lastLifecycleState = state;
  }

  Future<void> _loadPrenotazioni() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final tutte = await _apiService.getPrenotazioni();

      if (mounted) {
        setState(() {
          final ora = DateTime.now();
          
          // 1. PRENOTAZIONI EFFETTUATE (confermate, visibili fino a fine lezione)
          _prenotazioniEffettuate = tutte.where((p) {
            if (p.stato != 'confermata') return false;
            
            // Parse data e orario fine
            final dataLezione = DateTime.tryParse(p.dataLezione);
            if (dataLezione == null) return false;
            
            // Combina data + orario fine
            DateTime dataOraFine = dataLezione;
            if (p.orarioFine != null && p.orarioFine!.length >= 5) {
              final parts = p.orarioFine!.split(':');
              if (parts.length >= 2) {
                dataOraFine = DateTime(
                  dataLezione.year,
                  dataLezione.month,
                  dataLezione.day,
                  int.tryParse(parts[0]) ?? 0,
                  int.tryParse(parts[1]) ?? 0,
                );
              }
            }
            
            // Visibile solo fino all'orario di fine lezione
            return ora.isBefore(dataOraFine) || ora.isAtSameMomentAs(dataOraFine);
          }).toList();
          
          // 2. LISTA D'ATTESA (in_attesa, visibili fino a inizio lezione)
          _listaAttesa = tutte.where((p) {
            if (p.stato != 'in_attesa') return false;
            
            // Parse data e orario inizio
            final dataLezione = DateTime.tryParse(p.dataLezione);
            if (dataLezione == null) return false;
            
            // Combina data + orario inizio
            DateTime dataOraInizio = dataLezione;
            if (p.orarioInizio != null && p.orarioInizio!.length >= 5) {
              final parts = p.orarioInizio!.split(':');
              if (parts.length >= 2) {
                dataOraInizio = DateTime(
                  dataLezione.year,
                  dataLezione.month,
                  dataLezione.day,
                  int.tryParse(parts[0]) ?? 0,
                  int.tryParse(parts[1]) ?? 0,
                );
              }
            }
            
            // Visibile solo fino all'orario di inizio lezione
            return ora.isBefore(dataOraInizio) || ora.isAtSameMomentAs(dataOraInizio);
          }).toList();
          
          // 3. STORICO (tutte le prenotazioni passate nel range di date)
          _storico = tutte.where((p) {
            final dataLezione = DateTime.tryParse(p.dataLezione);
            if (dataLezione == null) return false;
            
            // Per confermate: passate se è passato l'orario di fine
            if (p.stato == 'confermata') {
              DateTime dataOraFine = dataLezione;
              if (p.orarioFine != null && p.orarioFine!.length >= 5) {
                final parts = p.orarioFine!.split(':');
                if (parts.length >= 2) {
                  dataOraFine = DateTime(
                    dataLezione.year,
                    dataLezione.month,
                    dataLezione.day,
                    int.tryParse(parts[0]) ?? 0,
                    int.tryParse(parts[1]) ?? 0,
                  );
                }
              }
              if (!ora.isAfter(dataOraFine)) return false; // Non ancora passata
            }
            
            // Per lista attesa: passate se è passato l'orario di inizio
            if (p.stato == 'in_attesa') {
              DateTime dataOraInizio = dataLezione;
              if (p.orarioInizio != null && p.orarioInizio!.length >= 5) {
                final parts = p.orarioInizio!.split(':');
                if (parts.length >= 2) {
                  dataOraInizio = DateTime(
                    dataLezione.year,
                    dataLezione.month,
                    dataLezione.day,
                    int.tryParse(parts[0]) ?? 0,
                    int.tryParse(parts[1]) ?? 0,
                  );
                }
              }
              if (!ora.isAfter(dataOraInizio)) return false; // Non ancora passata
            }
            
            // Annullate sono sempre nello storico se nel range
            
            // Applica filtro date storico
            if (_storicoDataInizio != null && dataLezione.isBefore(_storicoDataInizio!)) {
              return false;
            }
            if (_storicoDataFine != null && dataLezione.isAfter(_storicoDataFine!)) {
              return false;
            }
            
            return true;
          }).toList();
          
          // Ordina storico per data decrescente (più recenti prima)
          _storico.sort((a, b) {
            final dataA = DateTime.tryParse(a.dataLezione) ?? DateTime(1970);
            final dataB = DateTime.tryParse(b.dataLezione) ?? DateTime(1970);
            return dataB.compareTo(dataA);
          });
          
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Le Mie Prenotazioni'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              icon: Icon(Icons.event_available),
              text: 'Prenotate',
              iconMargin: EdgeInsets.only(bottom: 4),
            ),
            Tab(
              icon: Icon(Icons.hourglass_empty),
              text: 'Lista Attesa',
              iconMargin: EdgeInsets.only(bottom: 4),
            ),
            Tab(
              icon: Icon(Icons.history),
              text: 'Storico',
              iconMargin: EdgeInsets.only(bottom: 4),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? _buildErrorWidget()
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildPrenotazioniList(_prenotazioniEffettuate, 'Nessuna prenotazione attiva'),
                    _buildPrenotazioniList(_listaAttesa, 'Non sei in lista d\'attesa'),
                    _buildStoricoTab(),
                  ],
                ),
    );
  }

  // Tab Storico con filtro date
  Widget _buildStoricoTab() {
    return Column(
      children: [
        // Filtro date
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            border: Border(
              bottom: BorderSide(color: Colors.grey.shade300),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.filter_list, size: 20),
                  const SizedBox(width: 8),
                  const Text(
                    'Periodo:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _mostraSelettorePeriodo,
                    icon: const Icon(Icons.calendar_month, size: 18),
                    label: const Text('Cambia', style: TextStyle(fontSize: 13)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _formatRangePeriodo(),
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
        // Lista prenotazioni
        Expanded(
          child: _buildPrenotazioniList(_storico, 'Nessuna prenotazione nello storico'),
        ),
      ],
    );
  }

  String _formatRangePeriodo() {
    if (_storicoDataInizio == null || _storicoDataFine == null) {
      return 'Tutte le prenotazioni';
    }
    final formatter = DateFormat('dd/MM/yyyy');
    return '${formatter.format(_storicoDataInizio!)} - ${formatter.format(_storicoDataFine!)}';
  }

  Future<void> _mostraSelettorePeriodo() async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Seleziona Periodo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text('Ultimo mese'),
              onTap: () {
                final oggi = DateTime.now();
                setState(() {
                  _storicoDataFine = oggi;
                  _storicoDataInizio = oggi.subtract(const Duration(days: 28));
                });
                Navigator.pop(context);
                _loadPrenotazioni();
              },
            ),
            ListTile(
              leading: const Icon(Icons.calendar_month),
              title: const Text('Ultimi 3 mesi'),
              onTap: () {
                final oggi = DateTime.now();
                setState(() {
                  _storicoDataFine = oggi;
                  _storicoDataInizio = oggi.subtract(const Duration(days: 90));
                });
                Navigator.pop(context);
                _loadPrenotazioni();
              },
            ),
            ListTile(
              leading: const Icon(Icons.calendar_view_month),
              title: const Text('Ultimi 6 mesi'),
              onTap: () {
                final oggi = DateTime.now();
                setState(() {
                  _storicoDataFine = oggi;
                  _storicoDataInizio = oggi.subtract(const Duration(days: 180));
                });
                Navigator.pop(context);
                _loadPrenotazioni();
              },
            ),
            ListTile(
              leading: const Icon(Icons.date_range),
              title: const Text('Tutto lo storico'),
              onTap: () {
                setState(() {
                  _storicoDataInizio = null;
                  _storicoDataFine = null;
                });
                Navigator.pop(context);
                _loadPrenotazioni();
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.edit_calendar),
              title: const Text('Periodo personalizzato'),
              onTap: () {
                Navigator.pop(context);
                _mostraSeletorePeriodoPersonalizzato();
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Chiudi'),
          ),
        ],
      ),
    );
  }

  Future<void> _mostraSeletorePeriodoPersonalizzato() async {
    DateTime? dataInizio = _storicoDataInizio;
    DateTime? dataFine = _storicoDataFine;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Periodo Personalizzato'),
        content: StatefulBuilder(
          builder: (context, setDialogState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Data inizio
              ListTile(
                leading: const Icon(Icons.event),
                title: const Text('Data Inizio'),
                subtitle: Text(
                  dataInizio != null 
                    ? DateFormat('dd/MM/yyyy').format(dataInizio!)
                    : 'Seleziona data inizio',
                ),
                onTap: () async {
                  final data = await showDatePicker(
                    context: context,
                    initialDate: dataInizio ?? DateTime.now().subtract(const Duration(days: 28)),
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (data != null) {
                    setDialogState(() => dataInizio = data);
                  }
                },
              ),
              // Data fine
              ListTile(
                leading: const Icon(Icons.event),
                title: const Text('Data Fine'),
                subtitle: Text(
                  dataFine != null 
                    ? DateFormat('dd/MM/yyyy').format(dataFine!)
                    : 'Seleziona data fine',
                ),
                onTap: () async {
                  final data = await showDatePicker(
                    context: context,
                    initialDate: dataFine ?? DateTime.now(),
                    firstDate: dataInizio ?? DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (data != null) {
                    setDialogState(() => dataFine = data);
                  }
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () {
              if (dataInizio != null && dataFine != null) {
                if (dataInizio!.isAfter(dataFine!)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('La data inizio deve essere precedente alla data fine'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
                setState(() {
                  _storicoDataInizio = dataInizio;
                  _storicoDataFine = dataFine;
                });
                Navigator.pop(context);
                _loadPrenotazioni();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Seleziona entrambe le date'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Applica'),
          ),
        ],
      ),
    );
  }

  Widget _buildPrenotazioniList(List<Prenotazione> prenotazioni, String emptyMessage) {
    if (prenotazioni.isEmpty) {
      return _buildEmptyState(emptyMessage);
    }

    return RefreshIndicator(
      onRefresh: _loadPrenotazioni,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: prenotazioni.length,
        itemBuilder: (context, index) {
          return _buildPrenotazioneCard(prenotazioni[index]);
        },
      ),
    );
  }

  Widget _buildPrenotazioneCard(Prenotazione prenotazione) {
    final nomeCorso = prenotazione.nomeCorso ?? 'Corso';
    final dataLezione = prenotazione.dataLezione;
    final orarioInizio = prenotazione.orarioInizio ?? '';
    final orarioFine = prenotazione.orarioFine ?? '';
    final locandina = prenotazione.locandina;
    final hasFoto = locandina != null && locandina.isNotEmpty;
    
    Color statusColor = AppTheme.primaryPink;
    IconData statusIcon = Icons.event;
    String statusText = '';
    
    switch (prenotazione.stato) {
      case 'confermata':
        statusColor = AppTheme.successColor;
        statusIcon = Icons.check_circle;
        statusText = 'Confermata';
        break;
      case 'in_attesa':
        statusColor = Colors.orange;
        statusIcon = Icons.hourglass_empty;
        // Mostra posizione in lista attesa
        if (prenotazione.listaAttesa != null && prenotazione.listaAttesa! > 0) {
          statusText = 'Lista attesa ${prenotazione.listaAttesa}°';
        } else {
          statusText = 'In attesa';
        }
        break;
      case 'annullata':
        statusColor = AppTheme.errorColor;
        statusIcon = Icons.cancel;
        statusText = 'Annullata';
        break;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: prenotazione.stato == 'confermata' 
            ? BorderSide(color: AppTheme.successColor.withValues(alpha: 0.3), width: 1)
            : BorderSide.none,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header con foto o colore di stato
          if (hasFoto)
            Stack(
              children: [
                // Foto corso
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  child: Image.network(
                    locandina,
                    height: 140,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 140,
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.2),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                        ),
                        child: Center(
                          child: Icon(Icons.fitness_center, size: 50, color: statusColor),
                        ),
                      );
                    },
                  ),
                ),
                // Gradiente overlay
                Container(
                  height: 140,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.2),
                        Colors.black.withValues(alpha: 0.6),
                      ],
                    ),
                  ),
                ),
                // Nome corso + status badge sovrapposti
                Positioned(
                  bottom: 12,
                  left: 12,
                  right: 12,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          nomeCorso,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                            shadows: [
                              Shadow(
                                offset: Offset(0, 1),
                                blurRadius: 3,
                                color: Colors.black54,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: statusColor,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon, size: 14, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              statusText,
                              style: const TextStyle(
                                color: Colors.white,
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
            )
          else
            // Fallback senza foto
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.15),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      nomeCorso,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: statusColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 14, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(
                          statusText,
                          style: const TextStyle(
                            color: Colors.white,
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
          
          // Dettagli prenotazione
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Data e orario
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today, size: 16, color: AppTheme.textSecondary),
                            const SizedBox(width: 8),
                            Text(
                              dataLezione.isNotEmpty
                                  ? DateFormat('dd/MM/yyyy').format(DateTime.parse(dataLezione))
                                  : 'Data non disponibile',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (orarioInizio.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade800,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.access_time, size: 16, color: Colors.white),
                            const SizedBox(width: 6),
                            Text(
                              orarioFine.isNotEmpty 
                                  ? '${orarioInizio.substring(0, 5)} - ${orarioFine.substring(0, 5)}'
                                  : orarioInizio.substring(0, 5),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                
                // Azioni
                if (prenotazione.stato == 'confermata' && prenotazione.puoCancellare) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => _mostraDialogCancellazione(prenotazione),
                        icon: const Icon(Icons.cancel, size: 18),
                        label: const Text('Cancella'),
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: AppTheme.errorColor,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          elevation: 2,
                        ),
                      ),
                    ],
                  ),
                ],
                
                // Lista attesa
                if (prenotazione.stato == 'in_attesa') ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.info_outline, size: 16, color: Colors.orange),
                        const SizedBox(width: 8),
                        Text(
                          'Posizione in lista: ${prenotazione.listaAttesa ?? 'N/D'}',
                          style: const TextStyle(
                            color: Colors.orange,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _mostraDialogCancellazione(Prenotazione prenotazione) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancella Prenotazione'),
        content: const Text(
          'Sei sicuro di voler cancellare questa prenotazione?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _cancellaPrenotazione(prenotazione);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Cancella'),
          ),
        ],
      ),
    );
  }

  Future<void> _cancellaPrenotazione(Prenotazione prenotazione) async {
    // Mostra loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      await _apiService.cancellaPrenotazione(prenotazione.id);
      
      if (!mounted) return;
      
      // Chiudi loading
      Navigator.pop(context);
      
      // Mostra successo
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Prenotazione cancellata con successo'),
          backgroundColor: AppTheme.successColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      
      // Ricarica lista
      await _loadPrenotazioni();
      
    } catch (e) {
      if (!mounted) return;
      
      // Chiudi loading
      Navigator.pop(context);
      
      // Mostra errore
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore: ${e.toString()}'),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.event_busy,
              size: 80,
              color: AppTheme.textSecondary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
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
              onPressed: _loadPrenotazioni,
              child: const Text('Riprova'),
            ),
          ],
        ),
      ),
    );
  }
}
