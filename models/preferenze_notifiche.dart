/// Model per Preferenze Notifiche
class PreferenzeNotifiche {
  final bool abilitaPush;
  final bool abilitaEmail;
  final bool notificaLezioni;
  final bool notificaScadenze;
  final bool notificaOperatore;
  final bool notificaMarketing;
  final String? deviceToken;
  final String? devicePlatform; // 'android', 'ios', 'web', 'windows'
  final DateTime? dataModifica;

  PreferenzeNotifiche({
    required this.abilitaPush,
    required this.abilitaEmail,
    required this.notificaLezioni,
    required this.notificaScadenze,
    required this.notificaOperatore,
    required this.notificaMarketing,
    this.deviceToken,
    this.devicePlatform,
    this.dataModifica,
  });

  // Factory per preferenze default
  factory PreferenzeNotifiche.defaults() {
    return PreferenzeNotifiche(
      abilitaPush: true,
      abilitaEmail: true,
      notificaLezioni: true,
      notificaScadenze: true,
      notificaOperatore: true,
      notificaMarketing: false,
    );
  }

  // JSON parsing
  factory PreferenzeNotifiche.fromJson(Map<String, dynamic> json) {
    // Se viene dal wrapper API
    final data = json.containsKey('preferenze') 
        ? json['preferenze'] as Map<String, dynamic>
        : json;

    return PreferenzeNotifiche(
      abilitaPush: data['abilita_push'] == true || data['abilita_push'] == 1,
      abilitaEmail: data['abilita_email'] == true || data['abilita_email'] == 1,
      notificaLezioni: data['notifica_lezioni'] == true || data['notifica_lezioni'] == 1,
      notificaScadenze: data['notifica_scadenze'] == true || data['notifica_scadenze'] == 1,
      notificaOperatore: data['notifica_operatore'] == true || data['notifica_operatore'] == 1,
      notificaMarketing: data['notifica_marketing'] == true || data['notifica_marketing'] == 1,
      deviceToken: data['device_token'] as String?,
      devicePlatform: data['device_platform'] as String?,
      dataModifica: data['data_modifica'] != null
          ? DateTime.parse(data['data_modifica'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'abilita_push': abilitaPush,
      'abilita_email': abilitaEmail,
      'notifica_lezioni': notificaLezioni,
      'notifica_scadenze': notificaScadenze,
      'notifica_operatore': notificaOperatore,
      'notifica_marketing': notificaMarketing,
      'device_token': deviceToken,
      'device_platform': devicePlatform,
    };
  }

  // Copy with
  PreferenzeNotifiche copyWith({
    bool? abilitaPush,
    bool? abilitaEmail,
    bool? notificaLezioni,
    bool? notificaScadenze,
    bool? notificaOperatore,
    bool? notificaMarketing,
    String? deviceToken,
    String? devicePlatform,
    DateTime? dataModifica,
  }) {
    return PreferenzeNotifiche(
      abilitaPush: abilitaPush ?? this.abilitaPush,
      abilitaEmail: abilitaEmail ?? this.abilitaEmail,
      notificaLezioni: notificaLezioni ?? this.notificaLezioni,
      notificaScadenze: notificaScadenze ?? this.notificaScadenze,
      notificaOperatore: notificaOperatore ?? this.notificaOperatore,
      notificaMarketing: notificaMarketing ?? this.notificaMarketing,
      deviceToken: deviceToken ?? this.deviceToken,
      devicePlatform: devicePlatform ?? this.devicePlatform,
      dataModifica: dataModifica ?? this.dataModifica,
    );
  }

  @override
  String toString() {
    return 'PreferenzeNotifiche(push: $abilitaPush, email: $abilitaEmail, lezioni: $notificaLezioni, scadenze: $notificaScadenze, operatore: $notificaOperatore, marketing: $notificaMarketing)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PreferenzeNotifiche &&
        other.abilitaPush == abilitaPush &&
        other.abilitaEmail == abilitaEmail &&
        other.notificaLezioni == notificaLezioni &&
        other.notificaScadenze == notificaScadenze &&
        other.notificaOperatore == notificaOperatore &&
        other.notificaMarketing == notificaMarketing &&
        other.deviceToken == deviceToken &&
        other.devicePlatform == devicePlatform;
  }

  @override
  int get hashCode {
    return Object.hash(
      abilitaPush,
      abilitaEmail,
      notificaLezioni,
      notificaScadenze,
      notificaOperatore,
      notificaMarketing,
      deviceToken,
      devicePlatform,
    );
  }
}
