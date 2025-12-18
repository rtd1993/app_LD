/// Modello per notifica fissata nella dashboard
class NotificaFissata {
  final int id;
  final String titolo;
  final String messaggio;
  final String dataInizioPinFormatted;
  final String dataFinePinFormatted;
  final int giorniRimanenti;
  final int oreRimanenti;
  final String scadenzaTesto;

  NotificaFissata({
    required this.id,
    required this.titolo,
    required this.messaggio,
    required this.dataInizioPinFormatted,
    required this.dataFinePinFormatted,
    required this.giorniRimanenti,
    required this.oreRimanenti,
    required this.scadenzaTesto,
  });

  factory NotificaFissata.fromJson(Map<String, dynamic> json) {
    return NotificaFissata(
      id: int.parse(json['id'].toString()),
      titolo: json['titolo'] ?? '',
      messaggio: json['messaggio'] ?? '',
      dataInizioPinFormatted: json['data_inizio_pin_formatted'] ?? '',
      dataFinePinFormatted: json['data_fine_pin_formatted'] ?? '',
      giorniRimanenti: int.parse(json['giorni_rimanenti']?.toString() ?? '0'),
      oreRimanenti: int.parse(json['ore_rimanenti']?.toString() ?? '0'),
      scadenzaTesto: json['scadenza_testo'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'titolo': titolo,
      'messaggio': messaggio,
      'data_inizio_pin_formatted': dataInizioPinFormatted,
      'data_fine_pin_formatted': dataFinePinFormatted,
      'giorni_rimanenti': giorniRimanenti,
      'ore_rimanenti': oreRimanenti,
      'scadenza_testo': scadenzaTesto,
    };
  }
}
