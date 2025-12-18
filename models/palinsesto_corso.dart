class PalinsestoCorso {
  final int id;
  final int idCorso;
  final int idSala;
  final DateTime data;
  final String orarioInizio;
  final String orarioFine;
  final DateTime? prenotazioniApertura;
  final DateTime? prenotazioniChiusura;
  final int? tempoLimiteAnnullamento;
  final int prenotabileDa;
  final DateTime dataAperturaPrenotazioni;
  final DateTime dataChiusuraPrenotazioni;
  final bool isPrenotabileOra;
  final bool prenotazioniNonAncoraAperte;
  final bool prenotazioniGiaChiuse;
  final bool sospeso;
  final String nomeCorso;
  final String? descrizione;
  final int durata;
  final String tipoDurata;
  final int durataMinuti;
  final int maxPartecipanti;
  final String? locandina;
  final int prenotazioniConfermate;
  final int prenotazioniListaAttesa;
  final int postiDisponibili;
  final bool prenotazioniAperte;
  final bool dataPassata;
  final bool prenotato;
  final bool puoPrenotare;
  final bool puoCancellare;
  final int? idPrenotazioneCliente;
  final String? statoPrenotazioneCliente;
  final int? posizioneListaAttesaCliente;

  PalinsestoCorso({
    required this.id,
    required this.idCorso,
    required this.idSala,
    required this.data,
    required this.orarioInizio,
    required this.orarioFine,
    this.prenotazioniApertura,
    this.prenotazioniChiusura,
    this.tempoLimiteAnnullamento,
    required this.prenotabileDa,
    required this.dataAperturaPrenotazioni,
    required this.dataChiusuraPrenotazioni,
    required this.isPrenotabileOra,
    required this.prenotazioniNonAncoraAperte,
    required this.prenotazioniGiaChiuse,
    required this.sospeso,
    required this.nomeCorso,
    this.descrizione,
    required this.durata,
    required this.tipoDurata,
    required this.durataMinuti,
    required this.maxPartecipanti,
    this.locandina,
    required this.prenotazioniConfermate,
    required this.prenotazioniListaAttesa,
    required this.postiDisponibili,
    required this.prenotazioniAperte,
    required this.dataPassata,
    required this.prenotato,
    required this.puoPrenotare,
    required this.puoCancellare,
    this.idPrenotazioneCliente,
    this.statoPrenotazioneCliente,
    this.posizioneListaAttesaCliente,
  });

  factory PalinsestoCorso.fromJson(Map<String, dynamic> json) {
    // Helper per rimuovere i secondi dagli orari (HH:mm:ss -> HH:mm)
    String formatOrario(String? orario) {
      if (orario == null) return '';
      if (orario.length >= 5) return orario.substring(0, 5);
      return orario;
    }
    
    return PalinsestoCorso(
      id: json['id'],
      idCorso: json['id_corso'],
      idSala: json['id_sala'],
      data: DateTime.parse(json['data']),
      orarioInizio: formatOrario(json['ora_inizio']),
      orarioFine: formatOrario(json['ora_fine']),
      prenotazioniApertura: json['prenotazioni_apertura'] != null 
          ? DateTime.parse(json['prenotazioni_apertura']) 
          : null,
      prenotazioniChiusura: json['prenotazioni_chiusura'] != null 
          ? DateTime.parse(json['prenotazioni_chiusura']) 
          : null,
      tempoLimiteAnnullamento: json['tempo_limite_annullamento'],
      prenotabileDa: json['prenotabile_da'] ?? 24,
      dataAperturaPrenotazioni: DateTime.parse(json['data_apertura_prenotazioni']),
      dataChiusuraPrenotazioni: DateTime.parse(json['data_chiusura_prenotazioni']),
      isPrenotabileOra: json['is_prenotabile_ora'] == true || json['is_prenotabile_ora'] == 1,
      prenotazioniNonAncoraAperte: json['prenotazioni_non_ancora_aperte'] == true || json['prenotazioni_non_ancora_aperte'] == 1,
      prenotazioniGiaChiuse: json['prenotazioni_gia_chiuse'] == true || json['prenotazioni_gia_chiuse'] == 1,
      sospeso: json['sospeso'] == true || json['sospeso'] == 1,
      nomeCorso: json['nome_corso'],
      descrizione: json['descrizione'],
      durata: json['durata'],
      tipoDurata: json['tipo_durata'],
      durataMinuti: json['durata_minuti'] ?? json['durataMinuti'],
      maxPartecipanti: json['max_partecipanti'],
      locandina: json['locandina'],
      prenotazioniConfermate: json['prenotazioni_confermate'],
      prenotazioniListaAttesa: json['prenotazioni_lista_attesa'],
      postiDisponibili: json['posti_disponibili'],
      prenotazioniAperte: json['prenotazioni_aperte'] == true || json['prenotazioni_aperte'] == 1,
      dataPassata: json['data_passata'] == true || json['data_passata'] == 1,
      prenotato: json['prenotato'] == true || json['prenotato'] == 1,
      puoPrenotare: json['puo_prenotare'] == true || json['puo_prenotare'] == 1,
      puoCancellare: json['puo_cancellare'] == true || json['puo_cancellare'] == 1,
      idPrenotazioneCliente: json['id_prenotazione_cliente'],
      statoPrenotazioneCliente: json['stato_prenotazione_cliente'],
      posizioneListaAttesaCliente: json['posizione_lista_attesa_cliente'],
    );
  }

  String get orarioCompleto => '$orarioInizio - $orarioFine';
  
  String get postiInfo => '$postiDisponibili / $maxPartecipanti disponibili';
  
  bool get isSoldOut => postiDisponibili == 0;
  
  String get statusBadge {
    if (prenotato && statoPrenotazioneCliente == 'confermata') {
      return 'Prenotato';
    } else if (prenotato && statoPrenotazioneCliente == 'in_attesa') {
      return 'Lista Attesa #$posizioneListaAttesaCliente';
    } else if (!isPrenotabileOra) {
      // Usa i flag calcolati dal backend (con orario server Italia)
      if (prenotazioniNonAncoraAperte) {
        // Prenotazioni non ancora aperte
        return 'Prenotabile da ${_formatDataOra(dataAperturaPrenotazioni)}';
      } else if (prenotazioniGiaChiuse) {
        // Prenotazioni già chiuse
        return 'Prenotazioni Chiuse';
      } else {
        // Fallback (non dovrebbe mai accadere)
        return 'Non Prenotabile';
      }
    } else if (isSoldOut) {
      return 'Sold Out';
    } else if (postiDisponibili <= 3) {
      return 'Ultimi Posti';
    }
    return '';
  }
  
  String _formatDataOra(DateTime dt) {
    final giorni = ['Dom', 'Lun', 'Mar', 'Mer', 'Gio', 'Ven', 'Sab'];
    final giorno = giorni[dt.weekday % 7];
    final ora = dt.hour.toString().padLeft(2, '0');
    final minuti = dt.minute.toString().padLeft(2, '0');
    final giornoDel = dt.day.toString().padLeft(2, '0');
    final mese = dt.month.toString().padLeft(2, '0');
    return '$ora:$minuti $giornoDel/$mese';
  }
}
