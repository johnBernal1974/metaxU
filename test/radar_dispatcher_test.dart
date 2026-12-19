import 'package:flutter_test/flutter_test.dart';
import 'package:apptaxis/utils/radar_dispatcher.dart';

void main() {
  final standard = <String, dynamic>{
    'id': 'conductor_1',
    'vehiculoId': 'ABC123',
    'vip': false,
    'distance': 0.4,
  };

  final vip = <String, dynamic>{
    'id': 'conductor_2',
    'vehiculoId': 'DEF456',
    'vip': true,
    'distance': 0.6,
  };

  final datosValidos = <String, dynamic>{
    '00_is_active': true,
    '00_is_working': false,
    '38_Esta_bloqueado': false,
    'vehiculoActivoId': 'ABC123',
    'token': 'token_prueba',
  };

  group('Seleccion de candidatos', () {
    test('Standard admite Standard y VIP', () {
      final resultado = RadarDispatcher.seleccionarCandidatos(
        [standard, vip],
        tipoServicio: 'standard',
        permitirStandard: false,
      );

      expect(resultado, [standard, vip]);
    });

    test('VIP admite solamente VIP', () {
      final resultado = RadarDispatcher.seleccionarCandidatos(
        [standard, vip],
        tipoServicio: 'vip',
        permitirStandard: false,
      );

      expect(resultado, [vip]);
    });

    test('VIP admite Standard cuando esta autorizado', () {
      final resultado = RadarDispatcher.seleccionarCandidatos(
        [standard, vip],
        tipoServicio: 'vip',
        permitirStandard: true,
      );

      expect(resultado, [standard, vip]);
    });

    test('Reconoce VIP con mayusculas y espacios', () {
      final resultado = RadarDispatcher.seleccionarCandidatos(
        [standard, vip],
        tipoServicio: ' VIP ',
        permitirStandard: false,
      );

      expect(resultado, [vip]);
    });

    test('Lista vacia no genera candidatos', () {
      final resultado = RadarDispatcher.seleccionarCandidatos(
        [],
        tipoServicio: 'standard',
        permitirStandard: false,
      );

      expect(resultado, isEmpty);
    });

    test('VIP sin candidatos compatibles devuelve lista vacia', () {
      final resultado = RadarDispatcher.seleccionarCandidatos(
        [standard],
        tipoServicio: 'vip',
        permitirStandard: false,
      );

      expect(resultado, isEmpty);
    });

    test('Selecciona 12 candidatos sin limitar a cuatro', () {
      final conductores = List.generate(
        12,
            (i) => <String, dynamic>{
          'id': 'conductor_$i',
          'vehiculoId': 'vehiculo_$i',
          'vip': false,
        },
      );

      final resultado = RadarDispatcher.seleccionarCandidatos(
        conductores,
        tipoServicio: 'standard',
        permitirStandard: false,
      );

      expect(resultado.length, 12);
    });
  });

  group('Seleccion de categorias por genero', () {
    final hombreStandard = {
      ...standard,
      'genero': 'Masculino',
    };

    final hombreVip = {
      ...vip,
      'genero': 'Masculino',
    };

    final mujerStandard = {
      ...standard,
      'id': 'conductora_1',
      'genero': 'Femenino',
    };

    final mujerVip = {
      ...vip,
      'id': 'conductora_2',
      'genero': 'Femenino',
    };

    final conductores = [
      hombreStandard,
      hombreVip,
      mujerStandard,
      mujerVip,
      standard,
      vip,
    ];

    test('Yellow Woman admite conductoras Standard', () {
      final resultado = RadarDispatcher.seleccionarCandidatos(
        [mujerStandard],
        tipoServicio: 'yellowwoman',
        permitirStandard: false,
      );

      expect(resultado, [mujerStandard]);
    });

    test('Yellow Woman admite conductoras VIP', () {
      final resultado = RadarDispatcher.seleccionarCandidatos(
        [mujerVip],
        tipoServicio: 'yellowwoman',
        permitirStandard: false,
      );

      expect(resultado, [mujerVip]);
    });

    test('Yellow Woman excluye conductores masculinos', () {
      final resultado = RadarDispatcher.seleccionarCandidatos(
        [hombreStandard, hombreVip],
        tipoServicio: 'yellowwoman',
        permitirStandard: false,
      );

      expect(resultado, isEmpty);
    });

    test('Yellow Woman excluye genero ausente o invalido', () {
      final resultado = RadarDispatcher.seleccionarCandidatos(
        [
          standard,
          vip,
          {...standard, 'genero': null},
          {...standard, 'genero': ''},
          {...standard, 'genero': 123},
        ],
        tipoServicio: 'yellowwoman',
        permitirStandard: false,
      );

      expect(resultado, isEmpty);
    });

    test('Yellow Woman reconoce mayusculas y espacios', () {
      final candidata = {
        ...mujerStandard,
        'genero': ' FEMENINO ',
      };

      final resultado = RadarDispatcher.seleccionarCandidatos(
        [candidata],
        tipoServicio: ' YellowWoman ',
        permitirStandard: false,
      );

      expect(resultado, [candidata]);
    });

    test('Standard admite todos los generos y categorias', () {
      final resultado = RadarDispatcher.seleccionarCandidatos(
        conductores,
        tipoServicio: 'standard',
        permitirStandard: false,
      );

      expect(resultado, conductores);
    });

    test('VIP admite ambos generos si el vehiculo es VIP', () {
      final resultado = RadarDispatcher.seleccionarCandidatos(
        conductores,
        tipoServicio: 'vip',
        permitirStandard: false,
      );

      expect(resultado, [hombreVip, mujerVip, vip]);
    });

    test('Yellow Woman admite Standard cuando esta autorizado', () {
      final resultado = RadarDispatcher.seleccionarCandidatos(
        conductores,
        tipoServicio: 'yellowwoman',
        permitirStandard: true,
      );

      expect(resultado, conductores);
    });
  });

  group('Validacion de candidatos', () {
    test('Conductor disponible es validado', () {
      final resultado = RadarDispatcher.validarCandidato(
        standard,
        datosValidos,
      );

      expect(resultado, isNotNull);
      expect(resultado!['token'], 'token_prueba');
      expect(resultado['id'], 'conductor_1');
      expect(resultado['distance'], 0.4);
    });

    test('Conductor inactivo es rechazado', () {
      expect(
        RadarDispatcher.validarCandidato(
          standard,
          {...datosValidos, '00_is_active': false},
        ),
        isNull,
      );
    });

    test('Conductor ocupado es rechazado', () {
      expect(
        RadarDispatcher.validarCandidato(
          standard,
          {...datosValidos, '00_is_working': true},
        ),
        isNull,
      );
    });

    test('Conductor bloqueado es rechazado', () {
      expect(
        RadarDispatcher.validarCandidato(
          standard,
          {...datosValidos, '38_Esta_bloqueado': true},
        ),
        isNull,
      );
    });

    test('Vehiculo activo diferente es rechazado', () {
      expect(
        RadarDispatcher.validarCandidato(
          standard,
          {...datosValidos, 'vehiculoActivoId': 'XYZ789'},
        ),
        isNull,
      );
    });

    test('Vehiculo activo ausente es rechazado', () {
      expect(
        RadarDispatcher.validarCandidato(
          standard,
          {...datosValidos, 'vehiculoActivoId': null},
        ),
        isNull,
      );
    });

    test('Token vacio es rechazado', () {
      expect(
        RadarDispatcher.validarCandidato(
          standard,
          {...datosValidos, 'token': '   '},
        ),
        isNull,
      );
    });

    test('Token ausente es rechazado', () {
      expect(
        RadarDispatcher.validarCandidato(
          standard,
          {...datosValidos, 'token': null},
        ),
        isNull,
      );
    });

    test('Conductor inexistente es rechazado', () {
      expect(
        RadarDispatcher.validarCandidato(standard, null),
        isNull,
      );
    });

    test('Identificador vacio es rechazado', () {
      expect(
        RadarDispatcher.validarCandidato(
          {...standard, 'id': ''},
          datosValidos,
        ),
        isNull,
      );
    });

    test('Vehiculo del candidato vacio es rechazado', () {
      expect(
        RadarDispatcher.validarCandidato(
          {...standard, 'vehiculoId': ''},
          datosValidos,
        ),
        isNull,
      );
    });

    test('Estado de disponibilidad desconocido es rechazado', () {
      expect(
        RadarDispatcher.validarCandidato(
          standard,
          {...datosValidos, '00_is_working': null},
        ),
        isNull,
      );
    });

    test('Estado de bloqueo desconocido es rechazado', () {
      expect(
        RadarDispatcher.validarCandidato(
          standard,
          {...datosValidos, '38_Esta_bloqueado': null},
        ),
        isNull,
      );
    });

    test('Elimina espacios del token', () {
      final resultado = RadarDispatcher.validarCandidato(
        standard,
        {...datosValidos, 'token': ' token_prueba '},
      );

      expect(resultado!['token'], 'token_prueba');
    });

    test('No modifica los datos originales del candidato', () {
      final candidato = Map<String, dynamic>.of(standard);

      RadarDispatcher.validarCandidato(
        candidato,
        datosValidos,
      );

      expect(candidato, standard);
      expect(candidato.containsKey('token'), isFalse);
    });
  });
}