import 'package:flutter/material.dart';
import '../models/notifica_fissata.dart';

/// Widget per visualizzare una notifica fissata nella dashboard
class NotificaFissataWidget extends StatelessWidget {
  final NotificaFissata notifica;

  const NotificaFissataWidget({
    super.key,
    required this.notifica,
  });

  Color _getColoreBordo() {
    // Colore basato sui giorni rimanenti
    if (notifica.giorniRimanenti <= 1) {
      return Colors.red.shade700; // Scade oggi o domani
    } else if (notifica.giorniRimanenti <= 3) {
      return Colors.orange.shade700; // Scade tra 2-3 giorni
    } else {
      return Colors.amber.shade700; // Più di 3 giorni
    }
  }

  Color _getColoreSfondo() {
    if (notifica.giorniRimanenti <= 1) {
      return Colors.red.shade50;
    } else if (notifica.giorniRimanenti <= 3) {
      return Colors.orange.shade50;
    } else {
      return Colors.amber.shade50;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _getColoreSfondo(),
        border: Border.all(
          color: _getColoreBordo(),
          width: 2,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: _getColoreBordo().withOpacity(0.2),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header con pin icon e scadenza
            Row(
              children: [
                Icon(
                  Icons.push_pin,
                  color: _getColoreBordo(),
                  size: 24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    notifica.titolo,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _getColoreBordo(),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _getColoreBordo(),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    notifica.scadenzaTesto,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Messaggio
            Text(
              notifica.messaggio,
              style: const TextStyle(
                fontSize: 15,
                height: 1.4,
                color: Colors.black87,
              ),
            ),
            
            const SizedBox(height: 12),
            
            // Footer con date
            Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 14,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Dal ${notifica.dataInizioPinFormatted} al ${notifica.dataFinePinFormatted}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
