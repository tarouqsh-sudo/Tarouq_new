import 'dart:developer';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/change_password_dto.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/check_code_dto.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/send_code_dto.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/login_dto.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/register_dto.dart';
import 'package:tarouq/app/features/auth/models/authentication_model.dart';
import 'package:tarouq/app/features/auth/repo/auth_repo.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/services/tiktok_auth_service.dart';
import 'package:tarouq/core/services/twitter_auth_service.dart';
import 'package:twitter_login/twitter_login.dart';

import '../../../../../core/database/boxes/user_box.dart';
import '../../../../../core/database/secure/secure_storage.dart';

part 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepo repo;
  final SecureStorage secureStorage;
  final UserBox box;

  AuthCubit({
    required this.repo,
    required this.secureStorage,
    required this.box,
  }) : super(const AuthState());

  Future<String?> _getFcmToken() async {
    // Return the cached token immediately if we already have one.
    // The onTokenRefresh listener in setupInteractedMessage() keeps this
    // up-to-date, so it is always fresh.
    final cached = await secureStorage.getFcmToken();
    if (cached != null) {
      log('Using cached FCM token');
      return cached;
    }

    // No cached token yet — token is still being provisioned (common on iOS
    // for fresh installs). Poll until the APNS token is available, then fetch.
    final messaging = FirebaseMessaging.instance;
    if (Platform.isIOS) {
      String? apnsToken;
      for (int i = 0; i < 20; i++) {
        apnsToken = await messaging.getAPNSToken();
        if (apnsToken != null) break;
        log('Waiting for APNS token… attempt ${i + 1}/20');
        await Future.delayed(const Duration(milliseconds: 500));
      }
      if (apnsToken == null) {
        log('⚠️ APNS token unavailable after 10 s — sending null FCM token');
        return null;
      }
    }

    try {
      final token = await messaging.getToken();
      if (token != null) await secureStorage.saveFcmToken(token);
      return token;
    } catch (e) {
      log('⚠️ Could not get FCM token: $e');
      return null;
    }
  }

  Future<void> register(RegisterDto dto) async {
    emit(const AuthState(registerStatus: Status.loading));
    try {
      dto.fcmToken = await _getFcmToken();
      await repo.register(dto: dto);
      emit(state.copyWith(registerStatus: Status.loaded));
    } on CustomDioException catch (e) {
      emit(state.copyWith(e: e, registerStatus: Status.failed));
    } catch (e) {
      emit(state.copyWith(registerStatus: Status.failed));
    }
  }

  Future<void> login(LoginDto dto) async {
    emit(const AuthState(loginStatus: Status.loading));
    try {
      dto.fcmToken = await _getFcmToken();
      var res = await repo.login(dto: dto);
      if (res.data.token != null) {
        await secureStorage.saveAccessToken(res.data.token!.accessToken);
        await box.saveOrUpdateUser(res.data.user);
      }
      emit(state.copyWith(
          loginStatus: Status.loaded, authenticationData: res.data));
    } on CustomDioException catch (e) {
      emit(state.copyWith(e: e, loginStatus: Status.failed));
    } catch (e) {
      emit(state.copyWith(loginStatus: Status.failed));
    }
  }

  Future<void> sendCode(SendCodeDto dto) async {
    emit(const AuthState(sendCodeStatus: Status.loading));
    try {
      await repo.sendCode(dto: dto);
      emit(state.copyWith(sendCodeStatus: Status.loaded));
    } on CustomDioException catch (e) {
      emit(state.copyWith(e: e, sendCodeStatus: Status.failed));
    } catch (e) {
      emit(state.copyWith(sendCodeStatus: Status.failed));
    }
  }

  Future<void> checkCode(CheckCodeDto dto,
      {bool fromForgetPassword = false}) async {
    emit(const AuthState(checkCodeStatus: Status.loading));
    try {
      var res = await repo.checkCode(dto: dto);
      emit(state.copyWith(
          checkCodeStatus: Status.loaded, authenticationData: res.data));
      if (res.data.token != null && !fromForgetPassword) {
        await secureStorage.saveAccessToken(res.data.token!.accessToken);
        await box.saveOrUpdateUser(res.data.user);
      }
    } on CustomDioException catch (e) {
      emit(state.copyWith(e: e, checkCodeStatus: Status.failed));
    } catch (e) {
      emit(state.copyWith(checkCodeStatus: Status.failed));
    }
  }

  Future<void> changePassword(ChangePasswordDto dto) async {
    emit(const AuthState(changePassword: Status.loading));
    try {
      await repo.changePassword(dto: dto);
      emit(state.copyWith(changePassword: Status.loaded));
    } on CustomDioException catch (e) {
      emit(state.copyWith(e: e, changePassword: Status.failed));
    } catch (e) {
      emit(state.copyWith(changePassword: Status.failed));
    }
  }

  Future<void> signInWithTikTok() async {
    emit(state.copyWith(loginStatus: Status.loading));

    try {
      final code = await TikTokAuthService.signInWithTikTok();
      if (code != null) {
        // final response = await _authRepository.exchangeTikTokCode(code);
        emit(state.copyWith(loginStatus: Status.loaded));
      } else {
        emit(state.copyWith(loginStatus: Status.failed));
      }
    } catch (e) {
      emit(state.copyWith(loginStatus: Status.failed));
    }
  }

  Future<void> loginWithTwitter(TwitterLoginDto dto) async {
    emit(const AuthState(loginStatus: Status.loading));
    try {
      final result = await TwitterAuthService.signInWithTwitter();

      if (result != null) {
        log(result.toString());
        dto.fcmToken = await _getFcmToken();
        dto.providerToken = result;
        var res = await repo.twitterLogin(dto: dto);

        if (res.data.token != null) {
          await secureStorage.saveAccessToken(res.data.token!.accessToken);
          await box.saveOrUpdateUser(res.data.user);
        }
        emit(state.copyWith(
            loginStatus: Status.loaded, authenticationData: res.data));
      }
      // else if (result?.status == TwitterLoginStatus.cancelledByUser) {
      //   emit(state.copyWith(loginStatus: Status.failed));
      // }
      else {
        emit(state.copyWith(loginStatus: Status.failed));
      }
    } on DioException catch (e) {
      log(e.toString());
      emit(state.copyWith(loginStatus: Status.failed));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(loginStatus: Status.failed));
    }
  }

  Future<void> registerWithTwitter(TwitterLoginDto dto) async {
    emit(const AuthState(registerStatus: Status.loading));
    try {
      final result = await TwitterAuthService.signInWithTwitter();

      if (result != null) {
        log(result.toString());
        dto.fcmToken = await _getFcmToken();
        dto.providerToken = result;
        var res = await repo.twitterLogin(dto: dto);

        if (res.data.token != null) {
          await secureStorage.saveAccessToken(res.data.token!.accessToken);
          await box.saveOrUpdateUser(res.data.user);
        }
        emit(state.copyWith(
            registerStatus: Status.loaded, authenticationData: res.data));
      }
      // else if (result?.status == TwitterLoginStatus.cancelledByUser) {
      //   emit(state.copyWith(registerStatus: Status.failed));
      // }
      else {
        emit(state.copyWith(registerStatus: Status.failed));
      }
    } on CustomDioException catch (e) {
      log(e.toString());
      emit(state.copyWith(registerStatus: Status.failed, e: e));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(registerStatus: Status.failed));
    }
  }
}
