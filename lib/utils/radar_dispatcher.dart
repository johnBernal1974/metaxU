class RadarDispatcher {
  // Selecciona candidatos según el tipo de servicio.
  static List<Map<String, dynamic>> seleccionarCandidatos(
      List<Map<String, dynamic>> conductores, {
        required String tipoServicio,
        required bool permitirStandard,
      }) {
    final requiereVIP =
        tipoServicio.trim().toLowerCase() == 'vip' &&
            !permitirStandard;

    return conductores.where((conductor) {
      return !requiereVIP || conductor['vip'] == true;
    }).toList();
  }

  // Valida los datos actuales del conductor.
  static Map<String, dynamic>? validarCandidato(
      Map<String, dynamic> candidato,
      Map<String, dynamic>? datos,
      ) {
    final id = candidato['id'];
    final vehiculoId = candidato['vehiculoId'];

    if (id is! String || id.trim().isEmpty) return null;

    if (vehiculoId is! String ||
        vehiculoId.trim().isEmpty) {
      return null;
    }

    if (datos == null) return null;

    if (datos['00_is_active'] != true) return null;
    if (datos['00_is_working'] != false) return null;
    if (datos['38_Esta_bloqueado'] != false) return null;

    final vehiculoActivoId = datos['vehiculoActivoId'];

    if (vehiculoActivoId is! String ||
        vehiculoActivoId.trim() != vehiculoId.trim()) {
      return null;
    }

    final token = datos['token'];

    if (token is! String || token.trim().isEmpty) {
      return null;
    }

    return {
      ...candidato,
      'token': token.trim(),
    };
  }
}