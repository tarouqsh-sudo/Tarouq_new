import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'dart:math';

class TikTokAuthService {
  static const String _clientKey = 'YOUR_CLIENT_KEY';
  static const String _redirectUri = 'https://your-domain.com/callback';
  
  static String _generateCodeVerifier() {
    final random = Random.secure();
    final values = List<int>.generate(32, (_) => random.nextInt(256));
    return base64Url.encode(values).replaceAll('=', '').replaceAll('+', '-').replaceAll('/', '_');
  }

  static String _generateCodeChallenge(String verifier) {
    final bytes = utf8.encode(verifier);
    final digest = sha256.convert(bytes);
    return base64Url.encode(digest.bytes).replaceAll('=', '').replaceAll('+', '-').replaceAll('/', '_');
  }

  static Future<String?> signInWithTikTok() async {
    try {
      final codeVerifier = _generateCodeVerifier();
      final codeChallenge = _generateCodeChallenge(codeVerifier);
      
      final url = Uri.https('www.tiktok.com', '/v2/auth/authorize/', {
        'client_key': _clientKey,
        'response_type': 'code',
        'scope': 'user.info.basic',
        'redirect_uri': _redirectUri,
        'code_challenge': codeChallenge,
        'code_challenge_method': 'S256',
        'state': 'your-state-value'
      }).toString();

      final result = await FlutterWebAuth2.authenticate(
        url: url,
        callbackUrlScheme: 'https'
      );

      final code = Uri.parse(result).queryParameters['code'];
      return code;
    } catch (e) {
      print('Error during TikTok authentication: $e');
      return null;
    }
  }
}