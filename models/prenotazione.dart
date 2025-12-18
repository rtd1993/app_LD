import 'package:intl/intl.dart';

/// Model per Prenotazione (da API prenotazioni/lista.php)
class Prenotazione {
  final int id;
  final int idCliente;
  final int idPalinsesto;
  final String dataLezione;  // YYYY-MM-DD format from API
  final String stato;  // confermata, in_attesa, annullata
  final int? listaAttesa;  // posizione in lista attesa (0 se confermata)
  final String? nomeCorso;
  final String? descrizione;
  final String? orarioInizio;
  final String? orarioFine;
  final int? durataMinuti;
  final int? maxPartecipanti;
  final int? postiDisponibili;
  final bool puoCancellare;
  final bool dataPassata;
  final String? locandina;  // URL foto corso
  
  Prenotazione({
    required this.id,
    required this.idCliente,
    required this.idPalinsesto,
    required this.dataLezione,
    required this.stato,
    this.listaAttesa,
    this.nomeCorso,
    this.descrizione,
    this.orarioInizio,
    this.orarioFine,
    this.durataMinuti,
    this.maxPartecipanti,
    this.postiDisponibili,
    required this.puoCancellare,
    required this.dataPassata,
    this.locandina,
  });
  
  // Computed properties
  bool get isConfermata => stato == 'confermata';
  bool get isInAttesa => stato == 'in_attesa';
  bool get isAnnullata => stato == 'annullata';
  
  String get orarioCompleto => 
    orarioInizio != null && orarioFine != null
        ? '$orarioInizio - $orarioFine'
        : 'Orario non disponibile';
  
  String get dataFormattata {
    final data = DateTime.tryParse(dataLezione);
    if (data == null) return 'Data non valida';
    return DateFormat('dd/MM/yyyy').format(data);
  }
  
  factory Prenotazione.fromJson(Map<String, dynamic> json) {
    // Helper per rimuovere i secondi dagli orari (HH:mm:ss -> HH:mm)
    String? formatOrario(String? orario) {
      if (orario == null) return null;
      if (orario.length >= 5) return orario.substring(0, 5);
      return orario;
    }
    
    // L'API usa 'data' invece di 'data_lezione' e 'ora_inizio'/'ora_fine' invece di 'orario_inizio'/'orario_fine'
    return Prenotazione(
      id: json['id'] as int,
      idCliente: json['id_cliente'] as int,
      idPalinsesto: json['id_palinsesto'] as int,
      dataLezione: (json['data_lezione'] ?? json['data']) as String,
      stato: json['stato'] as String,
      listaAttesa: json['lista_attesa'] as int?,
      nomeCorso: json['nome_corso'] as String?,
      descrizione: json['descrizione'] as String?,
      orarioInizio: formatOrario((json['orario_inizio'] ?? json['ora_inizio']) as String?),
      orarioFine: formatOrario((json['orario_fine'] ?? json['ora_fine']) as String?),
      durataMinuti: json['durata_minuti'] as int?,
      maxPartecipanti: json['max_partecipanti'] as int?,
      postiDisponibili: json['posti_disponibili'] as int?,
      puoCancellare: json['puo_cancellare'] == 1 || json['puo_cancellare'] == true || false,
      dataPassata: json['data_passata'] == 1 || json['data_passata'] == true || false,
      locandina: json['locandina'] as String?,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'id_cliente': idCliente,
      'id_palinsesto': idPalinsesto,
      'data_lezione': dataLezione,
      'stato': stato,
      if (listaAttesa != null) 'lista_attesa': listaAttesa,
      if (nomeCorso != null) 'nome_corso': nomeCorso,
      if (descrizione != null) 'descrizione': descrizione,
      if (orarioInizio != null) 'orario_inizio': orarioInizio,
      if (orarioFine != null) 'orario_fine': orarioFine,
      if (durataMinuti != null) 'durata_minuti': durataMinuti,
      if (maxPartecipanti != null) 'max_partecipanti': maxPartecipanti,
      if (postiDisponibili != null) 'posti_disponibili': postiDisponibili,
      'puo_cancellare': puoCancellare,
      'data_passata': dataPassata,
    };
  }
}
