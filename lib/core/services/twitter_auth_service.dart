import 'dart:developer';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:twitter_login/entity/auth_result.dart';
import 'package:twitter_login/twitter_login.dart';

class TwitterAuthService {
  static const String _apiKey = 'DwjfRDGaGmKUvkqIITggxaoin';
  static const String _apiSecretKey =
      '3uFtcqQOfRJJCPOmsSnhY5AsUyzprCdekaKZcwBuS6KR0qmvFF';
  static const String _apiKeyV2 = 'DwjfRDGaGmKUvkqIITggxaoin';
  static const String _apiSecretKeyV2 =
      '3Es84Q7MIP6KFUcmvNYUTqGfBCDaryA7n8b21Cxg3mPQxmXEbd';
  static const String _redirectURI = 'tarouq://'; // Use your app scheme

  static Future<String?> signInWithTwitter() async {
    try {
      final twitterLogin = TwitterLogin(
          apiKey: _apiKey,
          apiSecretKey: _apiSecretKey,
          redirectURI: _redirectURI);
      // final twitterLogin = TwitterLogin(
      //     apiKey: _apiKeyV2,
      //     apiSecretKey: _apiSecretKeyV2,
      //     redirectURI: _redirectURI);

      final authResult = await twitterLogin.loginV2();
      log("authToken: ${authResult.authToken.toString()}");
      log("authTokenSecret ${authResult.authTokenSecret.toString()}");
      final twitterAuthCredential = TwitterAuthProvider.credential(
        accessToken: authResult.authToken!,
        secret: authResult.authTokenSecret!,
      );
      var x = await FirebaseAuth.instance
          .signInWithCredential(twitterAuthCredential);
      log("token firebase ${x.credential!.token.toString()}");
      log("access Token firebase ${x.credential!.accessToken.toString()}");
      var idToken = await x.user!.getIdToken();
      log("Id token firebase $idToken");
      return idToken;
    } catch (e) {
      print('Error during Twitter authentication: $e');
      return null;
    }
  }
}
