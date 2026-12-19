class RadarDispatcher {
  // Selecciona candidatos según el tipo de servicio.
  static List<Map<String, dynamic>> seleccionarCandidatos(
      List<Map<String, dynamic>> conductores, {
        required String tipoServicio,
        required bool permitirStandard,
      }) {
    final tipo = tipoServicio.trim().toLowerCase();

    if (permitirStandard || tipo == 'standard') {
      return conductores.toList();
    }

    if (tipo == 'vip') {
      return conductores.where((conductor) {
        return conductor['vip'] == true;
      }).toList();
    }

    if (tipo == 'yellowwoman') {
      return conductores.where((conductor) {
        final genero = conductor['genero'];

        return genero is String &&
            genero.trim().toLowerCase() == 'femenino';
      }).toList();
    }

    return [];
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