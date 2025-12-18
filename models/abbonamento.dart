/// Model per Abbonamento
class Abbonamento {
  final int id;
  final int idTipoAbbonamento;
  final String dataInizio;
  final String dataScadenza;
  final double prezzoPagato;
  final String stato;
  final String? note;
  final String? nomeAbbonamento;
  final String? descrizioneAbbonamento;
  final int? durataMesi;
  final int? lezioniIncluse;
  final double? prezzoListino;
  final int? giorniRimanenti;
  
  Abbonamento({
    required this.id,
    required this.idTipoAbbonamento,
    required this.dataInizio,
    required this.dataScadenza,
    required this.prezzoPagato,
    required this.stato,
    this.note,
    this.nomeAbbonamento,
    this.descrizioneAbbonamento,
    this.durataMesi,
    this.lezioniIncluse,
    this.prezzoListino,
    this.giorniRimanenti,
  });
  
  bool get isAttivo => stato == 'attivo';
  bool get isScaduto => stato == 'scaduto';
  bool get isInScadenza => giorniRimanenti != null && giorniRimanenti! <= 30 && giorniRimanenti! > 0;
  
  // JSON parsing
  factory Abbonamento.fromJson(Map<String, dynamic> json) {
    return Abbonamento(
      id: json['id'] is int ? json['id'] : int.parse(json['id']?.toString() ?? '0'),
      idTipoAbbonamento: json['id_tipo_abbonamento'] is int 
          ? json['id_tipo_abbonamento'] 
          : int.parse(json['id_tipo_abbonamento']?.toString() ?? '0'),
      dataInizio: json['data_inizio'] ?? '',
      // L'API può restituire 'data_scadenza' o 'data_fine' a seconda del contesto
      dataScadenza: json['data_scadenza'] ?? json['data_fine'] ?? '',
      prezzoPagato: json['prezzo_pagato'] is double 
          ? json['prezzo_pagato'] 
          : double.parse(json['prezzo_pagato']?.toString() ?? '0'),
      stato: json['stato'] ?? '',
      note: json['note'],
      nomeAbbonamento: json['nome_abbonamento'],
      descrizioneAbbonamento: json['descrizione_abbonamento'],
      durataMesi: json['durata_mesi'],
      lezioniIncluse: json['lezioni_incluse'],
      prezzoListino: json['prezzo_listino'] is double 
          ? json['prezzo_listino'] 
          : (json['prezzo_listino'] != null 
              ? double.parse(json['prezzo_listino'].toString()) 
              : null),
      giorniRimanenti: json['giorni_rimanenti'],
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'id_tipo_abbonamento': idTipoAbbonamento,
      'data_inizio': dataInizio,
      'data_scadenza': dataScadenza,
      'prezzo_pagato': prezzoPagato,
      'stato': stato,
      if (note != null) 'note': note,
      if (nomeAbbonamento != null) 'nome_abbonamento': nomeAbbonamento,
      if (descrizioneAbbonamento != null) 'descrizione_abbonamento': descrizioneAbbonamento,
      if (durataMesi != null) 'durata_mesi': durataMesi,
      if (lezioniIncluse != null) 'lezioni_incluse': lezioniIncluse,
      if (prezzoListino != null) 'prezzo_listino': prezzoListino,
      if (giorniRimanenti != null) 'giorni_rimanenti': giorniRimanenti,
    };
  }
}
