/// Model per Cliente
class Cliente {
  final int id;
  final String nome;
  final String cognome;
  final String email;
  final String? telefono;
  final String? username;
  final String? foto;
  final String? certificatoMedicoPath;
  final DateTime? dataNascita;
  final bool iscrizioneAttiva;
  final DateTime? dataIscrizione;
  final DateTime? scadenzaIscrizione;
  final String? scadenzaCertificatoMedico;  // YYYY-MM-DD from DB
  final String? scadenzaQuotaAssociativa;   // YYYY-MM-DD from DB
  final String? referralCode;
  final int? _puntiFedelta;
  
  // Getter per puntiFedelta che ritorna sempre un int (mai null)
  int get puntiFedelta => _puntiFedelta ?? 0;
  
  Cliente({
    required this.id,
    required this.nome,
    required this.cognome,
    required this.email,
    this.telefono,
    this.username,
    this.foto,
    this.certificatoMedicoPath,
    this.dataNascita,
    required this.iscrizioneAttiva,
    this.dataIscrizione,
    this.scadenzaIscrizione,
    this.scadenzaCertificatoMedico,
    this.scadenzaQuotaAssociativa,
    this.referralCode,
    int? puntiFedelta,
  }) : _puntiFedelta = puntiFedelta;
  
  // Computed properties
  String get nomeCompleto => '$nome $cognome';
  
  int? get giorniRimanentiIscrizione {
    if (scadenzaIscrizione == null) return null;
    return scadenzaIscrizione!.difference(DateTime.now()).inDays;
  }
  
  bool get iscrizioneInScadenza {
    final giorni = giorniRimanentiIscrizione;
    return giorni != null && giorni <= 7 && giorni > 0;
  }
  
  // JSON parsing
  factory Cliente.fromJson(Map<String, dynamic> json) {
    return Cliente(
      id: json['id'] is int ? json['id'] : int.parse(json['id']?.toString() ?? '0'),
      nome: json['nome'] ?? '',
      cognome: json['cognome'] ?? '',
      email: json['email'] ?? '',
      telefono: json['telefono'],
      username: json['username'],
      foto: json['foto'],
      certificatoMedicoPath: json['certificato_medico_foto'] ?? json['certificato_medico_path'],
      dataNascita: json['data_nascita'] != null 
          ? DateTime.tryParse(json['data_nascita']) 
          : null,
      iscrizioneAttiva: json['iscrizione_attiva'] == 1 || 
                       json['iscrizione_attiva'] == true ||
                       json['iscrizione_attiva'] == '1',
      dataIscrizione: json['data_iscrizione'] != null
          ? DateTime.tryParse(json['data_iscrizione'])
          : null,
      scadenzaIscrizione: json['scadenza_iscrizione'] != null
          ? DateTime.tryParse(json['scadenza_iscrizione'])
          : null,
      scadenzaCertificatoMedico: json['certificato_medico_scadenza'],
      scadenzaQuotaAssociativa: json['scadenza_quota_associativa'],
      referralCode: json['referral_code'],
      puntiFedelta: json['punti_fedelta'] is int 
          ? json['punti_fedelta'] 
          : (json['punti_fedelta'] != null 
              ? int.tryParse(json['punti_fedelta'].toString()) 
              : null),
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id_cliente': id,
      'nome': nome,
      'cognome': cognome,
      'email': email,
      'telefono': telefono,
      'data_nascita': dataNascita?.toIso8601String(),
      'iscrizione_attiva': iscrizioneAttiva ? 1 : 0,
      'data_iscrizione': dataIscrizione?.toIso8601String(),
      'scadenza_iscrizione': scadenzaIscrizione?.toIso8601String(),
    };
  }
}
