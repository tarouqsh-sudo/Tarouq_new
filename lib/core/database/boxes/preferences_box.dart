import 'dart:developer';
// ignore: depend_on_referenced_packages
import 'package:colorize/colorize.dart';

import 'package:hive_flutter/hive_flutter.dart';

class PreferencesBox {
  static const boxName = 'preferencesBox';
  static const languageSwitch = 'languageSwitch';
  static const notificationSwtich = 'notificationSwtich';

  final Box box;
  const PreferencesBox(this.box);

  String getLanguageSwitch() => box.get(languageSwitch, defaultValue: "en");
  setLanguageSwitch(String newLanguage) =>
      _setValue(languageSwitch, newLanguage);

  String getNotificationSwitch() =>
      box.get(notificationSwtich, defaultValue: "en");
  setNotificationSwitch(String newLanguage) =>
      _setValue(languageSwitch, newLanguage);

  /// The duel's crowd (chant and claps) muted on this phone.
  static const duelCrowdMuted = 'duelCrowdMuted';
  bool getDuelCrowdMuted() => box.get(duelCrowdMuted, defaultValue: false);
  setDuelCrowdMuted(bool muted) => _setValue(duelCrowdMuted, muted);

  _setValue(String key, Object value) async {
    box.put(key, value);
    final coloredMessage =
        Colorize('$key : $value saved now in PrefrenceBox!').apply(Styles.RED);
    log('$coloredMessage');
  }
}
