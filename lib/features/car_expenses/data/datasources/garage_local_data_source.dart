import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

abstract class GarageLocalDataSource {
  Future<Map<String, dynamic>> loadGarageData();
  Future<void> saveGarageData(Map<String, dynamic> data);
}

class GarageLocalDataSourceImpl implements GarageLocalDataSource {
  Future<File> _getStorageFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/multi_car_garage_storage.json');
  }

  @override
  Future<Map<String, dynamic>> loadGarageData() async {
    try {
      final file = await _getStorageFile();
      if (!await file.exists()) return {'cars': [], 'expenses': []};
      final contents = await file.readAsString();
      return jsonDecode(contents) as Map<String, dynamic>;
    } catch (e) {
      return {'cars': [], 'expenses': []};
    }
  }

  @override
  Future<void> saveGarageData(Map<String, dynamic> data) async {
    final file = await _getStorageFile();
    await file.writeAsString(jsonEncode(data));
  }
}
