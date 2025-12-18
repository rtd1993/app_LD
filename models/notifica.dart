/// Model per Notifica
class Notifica {
  final int id;
  final String tipo;
  final String titolo;
  final String messaggio;
  final String priorita;
  final int? idRiferimento;
  final String? tipoRiferimento;
  final DateTime dataCreazione;
  final bool letta;
  final DateTime? dataLettura;
  final String statoLettura; // 'letta', 'nuova', 'non_letta'
  final Map<String, dynamic>? datiExtra;

  Notifica({
    required this.id,
    required this.tipo,
    required this.titolo,
    required this.messaggio,
    required this.priorita,
    this.idRiferimento,
    this.tipoRiferimento,
    required this.dataCreazione,
    required this.letta,
    this.dataLettura,
    required this.statoLettura,
    this.datiExtra,
  });

  // Computed properties
  bool get isNuova => statoLettura == 'nuova';
  bool get isNonLetta => !letta;
  bool get isPrioritaAlta => priorita == 'alta';
  bool get isPrioritaMedia => priorita == 'media';
  bool get isPrioritaBassa => priorita == 'bassa';

  // Tipo notifica helpers
  bool get isLezioneModificata => tipo == 'lezione_modificata';
  bool get isLezioneCancellata => tipo == 'lezione_cancellata';
  bool get isAbbonamentoScadenza => tipo == 'abbonamento_scadenza';
  bool get isCertificatoScadenza => tipo == 'certificato_scadenza';
  bool get isQuotaScadenza => tipo == 'quota_scadenza';
  bool get isMessaggioOperatore => tipo == 'messaggio_operatore';

  // Icona dinamica basata su tipo
  String get iconaNotifica {
    switch (tipo) {
      case 'lezione_modificata':
        return '🔄';
      case 'lezione_cancellata':
        return '❌';
      case 'abbonamento_scadenza':
      case 'certificato_scadenza':
      case 'quota_scadenza':
        return '⏰';
      case 'messaggio_operatore':
        return '📢';
      default:
        return '📬';
    }
  }

  // Colore dinamico basato su priorità
  String get colorePriorita {
    switch (priorita) {
      case 'alta':
        return 'FF5252'; // Rosso
      case 'media':
        return 'FFA726'; // Arancione
      case 'bassa':
        return '42A5F5'; // Blu
      default:
        return '757575'; // Grigio
    }
  }

  // JSON parsing
  factory Notifica.fromJson(Map<String, dynamic> json) {
    return Notifica(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      tipo: json['tipo']?.toString() ?? '',
      titolo: json['titolo']?.toString() ?? '',
      messaggio: json['messaggio']?.toString() ?? '',
      priorita: json['priorita']?.toString() ?? 'media',
      idRiferimento: json['id_riferimento'] != null 
          ? (json['id_riferimento'] is int ? json['id_riferimento'] : int.tryParse(json['id_riferimento'].toString()))
          : null,
      tipoRiferimento: json['tipo_riferimento']?.toString(),
      dataCreazione: json['data_creazione'] != null
          ? DateTime.tryParse(json['data_creazione'].toString()) ?? DateTime.now()
          : DateTime.now(),
      letta: json['letta'] == true || json['letta'] == 1,
      dataLettura: json['data_lettura'] != null 
          ? DateTime.tryParse(json['data_lettura'].toString())
          : null,
      statoLettura: json['stato_lettura']?.toString() ?? (json['letta'] == true ? 'letta' : 'non_letta'),
      datiExtra: json['dati_extra'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tipo': tipo,
      'titolo': titolo,
      'messaggio': messaggio,
      'priorita': priorita,
      'id_riferimento': idRiferimento,
      'tipo_riferimento': tipoRiferimento,
      'data_creazione': dataCreazione.toIso8601String(),
      'letta': letta,
      'data_lettura': dataLettura?.toIso8601String(),
      'stato_lettura': statoLettura,
      'dati_extra': datiExtra,
    };
  }

  // Copy with
  Notifica copyWith({
    int? id,
    String? tipo,
    String? titolo,
    String? messaggio,
    String? priorita,
    int? idRiferimento,
    String? tipoRiferimento,
    DateTime? dataCreazione,
    bool? letta,
    DateTime? dataLettura,
    String? statoLettura,
    Map<String, dynamic>? datiExtra,
  }) {
    return Notifica(
      id: id ?? this.id,
      tipo: tipo ?? this.tipo,
      titolo: titolo ?? this.titolo,
      messaggio: messaggio ?? this.messaggio,
      priorita: priorita ?? this.priorita,
      idRiferimento: idRiferimento ?? this.idRiferimento,
      tipoRiferimento: tipoRiferimento ?? this.tipoRiferimento,
      dataCreazione: dataCreazione ?? this.dataCreazione,
      letta: letta ?? this.letta,
      dataLettura: dataLettura ?? this.dataLettura,
      statoLettura: statoLettura ?? this.statoLettura,
      datiExtra: datiExtra ?? this.datiExtra,
    );
  }

  @override
  String toString() {
    return 'Notifica(id: $id, tipo: $tipo, titolo: $titolo, priorita: $priorita, letta: $letta, statoLettura: $statoLettura)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Notifica && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// Response wrapper per lista notifiche
class NotificheResponse {
  final List<Notifica> notifiche;
  final int totale;
  final int nonLette;
  final bool haNuove;

  NotificheResponse({
    required this.notifiche,
    required this.totale,
    required this.nonLette,
    required this.haNuove,
  });

  factory NotificheResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;
    final notificheList = data['notifiche'] as List<dynamic>;
    
    return NotificheResponse(
      notifiche: notificheList
          .map((item) => Notifica.fromJson(item as Map<String, dynamic>))
          .toList(),
      totale: data['totale'] as int,
      nonLette: data['non_lette'] as int,
      haNuove: data['ha_nuove'] as bool,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'data': {
        'notifiche': notifiche.map((n) => n.toJson()).toList(),
        'totale': totale,
        'non_lette': nonLette,
        'ha_nuove': haNuove,
      }
    };
  }

  @override
  String toString() {
    return 'NotificheResponse(totale: $totale, nonLette: $nonLette, haNuove: $haNuove)';
  }
}
