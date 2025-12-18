import 'abbonamento.dart';
import 'notifica.dart';

/// Model per Avviso scadenza
class Avviso {
  final String tipo;
  final String titolo;
  final String messaggio;
  final String priorita;
  final int? giorniRimanenti;
  final int? lezioniRimanenti;
  final DateTime? dataScadenza;
  
  Avviso({
    required this.tipo,
    required this.titolo,
    required this.messaggio,
    required this.priorita,
    this.giorniRimanenti,
    this.lezioniRimanenti,
    this.dataScadenza,
  });
  
  bool get isScaduto => giorniRimanenti != null && giorniRimanenti! < 0;
  bool get isPrioritaAlta => priorita == 'alta';
  
  factory Avviso.fromJson(Map<String, dynamic> json) {
    return Avviso(
      tipo: json['tipo']?.toString() ?? '',
      titolo: json['titolo']?.toString() ?? '',
      messaggio: json['messaggio']?.toString() ?? '',
      priorita: json['priorita']?.toString() ?? 'bassa',
      giorniRimanenti: json['giorni_rimanenti'] != null 
          ? int.tryParse(json['giorni_rimanenti'].toString())
          : null,
      lezioniRimanenti: json['lezioni_rimanenti'] != null
          ? int.tryParse(json['lezioni_rimanenti'].toString())
          : null,
      dataScadenza: json['data_scadenza'] != null
          ? DateTime.tryParse(json['data_scadenza'].toString())
          : null,
    );
  }
}

/// Model per Lezione Today
class LezioneOggi {
  final int id;
  final int idPalinsesto;
  final DateTime dataLezione;
  final String stato;
  final String orarioInizio;
  final String orarioFine;
  final String giornoSettimana;
  final String nomeCorso;
  final String? descrizione;
  final int durataMinuti;
  
  LezioneOggi({
    required this.id,
    required this.idPalinsesto,
    required this.dataLezione,
    required this.stato,
    required this.orarioInizio,
    required this.orarioFine,
    required this.giornoSettimana,
    required this.nomeCorso,
    this.descrizione,
    required this.durataMinuti,
  });
  
  String get orarioCompleto {
    // Formattiamo gli orari rimuovendo i secondi
    String formatOrario(String orario) {
      if (orario.contains(':')) {
        final parts = orario.split(':');
        if (parts.length >= 2) {
          return '${parts[0]}:${parts[1]}';
        }
      }
      return orario;
    }
    
    return '${formatOrario(orarioInizio)} - ${formatOrario(orarioFine)}';
  }
  
  bool get isCompletata => stato == 'completata';
  
  factory LezioneOggi.fromJson(Map<String, dynamic> json) {
    return LezioneOggi(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      idPalinsesto: json['id_palinsesto'] is int 
          ? json['id_palinsesto'] 
          : int.tryParse(json['id_palinsesto']?.toString() ?? '0') ?? 0,
      dataLezione: json['data_lezione'] != null
          ? DateTime.tryParse(json['data_lezione'].toString()) ?? DateTime.now()
          : DateTime.now(),
      stato: json['stato']?.toString() ?? '',
      orarioInizio: json['orario_inizio']?.toString() ?? '',
      orarioFine: json['orario_fine']?.toString() ?? '',
      giornoSettimana: json['giorno_settimana']?.toString() ?? '',
      nomeCorso: json['nome_corso']?.toString() ?? '',
      descrizione: json['descrizione']?.toString(),
      durataMinuti: json['durata_minuti'] is int
          ? json['durata_minuti']
          : int.tryParse(json['durata_minuti']?.toString() ?? '0') ?? 0,
    );
  }
}

/// Model aggregato per Dashboard Home
class DashboardHome {
  final Notifica? ultimaNotifica;
  final List<Avviso> avvisi;
  final Abbonamento? abbonamento;
  final List<LezioneOggi> lezioniOggi;
  final List<LezioneOggi> listaAttesa;
  
  DashboardHome({
    this.ultimaNotifica,
    required this.avvisi,
    this.abbonamento,
    required this.lezioniOggi,
    required this.listaAttesa,
  });
  
  bool get hasAvvisi => avvisi.isNotEmpty;
  bool get hasLezioniOggi => lezioniOggi.isNotEmpty;
  bool get hasListaAttesa => listaAttesa.isNotEmpty;
  bool get hasAvvisiAlta => avvisi.any((a) => a.isPrioritaAlta);
  
  factory DashboardHome.fromJson(Map<String, dynamic> json) {
    return DashboardHome(
      ultimaNotifica: json['ultima_notifica'] != null && json['ultima_notifica'] is Map
          ? Notifica.fromJson(json['ultima_notifica'])
          : null,
      avvisi: (json['avvisi'] as List<dynamic>?)
              ?.map((a) => Avviso.fromJson(a))
              .toList() ??
          [],
      abbonamento: json['abbonamento'] != null && json['abbonamento'] is Map
          ? Abbonamento.fromJson(json['abbonamento'])
          : null,
      lezioniOggi: (json['lezioni_oggi'] as List<dynamic>?)
              ?.map((l) => LezioneOggi.fromJson(l))
              .toList() ??
          [],
      listaAttesa: (json['lista_attesa'] as List<dynamic>?)
              ?.map((l) => LezioneOggi.fromJson(l))
              .toList() ??
          [],
    );
  }
}
