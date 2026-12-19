import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/driver.dart';

class DriverProvider{

  late CollectionReference _ref;

  DriverProvider (){
    _ref = FirebaseFirestore.instance.collection('Drivers');
  }

  Future<void> create(Driver driver){
    String errorMessage;

    try{
      return _ref.doc(driver.id).set(driver.toJson());
    }on FirebaseFirestore catch(error){
      errorMessage = error.hashCode as String;
    }

    if(errorMessage != null){
      return Future.error(errorMessage);
    }

    return Future.value();
  }

  Stream<DocumentSnapshot> getByIdStream(String id) {
    return _ref.doc(id).snapshots(includeMetadataChanges: true);
  }

  Future<Driver?> getById(String id) async {
    DocumentSnapshot document = await _ref.doc(id).get();
    if(document.exists){
       Driver driver= Driver.fromJson(document.data() as Map<String, dynamic>);
       return driver;
    }
    else{
      return null;
    }
  }

  // Consultar los datos actuales del conductor para el radar.
  Future<Map<String, dynamic>?> getDatosParaRadar(String id) async {
    final document = await _ref.doc(id).get(
      const GetOptions(source: Source.server),
    );

    if (!document.exists) return null;

    final data = document.data();

    if (data is! Map<String, dynamic>) return null;

    return data;
  }

  Future<void> update(Map<String, dynamic> data, String id) {
    return _ref.doc(id).update(data);
  }

}