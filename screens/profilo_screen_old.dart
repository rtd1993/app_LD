import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/app_theme.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../models/cliente.dart';
import '../models/abbonamento.dart';
import 'login_screen.dart';

class ProfiloScreen extends StatefulWidget {
  const ProfiloScreen({super.key});

  @override
  State<ProfiloScreen> createState() => _ProfiloScreenState();
}

class _ProfiloScreenState extends State<ProfiloScreen> {
  final _authService = AuthService();
  final _apiService = ApiService();
  
  Cliente? _cliente;
  Abbonamento? _abbonamento;
  Map<String, dynamic>? _accessiSettimanali;
  bool _isLoading = true;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _loadProfilo();
  }

  Future<void> _loadProfilo() async {
    setState(() => _isLoading = true);
    
    try {
      final result = await _apiService.getProfilo();
      if (mounted) {
        setState(() {
          _cliente = result['cliente'];
          _abbonamento = result['abbonamento'];
          _accessiSettimanali = result['accessi_settimanali'];
          
          // DEBUG: Log scadenze
          print('DEBUG Profilo - Certificato scadenza: ${_cliente?.scadenzaCertificatoMedico}');
          print('DEBUG Profilo - Quota associativa scadenza: ${_cliente?.scadenzaQuotaAssociativa}');
          print('DEBUG Profilo - Foto URL: ${_cliente?.foto}');
          
          _isLoading = false;
        });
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

  Future<void> _editEmail() async {
    final controller = TextEditingController(text: _cliente?.email ?? '');
    
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifica Email'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Nuova Email',
            hintText: 'esempio@email.com',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Salva'),
          ),
        ],
      ),
    );
    
    if (result != null && result.isNotEmpty && result != _cliente?.email) {
      setState(() => _isLoading = true);
      try {
        final clienteAggiornato = await _apiService.aggiornaProfilo(email: result);
        setState(() {
          _cliente = clienteAggiornato;
          _isLoading = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Email aggiornata con successo'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        setState(() => _isLoading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Errore: $e'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    }
  }

  Future<void> _editTelefono() async {
    final controller = TextEditingController(text: _cliente?.telefono ?? '');
    
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifica Telefono'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Numero di Telefono',
            hintText: '+39 123 456 7890',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Salva'),
          ),
        ],
      ),
    );
    
    if (result != null && result.isNotEmpty && result != _cliente?.telefono) {
      setState(() => _isLoading = true);
      try {
        final clienteAggiornato = await _apiService.aggiornaProfilo(telefono: result);
        setState(() {
          _cliente = clienteAggiornato;
          _isLoading = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Telefono aggiornato con successo'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        setState(() => _isLoading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Errore: $e'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    }
  }

  Future<void> _pickAndUploadFoto() async {
    // Funzione simulata - Upload foto disabilitato
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Upload foto temporaneamente disabilitato'),
        backgroundColor: Colors.orange,
      ),
    );
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Errore upload: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _pickAndUploadCertificato() async {
    // Selezione data scadenza
    final DateTime? scadenza = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)), // 10 anni
      helpText: 'Seleziona data scadenza certificato',
    );
    
    if (scadenza == null) return;
    
    // Upload certificato temporaneamente disabilitato
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Upload certificato temporaneamente disabilitato'),
        backgroundColor: Colors.orange,
      ),
    );
            content: Text('Errore upload: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Il Mio Profilo'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _cliente == null
              ? _buildErrorWidget()
              : Stack(
                  children: [
                    RefreshIndicator(
                      onRefresh: _loadProfilo,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Column(
                          children: [
                            _buildHeader(),
                            const SizedBox(height: 24),
                            _buildReferralCard(),
                            const SizedBox(height: 16),
                            _buildLoyaltyPoints(),
                            const SizedBox(height: 16),
                            if (_accessiSettimanali != null) ...[
                              _buildPrenotazioniRimanenti(),
                              const SizedBox(height: 16),
                            ],
                            _buildDatiPersonali(),
                            const SizedBox(height: 16),
                            _buildScadenze(),
                            const SizedBox(height: 16),
                            _buildAzioni(),
                            const SizedBox(height: 32),
                          ],
                        ),
                      ),
                    ),
                    if (_isUploading)
                      Container(
                        color: Colors.black54,
                        child: const Center(
                          child: Card(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircularProgressIndicator(),
                                  SizedBox(height: 16),
                                  Text('Caricamento in corso...'),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }

  Widget _buildHeader() {
    final baseUrl = 'https://gestione.liberamentedonna.com/frontend';
    
    // DEBUG: Log foto raw
    print('DEBUG - Foto raw dal server: ${_cliente?.foto}');
    
    // Se la foto è già un URL completo, usala così com'è, altrimenti aggiungi baseUrl
    final fotoUrl = _cliente?.foto != null 
        ? (_cliente!.foto!.startsWith('http') 
            ? _cliente!.foto 
            : '$baseUrl${_cliente!.foto}')
        : null;
    
    print('DEBUG - Foto URL finale: $fotoUrl');
    
    return Container(
      width: double.infinity,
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
      child: Stack(
        children: [
          // Decorazione sfondo
          Positioned(
            top: -50,
            right: -50,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.1),
              ),
            ),
          ),
          Positioned(
            bottom: -30,
            left: -30,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          // Contenuto
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 48, 24, 32),
            child: Column(
              children: [
                Stack(
                  children: [
                    // Cerchio esterno decorativo
                    Container(
                      width: 116,
                      height: 116,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                          width: 3,
                        ),
                      ),
                    ),
                    // Avatar
                    Positioned(
                      left: 8,
                      top: 8,
                      child: CircleAvatar(
                        radius: 50,
                        backgroundColor: Colors.white,
                        child: fotoUrl != null
                            ? ClipOval(
                                child: Image.network(
                                  fotoUrl,
                                  width: 100,
                                  height: 100,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => 
                                    Icon(Icons.person, size: 50, color: AppTheme.primaryPink),
                                ),
                              )
                            : Icon(Icons.person, size: 50, color: AppTheme.primaryPink),
                      ),
                    ),
                    // Pulsante camera
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _pickAndUploadFoto,
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              child: Icon(Icons.camera_alt, size: 22, color: AppTheme.primaryPink),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  _cliente?.nomeCompleto ?? 'Nome non disponibile',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(
                        offset: Offset(0, 2),
                        blurRadius: 4,
                        color: Colors.black26,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.email, size: 16, color: Colors.white.withValues(alpha: 0.9)),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          _cliente?.email ?? '',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.95),
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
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
    );
  }

  Widget _buildReferralCard() {
    final referralCode = _cliente?.referralCode;
    
    if (referralCode == null || referralCode.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppTheme.primaryPink,
                AppTheme.primaryPink.withValues(alpha: 0.7),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.card_giftcard, color: Colors.white, size: 24),
                  SizedBox(width: 12),
                  Text(
                    'Invita Amici',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Condividi il tuo codice referral e guadagna punti!',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Il tuo codice',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            referralCode,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryPink,
                              letterSpacing: 2,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        // Copy to clipboard
                        // Clipboard.setData(ClipboardData(text: referralCode));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Codice copiato!'),
                            backgroundColor: Colors.green,
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy, size: 28),
                      color: AppTheme.primaryPink,
                      style: IconButton.styleFrom(
                        backgroundColor: AppTheme.primaryPink.withValues(alpha: 0.1),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoyaltyPoints() {
    final punti = _cliente?.puntiFedelta ?? 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.stars,
                  color: Colors.amber,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Punti Fedeltà',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$punti punti',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.trending_up,
                color: AppTheme.primaryPink,
                size: 28,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrenotazioniRimanenti() {
    if (_accessiSettimanali == null) return const SizedBox.shrink();

    final sala1 = _accessiSettimanali!['sala1'] as Map<String, dynamic>?;
    final sala2 = _accessiSettimanali!['sala2'] as Map<String, dynamic>?;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryPink.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.event_available, color: AppTheme.primaryPink, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Prenotazioni Settimanali',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              
              // 🏋️ Sala Corsi
              if (sala1 != null) ...[
                _buildSalaRow(
                  '🏋️ Sala Corsi',
                  sala1['utilizzati'] as int? ?? 0,
                  sala1['limite'],
                  sala1['rimanenti'],
                  Colors.blue,
                ),
                const SizedBox(height: 16),
              ],
              
              // 🧘 Sala Pesi
              if (sala2 != null) ...[
                _buildSalaRow(
                  '🧘 Sala Pesi',
                  sala2['utilizzati'] as int? ?? 0,
                  sala2['limite'],
                  sala2['rimanenti'],
                  Colors.purple,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSalaRow(String nomeSala, int utilizzati, dynamic limite, dynamic rimanenti, Color color) {
    final isIllimitato = limite == 'illimitato';
    final limiteInt = isIllimitato ? 0 : (limite as int? ?? 0);
    final rimanentiInt = isIllimitato ? 0 : (rimanenti as int? ?? 0);
    
    // Calcola la percentuale per la progress bar
    double percentuale = 0;
    if (!isIllimitato && limiteInt > 0) {
      percentuale = utilizzati / limiteInt;
      percentuale = percentuale.clamp(0.0, 1.0);
    }

    // Determina il colore in base alla percentuale
    Color progressColor;
    if (isIllimitato) {
      progressColor = Colors.green;
    } else if (rimanentiInt == 0) {
      progressColor = Colors.red;
    } else if (rimanentiInt <= 1) {
      progressColor = Colors.orange;
    } else {
      progressColor = Colors.green;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(Icons.meeting_room, color: color, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        nomeSala,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: progressColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: progressColor.withValues(alpha: 0.3)),
                ),
                child: Text(
                  isIllimitato ? 'Illimitato' : '$rimanentiInt rimanenti',
                  style: TextStyle(
                    color: progressColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Utilizzati',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$utilizzati',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Limite',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isIllimitato ? '∞' : '$limiteInt',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!isIllimitato) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: percentuale,
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDatiPersonali() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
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
                    child: Icon(Icons.person, color: AppTheme.primaryPink, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Dati Personali',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildEditableInfoRow(
                Icons.email,
                'Email',
                _cliente?.email,
                onEdit: _editEmail,
              ),
              const Divider(height: 32),
              _buildEditableInfoRow(
                Icons.phone,
                'Telefono',
                _cliente?.telefono,
                onEdit: _editTelefono,
              ),
              const Divider(height: 32),
              _buildInfoRow(Icons.person_outline, 'Username', _cliente?.username),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEditableInfoRow(
    IconData icon,
    String label,
    String? value,
    {required VoidCallback onEdit}
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryPink, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value ?? 'Non disponibile',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.edit, color: AppTheme.primaryPink, size: 20),
            onPressed: onEdit,
            tooltip: 'Modifica $label',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryPink, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value ?? 'Non disponibile',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScadenze() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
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
                    child: Icon(Icons.calendar_today, color: AppTheme.primaryPink, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Scadenze',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              
              // Scadenza Abbonamento
              _buildScadenzaRow(
                'Abbonamento',
                _abbonamento?.dataScadenza,
                Icons.card_membership,
              ),
              const Divider(height: 24),
              
              // Scadenza Quota Associativa
              _buildScadenzaRow(
                'Quota Associativa',
                _cliente?.scadenzaQuotaAssociativa,
                Icons.payment,
              ),
              const Divider(height: 24),
              
              // Scadenza Certificato Medico
              _buildScadenzaRow(
                'Certificato Medico',
                _cliente?.scadenzaCertificatoMedico,
                Icons.medical_services,
              ),
              
              // Upload Certificato Button
              const SizedBox(height: 20),
              Center(
                child: ElevatedButton.icon(
                  onPressed: _pickAndUploadCertificato,
                  icon: const Icon(Icons.upload_file),
                  label: Text(_cliente?.certificatoMedicoPath != null
                      ? 'Aggiorna Certificato'
                      : 'Carica Certificato'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryPink,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScadenzaRow(String label, String? dataScadenza, IconData icon) {
    Color statusColor;
    String displayText;
    String statusText;
    IconData statusIcon;
    
    if (dataScadenza == null || dataScadenza.isEmpty) {
      statusColor = Colors.grey;
      displayText = 'Non disponibile';
      statusText = 'N/A';
      statusIcon = Icons.info_outline;
    } else {
      final scadenza = DateTime.tryParse(dataScadenza);
      if (scadenza == null) {
        statusColor = Colors.grey;
        displayText = 'Data non valida';
        statusText = 'Errore';
        statusIcon = Icons.error_outline;
      } else {
        final oggi = DateTime.now();
        final differenza = scadenza.difference(oggi).inDays;
        
        displayText = DateFormat('dd/MM/yyyy').format(scadenza);
        
        if (differenza < 0) {
          statusColor = Colors.red;
          statusText = 'SCADUTO';
          statusIcon = Icons.error;
        } else if (differenza <= 14) {
          statusColor = Colors.orange;
          statusText = '$differenza giorni rimanenti';
          statusIcon = Icons.warning;
        } else {
          statusColor = Colors.green;
          statusText = '$differenza giorni';
          statusIcon = Icons.check_circle;
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: AppTheme.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  const SizedBox(width: 32), // Indent to align with icon
                  Expanded(
                    child: Text(
                      displayText,
                      style: TextStyle(
                        fontSize: 15,
                        color: AppTheme.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: statusColor.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(statusIcon, size: 14, color: statusColor),
                  const SizedBox(width: 6),
                  Text(
                    statusText,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAzioni() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Card(
            child: ListTile(
              leading: Icon(Icons.lock, color: AppTheme.primaryPink),
              title: const Text('Cambia Password'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _mostraCambioPassword,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _mostraDialogLogout,
            ),
          ),
        ],
      ),
    );
  }

  void _mostraCambioPassword() {
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool obscureOld = true;
    bool obscureNew = true;
    bool obscureConfirm = true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Cambia Password'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: oldPasswordController,
                  obscureText: obscureOld,
                  decoration: InputDecoration(
                    labelText: 'Password Attuale',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(obscureOld ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => obscureOld = !obscureOld),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('🔑 Password Dimenticata'),
                          content: const Text(
                            'Se non ricordi la tua password, contatta la reception della palestra.\n\n'
                            'Un operatore potrà resettare la tua password a quella di default.\n\n'
                            '📞 Contatta la palestra per assistenza.'
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('OK'),
                            ),
                          ],
                        ),
                      );
                    },
                    child: const Text(
                      'Password dimenticata?',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: newPasswordController,
                  obscureText: obscureNew,
                  decoration: InputDecoration(
                    labelText: 'Nuova Password',
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(obscureNew ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => obscureNew = !obscureNew),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: confirmPasswordController,
                  obscureText: obscureConfirm,
                  decoration: InputDecoration(
                    labelText: 'Conferma Nuova Password',
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(obscureConfirm ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => obscureConfirm = !obscureConfirm),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annulla'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (newPasswordController.text != confirmPasswordController.text) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Le password non corrispondono'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
                
                if (newPasswordController.text.length < 6) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('La password deve essere di almeno 6 caratteri'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                // Salva il BuildContext dello scaffold PRIMA di chiudere il dialog
                final scaffoldMessenger = ScaffoldMessenger.of(context);
                final navigator = Navigator.of(context);
                
                // Chiudi il dialog
                navigator.pop();
                
                try {
                  await _apiService.cambiaPassword(
                    oldPasswordController.text,
                    newPasswordController.text,
                  );
                  
                  // Usa il messenger salvato invece di context
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(
                      content: Text('✅ Password cambiata con successo'),
                      backgroundColor: Colors.green,
                      duration: Duration(seconds: 3),
                    ),
                  );
                } catch (e) {
                  // Usa il messenger salvato invece di context
                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Text('❌ Errore: $e'),
                      backgroundColor: Colors.red,
                      duration: Duration(seconds: 4),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryPink,
                foregroundColor: Colors.white,
              ),
              child: const Text('Cambia'),
            ),
          ],
        ),
      ),
    );
  }

  void _mostraDialogLogout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Conferma Logout'),
        content: const Text('Sei sicuro di voler uscire?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _authService.logout();
              if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Esci'),
          ),
        ],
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
            const Text(
              'Impossibile caricare il profilo',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadProfilo,
              child: const Text('Riprova'),
            ),
          ],
        ),
      ),
    );
  }
}
