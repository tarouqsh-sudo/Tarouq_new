import 'dart:developer';

import 'package:hive/hive.dart';
import 'package:colorize/colorize.dart';
import 'package:tarouq/core/database/models/user_model.dart';

class UserBox {
  static const boxName = 'UserBox';

  final Box<UserModel> box;
  const UserBox(this.box);

  // List<UserModel> getOpenedProducts() => box.get(productsList, defaultValue: []);

  /// Saves the logged-in user. While the account is a user, the server
  /// leaves the poet profile out of its own profile (GET /profile), though
  /// it keeps it for a switch back to poet (18b) and returns it from
  /// switch-role. Keep the saved one, or the switch-to-poet form opens empty
  /// and asks for a specialization again.
  saveOrUpdateUser(UserModel user) {
    final saved = getUser();
    if (user.poet == null &&
        user.accountRole == 'user' &&
        saved != null &&
        saved.id == user.id &&
        saved.poet != null) {
      return _setValue(user.withPoet(saved.poet));
    }
    return _setValue(user);
  }
  UserModel? getUser() => box.get(0);

  _setValue(UserModel user) async {
    box.put(0, user);
    final coloredMessage =
        Colorize('${user.name} : $user saved now!').apply(Styles.RED);
    log('$coloredMessage');
  }
}
