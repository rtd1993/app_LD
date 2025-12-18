import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../config/app_theme.dart';
import '../services/api_service.dart';

/// Modal scrollabile a schermo intero per il dettaglio corso
class DettaglioCorsoModal extends StatefulWidget {
  final int idCorso;

  const DettaglioCorsoModal({
    super.key,
    required this.idCorso,
  });

  @override
  State<DettaglioCorsoModal> createState() => _DettaglioCorsoModalState();
}

class _DettaglioCorsoModalState extends State<DettaglioCorsoModal> {
  final _apiService = ApiService();
  
  Map<String, dynamic>? _corso;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadDettaglioCorso();
  }

  Future<void> _loadDettaglioCorso() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _apiService.getDettaglioCorso(widget.idCorso);
      
      if (mounted) {
        if (result != null) {
          setState(() {
            _corso = result;
            _isLoading = false;
          });
        } else {
          setState(() {
            _errorMessage = 'Corso non trovato';
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Errore caricamento: $e';
          _isLoading = false;
        });
      }
    }
  }

  Color _getCategoriaColor(String? categoria) {
    if (categoria == null) return AppTheme.primaryPink;
    
    switch (categoria.toLowerCase()) {
      case 'yoga':
        return Colors.purple.shade400;
      case 'pilates':
        return Colors.teal.shade400;
      case 'fitness':
        return Colors.orange.shade400;
      case 'danza':
        return Colors.pink.shade400;
      case 'tonificazione':
        return Colors.red.shade400;
      default:
        return AppTheme.primaryPink;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage!,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Chiudi'),
                      ),
                    ],
                  ),
                )
              : _buildDettaglio(),
    );
  }

  Widget _buildDettaglio() {
    final locandina = _corso!['locandina'];
    final nomeCorso = _corso!['nome_corso'] ?? 'Corso';
    final descrizione = _corso!['descrizione'] ?? 'Nessuna descrizione disponibile';
    final durataFormattata = _corso!['durata_formattata'] ?? '';
    final maxPartecipanti = _corso!['max_partecipanti']?.toString() ?? 'N/A';

    final categoriaColor = AppTheme.primaryPink;

    return CustomScrollView(
      slivers: [
        // App Bar con immagine hero
        SliverAppBar(
          expandedHeight: 300,
          pinned: true,
          backgroundColor: categoriaColor,
          leading: IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close,
                color: Colors.white,
              ),
            ),
            onPressed: () => Navigator.pop(context),
          ),
          flexibleSpace: FlexibleSpaceBar(
            background: locandina != null && locandina.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: locandina,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: categoriaColor.withOpacity(0.2),
                      child: const Center(
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: categoriaColor.withOpacity(0.2),
                      child: const Icon(
                        Icons.fitness_center,
                        size: 80,
                        color: Colors.white,
                      ),
                    ),
                  )
                : Container(
                    color: categoriaColor.withOpacity(0.3),
                    child: const Center(
                      child: Icon(
                        Icons.fitness_center,
                        size: 100,
                        color: Colors.white,
                      ),
                    ),
                  ),
          ),
        ),

        // Contenuto scrollabile
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Nome corso
                Text(
                  nomeCorso,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 24),

                // Info rapide
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoCard(
                        icon: Icons.access_time,
                        label: 'Durata',
                        value: durataFormattata,
                        color: categoriaColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildInfoCard(
                        icon: Icons.people,
                        label: 'Max Partecipanti',
                        value: maxPartecipanti,
                        color: categoriaColor,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // Divider
                Divider(color: Colors.grey.shade300),
                const SizedBox(height: 24),

                // Descrizione
                const Text(
                  'Descrizione',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  descrizione,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.6,
                    color: Colors.black87,
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    bool isFullWidth = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: color,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: isFullWidth ? 16 : 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
