class UserModel {
  final dynamic id;
  final String email;
  final String role;
  final String? nombre;
  final String? empresaNombre;
  final String? telefono;
  final bool isActive;

  UserModel({
    required this.id,
    required this.email,
    required this.role,
    this.nombre,
    this.empresaNombre,
    this.telefono,
    this.isActive = true,
  });

  bool get isAdmin => role == 'admin';
  bool get isEmpresa => role == 'empresa';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'ciudadano',
      nombre: json['nombre']?.toString(),
      empresaNombre: json['empresa_nombre']?.toString(),
      telefono: json['telefono']?.toString(),
      isActive: json['is_active'] ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'role': role,
        'nombre': nombre,
        'empresa_nombre': empresaNombre,
        'telefono': telefono,
        'is_active': isActive,
      };
}

class AlertaModel {
  final dynamic id;
  final String mensaje;
  final String severidad;
  final bool leida;
  final String? creadoEn;

  AlertaModel({
    required this.id,
    required this.mensaje,
    required this.severidad,
    required this.leida,
    this.creadoEn,
  });

  factory AlertaModel.fromJson(Map<String, dynamic> json) {
    return AlertaModel(
      id: json['id'],
      mensaje: json['mensaje']?.toString() ?? '',
      severidad: json['severidad']?.toString() ?? 'media',
      leida: json['leida'] == true,
      creadoEn: json['creado_en']?.toString() ?? json['created_at']?.toString(),
    );
  }
}

class ReporteModel {
  final dynamic id;
  final dynamic userId;
  final String tipo;
  final String ubicacion;
  final String descripcion;
  final double? latitud;
  final double? longitud;
  final String? creadoEn;

  ReporteModel({
    required this.id,
    this.userId,
    required this.tipo,
    required this.ubicacion,
    required this.descripcion,
    this.latitud,
    this.longitud,
    this.creadoEn,
  });

  factory ReporteModel.fromJson(Map<String, dynamic> json) {
    return ReporteModel(
      id: json['id'],
      userId: json['user_id'],
      tipo: json['tipo_contaminante']?.toString() ??
          json['tipo']?.toString() ??
          'Incidente de datos',
      ubicacion: json['ubicacion']?.toString() ?? 'No especificada',
      descripcion: json['descripcion']?.toString() ?? '',
      latitud: double.tryParse(json['latitud']?.toString() ?? ''),
      longitud: double.tryParse(json['longitud']?.toString() ?? ''),
      creadoEn: json['creado_en']?.toString() ?? json['created_at']?.toString(),
    );
  }
}

class ConsentimientoModel {
  final dynamic id;
  final String empresaNombre;
  final String tipoDato;
  final String finalidad;
  final String estado;
  final String? creadoEn;

  ConsentimientoModel({
    required this.id,
    required this.empresaNombre,
    required this.tipoDato,
    required this.finalidad,
    required this.estado,
    this.creadoEn,
  });

  factory ConsentimientoModel.fromJson(Map<String, dynamic> json) {
    return ConsentimientoModel(
      id: json['id'],
      empresaNombre: json['empresa_nombre']?.toString() ??
          json['empresa']?.toString() ??
          'Empresa',
      tipoDato: json['tipo_dato']?.toString() ??
          json['datos_autorizados']?.toString() ??
          'Datos personales',
      finalidad: json['finalidad']?.toString() ?? 'Tratamiento general',
      estado: json['estado']?.toString() ?? 'activo',
      creadoEn: json['creado_en']?.toString() ?? json['created_at']?.toString(),
    );
  }
}

class ChatMessageModel {
  final String text;
  final bool isUser;
  final List<Map<String, String>> quickReplies;
  final DateTime timestamp;

  ChatMessageModel({
    required this.text,
    required this.isUser,
    this.quickReplies = const [],
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class DashboardSnapshot {
  final List<AlertaModel> alertas;
  final List<ReporteModel> myReportes;
  final List<ReporteModel> allReportes;
  final List<ConsentimientoModel> consentimientos;
  final List<Map<String, dynamic>> latestBreaches;
  final Map<String, dynamic>? securityCheck;

  const DashboardSnapshot({
    required this.alertas,
    required this.myReportes,
    required this.allReportes,
    required this.consentimientos,
    required this.latestBreaches,
    this.securityCheck,
  });
}
