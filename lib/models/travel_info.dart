import 'package:cloud_firestore/cloud_firestore.dart';

class TravelInfo {
  String id;
  String solicitudId;
  String status;
  String idDriver;
  String from;
  String to;
  String idTravelHistory;
  double fromLat;
  double fromLng;
  double toLat;
  double toLng;
  double tarifa;
  double? recargoNocturno;
  double? recargoDominical;
  double? recargoAeropuerto;
  double? recargoYellowWoman;
  double tarifaDescuento;
  double tarifaInicial;
  double distancia;
  double tiempoViaje;
  Timestamp horaSolicitudViaje;
  Timestamp? horaInicioViaje;
  Timestamp? horaFinalizacionViaje;
  String apuntes;


  String tipoServicio;

  int valorVipExtra;
  String metodoPago;
  String caracteristicaVehiculo;

  // 🔥 VEHÍCULO (REAL)
  String placa;
  String marca;
  String color;
  String tipoVehiculo;

  // 🔥 NUEVO (CLAVE)
  String tipoVehiculoServicio; // Público / Operación nacional

  String promocionId;
  double? totalClientePaga;

  TravelInfo({
    required this.id,
    this.solicitudId = '',
    required this.status,
    required this.idDriver,
    required this.from,
    required this.to,
    required this.idTravelHistory,
    required this.fromLat,
    required this.fromLng,
    required this.toLat,
    required this.toLng,
    required this.tarifa,
    this.recargoNocturno,
    this.recargoDominical,
    this.recargoAeropuerto,
    this.recargoYellowWoman,
    required this.tarifaDescuento,
    required this.tarifaInicial,
    required this.distancia,
    required this.tiempoViaje,
    required this.horaSolicitudViaje,
    required this.horaInicioViaje,
    required this.horaFinalizacionViaje,
    required this.apuntes,

    // cliente
    required this.tipoServicio,
    required this.valorVipExtra,
    required this.metodoPago,
    required this.caracteristicaVehiculo,

    // vehículo
    required this.placa,
    required this.marca,
    required this.color,
    required this.tipoVehiculo,
    required this.tipoVehiculoServicio,
    required this.promocionId,
    this.totalClientePaga,
  });

  factory TravelInfo.fromJson(Map<String, dynamic> json) => TravelInfo(
    id: json["id"],
    solicitudId: json["solicitudId"] ?? '',
    status: json["status"],
    idDriver: json["idDriver"],
    from: json["from"],
    to: json["to"],
    idTravelHistory: json["idTravelHistory"],
    fromLat: json["fromLat"]?.toDouble() ?? 0.0,
    fromLng: json["fromLng"]?.toDouble() ?? 0.0,
    toLat: json["toLat"]?.toDouble() ?? 0.0,
    toLng: json["toLng"]?.toDouble() ?? 0.0,
    tarifa: json["tarifa"]?.toDouble() ?? 0.0,
    recargoNocturno:
    (json['recargoNocturno'] ?? 0).toDouble(),

    recargoDominical:
    (json['recargoDominical'] ?? 0).toDouble(),

    recargoAeropuerto:
    (json['recargoAeropuerto'] ?? 0).toDouble(),

    recargoYellowWoman:
    (json['recargoYellowWoman'] ?? 0).toDouble(),
    tarifaDescuento: json["tarifaDescuento"]?.toDouble() ?? 0.0,
    tarifaInicial: json["tarifaInicial"]?.toDouble() ?? 0.0,
    distancia: json["distancia"]?.toDouble() ?? 0.0,
    tiempoViaje: json["tiempoViaje"]?.toDouble() ?? 0.0,
    horaSolicitudViaje: json["horaSolicitudViaje"],
    horaInicioViaje: json["horaInicioViaje"],
    horaFinalizacionViaje: json["horaFinalizacionViaje"],
    apuntes: json["apuntes"],

    // 🔥 CLIENTE
    tipoServicio: json["tipo_servicio"] ?? 'standard',
    valorVipExtra: json["valor_vip_extra"] ?? 0,
    metodoPago: json["metodo_pago"] ?? 'Efectivo',
    caracteristicaVehiculo: json["caracteristica_vehiculo"] ?? '',

    // 🔥 VEHÍCULO
    placa: json["placa"] ?? '',
    marca: json["marca"] ?? '',
    color: json["color"] ?? '',
    tipoVehiculo: json["tipoVehiculo"] ?? '',

    // 🔥 NUEVO
    tipoVehiculoServicio: json["tipoVehiculoServicio"] ?? '',
    promocionId: json["promocion_id"] ?? '',
    totalClientePaga:
    json['totalClientePaga'] != null
        ? (json['totalClientePaga'] as num).toDouble()
        : 0.0,

  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "solicitudId": solicitudId,
    "status": status,
    "idDriver": idDriver,
    "from": from,
    "to": to,
    "idTravelHistory": idTravelHistory,
    "fromLat": fromLat,
    "fromLng": fromLng,
    "toLat": toLat,
    "toLng": toLng,
    "tarifa": tarifa,
    "recargoNocturno": recargoNocturno,
    "recargoDominical": recargoDominical,
    "recargoAeropuerto": recargoAeropuerto,
    "recargoYellowWoman": recargoYellowWoman,
    "tarifaDescuento": tarifaDescuento,
    "tarifaInicial": tarifaInicial,
    "distancia": distancia,
    "tiempoViaje": tiempoViaje,
    "horaSolicitudViaje": horaSolicitudViaje,
    "horaInicioViaje": horaInicioViaje,
    "horaFinalizacionViaje": horaFinalizacionViaje,
    "apuntes": apuntes,

    // 🔥 CLIENTE
    "tipo_servicio": tipoServicio,
    "valor_vip_extra": valorVipExtra,
    "metodo_pago": metodoPago,
    "caracteristica_vehiculo": caracteristicaVehiculo,

    // 🔥 VEHÍCULO
    "placa": placa,
    "marca": marca,
    "color": color,
    "tipoVehiculo": tipoVehiculo,
    "tipoVehiculoServicio": tipoVehiculoServicio,
    "promocion_id": promocionId,
    'totalClientePaga': totalClientePaga,
  };
}