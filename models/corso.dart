/// Model per Corso
class Corso {
  final int id;
  final String nomeCorso;
  final String? descrizione;
  final int durataMinuti;
  final int postiDisponibili;
  final bool attivo;
  
  Corso({
    required this.id,
    required this.nomeCorso,
    this.descrizione,
    required this.durataMinuti,
    required this.postiDisponibili,
    required this.attivo,
  });
  
  String get durataFormattata {
    final ore = durataMinuti ~/ 60;
    final minuti = durataMinuti % 60;
    if (ore > 0 && minuti > 0) return '${ore}h ${minuti}min';
    if (ore > 0) return '${ore}h';
    return '${minuti}min';
  }
  
  factory Corso.fromJson(Map<String, dynamic> json) {
    return Corso(
      id: int.parse(json['id_corso'].toString()),
      nomeCorso: json['nome_corso'] ?? '',
      descrizione: json['descrizione'],
      durataMinuti: int.parse(json['durata_minuti'].toString()),
      postiDisponibili: int.parse(json['posti_disponibili'].toString()),
      attivo: json['attivo'] == 1 || json['attivo'] == true || json['attivo'] == '1',
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id_corso': id,
      'nome_corso': nomeCorso,
      'descrizione': descrizione,
      'durata_minuti': durataMinuti,
      'posti_disponibili': postiDisponibili,
      'attivo': attivo ? 1 : 0,
    };
  }
}

/// Model per Palinsesto (slot orario di un corso)
class Palinsesto {
  final int id;
  final int idCorso;
  final String giornoSettimana;
  final String orarioInizio;
  final String orarioFine;
  final Corso? corso;
  final int? postiOccupati;
  final int? postiDisponibili;
  
  Palinsesto({
    required this.id,
    required this.idCorso,
    required this.giornoSettimana,
    required this.orarioInizio,
    required this.orarioFine,
    this.corso,
    this.postiOccupati,
    this.postiDisponibili,
  });
  
  String get giornoItaliano {
    const giorni = {
      'Monday': 'Lunedì',
      'Tuesday': 'Martedì',
      'Wednesday': 'Mercoledì',
      'Thursday': 'Giovedì',
      'Friday': 'Venerdì',
      'Saturday': 'Sabato',
      'Sunday': 'Domenica',
    };
    return giorni[giornoSettimana] ?? giornoSettimana;
  }
  
  bool get haPostiDisponibili {
    if (postiDisponibili == null) return true;
    return postiDisponibili! > 0;
  }
  
  String get orarioCompleto => '$orarioInizio - $orarioFine';
  
  factory Palinsesto.fromJson(Map<String, dynamic> json) {
    return Palinsesto(
      id: int.parse(json['id_palinsesto'].toString()),
      idCorso: int.parse(json['id_corso'].toString()),
      giornoSettimana: json['giorno_settimana'] ?? '',
      orarioInizio: json['orario_inizio'] ?? '',
      orarioFine: json['orario_fine'] ?? '',
      corso: json['corso'] != null ? Corso.fromJson(json['corso']) : null,
      postiOccupati: json['posti_occupati'] != null 
          ? int.parse(json['posti_occupati'].toString()) 
          : null,
      postiDisponibili: json['posti_disponibili'] != null
          ? int.parse(json['posti_disponibili'].toString())
          : null,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id_palinsesto': id,
      'id_corso': idCorso,
      'giorno_settimana': giornoSettimana,
      'orario_inizio': orarioInizio,
      'orario_fine': orarioFine,
      if (corso != null) 'corso': corso!.toJson(),
      if (postiOccupati != null) 'posti_occupati': postiOccupati,
      if (postiDisponibili != null) 'posti_disponibili': postiDisponibili,
    };
  }
}
