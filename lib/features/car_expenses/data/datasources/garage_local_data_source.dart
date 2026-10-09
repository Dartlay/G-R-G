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

  /// Пустой гараж: машины, расходы и отдельный журнал масла.
  /// Старые файлы без `oilEntries` читаются как пустой журнал.
  static Map<String, dynamic> _emptyGarage() => {
    'cars': <dynamic>[],
    'expenses': <dynamic>[],
    'oilEntries': <dynamic>[],
  };

  @override
  Future<Map<String, dynamic>> loadGarageData() async {
    try {
      final file = await _getStorageFile();
      if (!await file.exists()) return _emptyGarage();
      final contents = await file.readAsString();
      return jsonDecode(contents) as Map<String, dynamic>;
    } catch (e) {
      return _emptyGarage();
    }
  }

  @override
  Future<void> saveGarageData(Map<String, dynamic> data) async {
    final file = await _getStorageFile();
    await file.writeAsString(jsonEncode(data));
  }
}
