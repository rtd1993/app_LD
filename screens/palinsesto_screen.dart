import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/app_theme.dart';
import '../services/api_service.dart';
import '../models/palinsesto_corso.dart';
import '../widgets/dettaglio_corso_modal.dart';

class PalinsestoScreen extends StatefulWidget {
  const PalinsestoScreen({super.key});

  @override
  State<PalinsestoScreen> createState() => _PalinsestoScreenState();
}

class _PalinsestoScreenState extends State<PalinsestoScreen> with WidgetsBindingObserver {
  final _apiService = ApiService();
  List<PalinsestoCorso> _corsi = [];
  bool _isLoading = true;
  String? _errorMessage;
  DateTime _dataSelezionata = DateTime.now();
  AppLifecycleState? _lastLifecycleState;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadPalinsesto();
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('🔄 PalinsestoScreen Lifecycle: $state');
    
    // Se l'app torna in foreground, ricarica il palinsesto
    if (_lastLifecycleState != null &&
        (_lastLifecycleState == AppLifecycleState.paused ||
         _lastLifecycleState == AppLifecycleState.inactive ||
         _lastLifecycleState == AppLifecycleState.hidden) &&
        state == AppLifecycleState.resumed) {
      debugPrint('✅ PalinsestoScreen - Ricarico dati...');
      _loadPalinsesto();
    }
    
    _lastLifecycleState = state;
  }

  Future<void> _loadPalinsesto() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = DateFormat('yyyy-MM-dd').format(_dataSelezionata);
      final corsi = await _apiService.getPalinsesto(data: data);

      if (mounted) {
        setState(() {
          _corsi = corsi;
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

  Future<void> _selezionaData() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dataSelezionata,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
      locale: const Locale('it', 'IT'),
    );

    if (picked != null && picked != _dataSelezionata) {
      setState(() {
        _dataSelezionata = picked;
      });
      _loadPalinsesto();
    }
  }

  void _cambiaGiorno(int giorni) {
    setState(() {
      _dataSelezionata = _dataSelezionata.add(Duration(days: giorni));
    });
    _loadPalinsesto();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Palinsesto Corsi'),
      ),
      body: Column(
        children: [
          // Selettore data
          _buildDataSelector(),
          const Divider(height: 1),
          
          // Lista corsi
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? _buildErrorWidget()
                    : _corsi.isEmpty
                        ? _buildEmptyState()
                        : RefreshIndicator(
                            onRefresh: _loadPalinsesto,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _corsi.length,
                              itemBuilder: (context, index) {
                                return _buildCorsoCard(_corsi[index]);
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildDataSelector() {
    final DateFormat formatter = DateFormat('EEEE d MMMM', 'it_IT');
    final bool isOggi = DateFormat('yyyy-MM-dd').format(_dataSelezionata) ==
        DateFormat('yyyy-MM-dd').format(DateTime.now());
    final bool isDomani = DateFormat('yyyy-MM-dd').format(_dataSelezionata) ==
        DateFormat('yyyy-MM-dd').format(DateTime.now().add(const Duration(days: 1)));

    String dataLabel;
    if (isOggi) {
      dataLabel = 'Oggi';
    } else if (isDomani) {
      dataLabel = 'Domani';
    } else {
      dataLabel = formatter.format(_dataSelezionata);
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      color: AppTheme.primaryPink.withValues(alpha: 0.05),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () => _cambiaGiorno(-1),
          ),
          InkWell(
            onTap: _selezionaData,
            child: Row(
              children: [
                Icon(Icons.calendar_today, size: 20, color: AppTheme.primaryPink),
                const SizedBox(width: 8),
                Text(
                  dataLabel,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryPink,
                      ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.arrow_drop_down, color: AppTheme.primaryPink),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () => _cambiaGiorno(1),
          ),
        ],
      ),
    );
  }

  Widget _buildCorsoCard(PalinsestoCorso corso) {
    final bool hasBadge = corso.statusBadge.isNotEmpty;
    final bool hasFoto = corso.locandina != null && corso.locandina!.isNotEmpty;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: corso.prenotato ? 6 : 3,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: corso.prenotato 
            ? BorderSide(color: AppTheme.primaryPink, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: corso.puoPrenotare
            ? () => _mostraDialogPrenotazione(corso)
            : null,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Immagine corso (se disponibile)
            if (hasFoto)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: Stack(
                  children: [
                    // Immagine
                    Image.network(
                      corso.locandina!,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          height: 180,
                          color: Colors.grey.shade200,
                          child: Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                  : null,
                            ),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        print('Errore caricamento immagine: ${corso.locandina}');
                        print('Errore: $error');
                        return Container(
                          height: 180,
                          color: Colors.grey.shade300,
                          child: const Center(
                            child: Icon(Icons.fitness_center, size: 60, color: Colors.white),
                          ),
                        );
                      },
                    ),
                    // Gradiente overlay per leggibilità
                    Container(
                      height: 180,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.3),
                            Colors.black.withValues(alpha: 0.7),
                          ],
                        ),
                      ),
                    ),
                    // Nome corso sopra l'immagine
                    Positioned(
                      bottom: 12,
                      left: 12,
                      right: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            corso.nomeCorso,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 22,
                              shadows: [
                                Shadow(
                                  offset: Offset(0, 1),
                                  blurRadius: 3,
                                  color: Colors.black54,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Sala badge sopra l'immagine
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: corso.idSala == 1 
                                  ? Colors.blue.shade600
                                  : Colors.purple.shade600,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.meeting_room, size: 14, color: Colors.white),
                                const SizedBox(width: 4),
                                Text(
                                  _getSalaNome(corso.idSala),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Badge status in alto a destra
                    if (hasBadge)
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _getBadgeColor(corso),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            corso.statusBadge,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              )
            else
              // Fallback senza foto - header classico
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            corso.nomeCorso,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: corso.idSala == 1 
                                  ? Colors.blue.shade600
                                  : Colors.purple.shade600,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.meeting_room, size: 14, color: Colors.white),
                                const SizedBox(width: 4),
                                Text(
                                  _getSalaNome(corso.idSala),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hasBadge)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _getBadgeColor(corso),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          corso.statusBadge,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            
            // Contenuto card
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Orario e durata
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade800,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.access_time, size: 16, color: Colors.white),
                              const SizedBox(width: 6),
                              Text(
                                corso.orarioCompleto,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade700,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.timer, size: 16, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              '${corso.durataMinuti} min',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  
                  if (corso.descrizione != null && corso.descrizione!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () => _apriDettaglioCorso(corso.idCorso),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline, size: 18, color: Colors.grey.shade700),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                corso.descrizione!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.grey.shade800,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.arrow_forward_ios,
                              size: 14,
                              color: Colors.grey.shade600,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  
                  const SizedBox(height: 12),
                  
                  // Posti e azioni
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: () => _mostraListaPrenotati(corso),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: corso.isSoldOut 
                                ? Colors.red.shade50
                                : Colors.green.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: corso.isSoldOut 
                                  ? Colors.red.shade300
                                  : Colors.green.shade300,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.people,
                                size: 18,
                                color: corso.isSoldOut ? Colors.red.shade700 : Colors.green.shade700,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                corso.postiInfo,
                                style: TextStyle(
                                  color: corso.isSoldOut ? Colors.red.shade700 : Colors.green.shade700,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      
                      if (corso.prenotato && corso.puoCancellare)
                        ElevatedButton.icon(
                          onPressed: () => _mostraDialogCancellazione(corso),
                          icon: const Icon(Icons.cancel, size: 18),
                          label: const Text('Cancella'),
                          style: ElevatedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: AppTheme.errorColor,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            elevation: 2,
                          ),
                        )
                      else if (corso.puoPrenotare && corso.isPrenotabileOra)
                        ElevatedButton.icon(
                          onPressed: () => _mostraDialogPrenotazione(corso),
                          icon: const Icon(Icons.add_circle, size: 20),
                          label: const Text('Prenota', style: TextStyle(fontSize: 15)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryPink,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            elevation: 3,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        )
                      else if (!corso.isPrenotabileOra && !corso.dataPassata)
                        // Mostra quando si aprono le prenotazioni
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue.shade300),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.schedule, size: 14, color: Colors.blue.shade700),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Prenotabile da:',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.blue.shade700,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatDataOraApertura(corso.dataAperturaPrenotazioni),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.blue.shade900,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (!corso.isPrenotabileOra)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade400),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.lock, size: 16, color: Colors.grey.shade700),
                              const SizedBox(width: 4),
                              Text(
                                'Chiuse',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getBadgeColor(PalinsestoCorso corso) {
    if (corso.prenotato && corso.statoPrenotazioneCliente == 'confermata') {
      return AppTheme.successColor;
    } else if (corso.prenotato && corso.statoPrenotazioneCliente == 'in_attesa') {
      return Colors.orange;
    } else if (corso.isSoldOut) {
      return AppTheme.errorColor;
    } else if (corso.postiDisponibili <= 3) {
      return Colors.orange;
    }
    return AppTheme.primaryPink;
  }
  
  String _formatDataOraApertura(DateTime dt) {
    final giorni = ['Dom', 'Lun', 'Mar', 'Mer', 'Gio', 'Ven', 'Sab'];
    final giorno = giorni[dt.weekday % 7];
    final ora = dt.hour.toString().padLeft(2, '0');
    final minuti = dt.minute.toString().padLeft(2, '0');
    final giornoDel = dt.day.toString().padLeft(2, '0');
    final mese = dt.month.toString().padLeft(2, '0');
    final anno = dt.year;
    return '$ora:$minuti $giorno $giornoDel/$mese/$anno';
  }

  void _mostraDialogPrenotazione(PalinsestoCorso corso) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Conferma Prenotazione'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              corso.nomeCorso,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text('Data: ${DateFormat('dd/MM/yyyy').format(corso.data)}'),
            Text('Orario: ${corso.orarioCompleto}'),
            Text('Posti disponibili: ${corso.postiDisponibili}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _prenotaCorso(corso);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryPink,
              foregroundColor: Colors.white,
            ),
            child: const Text('Conferma'),
          ),
        ],
      ),
    );
  }

  void _mostraDialogCancellazione(PalinsestoCorso corso) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancella Prenotazione'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Sei sicuro di voler cancellare questa prenotazione?'),
            const SizedBox(height: 16),
            Text(
              corso.nomeCorso,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('${DateFormat('dd/MM/yyyy').format(corso.data)} - ${corso.orarioCompleto}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _cancellaPrenotazione(corso);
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

  void _apriDettaglioCorso(int idCorso) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DettaglioCorsoModal(idCorso: idCorso),
        fullscreenDialog: true,
      ),
    );
  }

  Future<void> _mostraListaPrenotati(PalinsestoCorso corso) async {
    try {
      // Mostra loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          ),
        ),
      );

      final data = await _apiService.getPrenotati(corso.id);
      
      if (!mounted) return;
      
      // Chiudi loading dialog
      Navigator.pop(context);
      
      // Mostra dialog con lista
      showDialog(
        context: context,
        builder: (context) => _buildDialogListaPrenotati(corso, data),
      );
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Chiudi loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Errore: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Widget _buildDialogListaPrenotati(PalinsestoCorso corso, Map<String, dynamic> data) {
    final statistiche = data['statistiche'] as Map<String, dynamic>;
    final prenotati = data['prenotati'] as List<dynamic>;
    
    final confermate = prenotati.where((p) => p['stato'] == 'confermata').toList();
    final listaAttesa = prenotati.where((p) => p['stato'] == 'in_attesa').toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primaryPink, AppTheme.primaryPurple],
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          corso.nomeCorso,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${DateFormat('dd/MM/yyyy').format(corso.data)} - ${corso.orarioCompleto}',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _buildStatChip(
                        Icons.check_circle,
                        '${statistiche['prenotazioni_confermate']}',
                        'Confermate',
                        Colors.green,
                      ),
                      const SizedBox(width: 8),
                      _buildStatChip(
                        Icons.schedule,
                        '${statistiche['prenotazioni_lista_attesa']}',
                        'In Attesa',
                        Colors.orange,
                      ),
                      const SizedBox(width: 8),
                      _buildStatChip(
                        Icons.event_seat,
                        '${statistiche['posti_disponibili']}',
                        'Disponibili',
                        Colors.blue,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            // Lista prenotati
            Expanded(
              child: prenotati.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.person_off, size: 64, color: Colors.grey.shade400),
                            const SizedBox(height: 16),
                            Text(
                              'Nessuna prenotazione',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (confermate.isNotEmpty) ...[
                          _buildSectionHeader('Prenotazioni Confermate', confermate.length, Colors.green),
                          const SizedBox(height: 8),
                          ...confermate.map((p) => _buildPrenotatoTile(p, false)),
                          const SizedBox(height: 16),
                        ],
                        if (listaAttesa.isNotEmpty) ...[
                          _buildSectionHeader('Lista d\'Attesa', listaAttesa.length, Colors.orange),
                          const SizedBox(height: 8),
                          ...listaAttesa.map((p) => _buildPrenotatoTile(p, true)),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatChip(IconData icon, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, int count, Color color) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 24,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade800,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            count.toString(),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPrenotatoTile(Map<String, dynamic> prenotato, bool isListaAttesa) {
    final baseUrl = 'https://gestione.liberamentedonna.com/frontend';
    final fotoUrl = prenotato['foto'] != null ? '$baseUrl${prenotato['foto']}' : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.primaryPink.withValues(alpha: 0.1),
          backgroundImage: fotoUrl != null ? NetworkImage(fotoUrl) : null,
          child: fotoUrl == null
              ? Icon(Icons.person, color: AppTheme.primaryPink)
              : null,
        ),
        title: Text(
          prenotato['nome_completo'],
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          DateFormat('dd/MM/yyyy HH:mm').format(
            DateTime.parse(prenotato['data_prenotazione']),
          ),
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        trailing: isListaAttesa
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange),
                ),
                child: Text(
                  '#${prenotato['lista_attesa']}',
                  style: const TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              )
            : Icon(Icons.check_circle, color: Colors.green.shade600, size: 20),
      ),
    );
  }

  Future<void> _prenotaCorso(PalinsestoCorso corso) async {
    try {
      setState(() => _isLoading = true);
      
      final response = await _apiService.creaPrenotazione(corso.id);
      
      if (mounted) {
        // Determina il messaggio e colore in base allo stato
        final isListaAttesa = response['stato'] == 'in_attesa';
        final messaggio = response['messaggio'] ?? 
            (isListaAttesa 
                ? 'Sei in lista d\'attesa per ${corso.nomeCorso}'
                : 'Prenotazione confermata per ${corso.nomeCorso}');
        final colore = isListaAttesa ? Colors.orange : AppTheme.successColor;
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(messaggio),
            backgroundColor: colore,
            duration: const Duration(seconds: 4),
          ),
        );
        
        // Ricarica palinsesto
        await _loadPalinsesto();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Errore: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _cancellaPrenotazione(PalinsestoCorso corso) async {
    if (corso.idPrenotazioneCliente == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ID prenotazione non trovato'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    try {
      setState(() => _isLoading = true);
      
      await _apiService.cancellaPrenotazione(corso.idPrenotazioneCliente!);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Prenotazione cancellata per ${corso.nomeCorso}'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        
        // Ricarica palinsesto
        await _loadPalinsesto();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Errore: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Widget _buildEmptyState() {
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
              'Nessun corso disponibile',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Non ci sono corsi programmati per questa data',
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
              onPressed: _loadPalinsesto,
              child: const Text('Riprova'),
            ),
          ],
        ),
      ),
    );
  }

  String _getSalaNome(int idSala) {
    switch (idSala) {
      case 1:
        return '🏋️ Sala Corsi';
      case 2:
        return '🧘 Sala Pesi';
      default:
        return 'Sala $idSala';
    }
  }
}
