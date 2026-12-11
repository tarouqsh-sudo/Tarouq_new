import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';
import 'package:tarouq/core/database/boxes/user_box.dart';
import 'package:tarouq/core/database/models/user_model.dart';

import 'boxes/preferences_box.dart';

class ConfigDB {
  //we should savie it later through env pkg
  String encryptKey = '';

  FlutterSecureStorage secureStorage = const FlutterSecureStorage();

  static Future<void> initDB() async {
    await Hive.openBox(PreferencesBox.boxName);
    await Hive.openBox<UserModel>(UserBox.boxName);
    // Chat messages not acked by the server yet (survive an app kill).
    await Hive.openBox('chat_outbox');
  }
}
