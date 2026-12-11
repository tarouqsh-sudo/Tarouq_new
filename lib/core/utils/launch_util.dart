// ignore_for_file: deprecated_member_use

import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:url_launcher/url_launcher.dart';

launchWhatsapp(String number) async {
  if (number.isNotEmpty) {
    var whatsappUrl = "whatsapp://send?phone=$number";
    try {
      launch(whatsappUrl);
    } catch (e) {
      AppSnackbars.customSnackBar("error launch whatsapp phone", redColor);
    }
  } else {
    AppSnackbars.customSnackBar("error launch whatsapp phone", redColor);
  }
}

launchCallPhoneNumber(String number) async {
  if (number.isNotEmpty) {
    try {
      await launch("tel:$number");
    } catch (e) {
      AppSnackbars.customSnackBar("error launch phone", redColor);
    }
  } else {
    AppSnackbars.customSnackBar("error launch phone", redColor);
  }
}

launchEmail(String email) async {
  if (email.isNotEmpty) {
    try {
      await launch("mailto:$email");
    } catch (e) {
      AppSnackbars.customSnackBar("error launch email", redColor);
    }
  } else {
    AppSnackbars.customSnackBar("error launch email", redColor);
  }
}

launchURL(String url) async {
  if (url.isNotEmpty) {
    if (!url.contains('https://')) {
      url = 'https://$url';
    }
    try {
      bool launched = await launch(url, forceSafariVC: false);
      if (!launched) {
        await launch(url, forceSafariVC: false);
      }
    } catch (e) {
      AppSnackbars.customSnackBar("error launch url", redColor);
    }
  } else {
    AppSnackbars.customSnackBar("error launch url", redColor);
  }
}
