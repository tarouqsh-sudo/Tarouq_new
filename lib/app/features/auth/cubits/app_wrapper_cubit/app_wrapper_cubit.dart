import 'dart:async';
import 'dart:developer' as developer;

import 'package:equatable/equatable.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/database/boxes/user_box.dart';
import 'package:tarouq/core/services/socket_service.dart';
import 'package:tarouq/core/utils/dependencies.dart';
import 'package:tarouq/app/features/chats/cubits/chat_cubit.dart';
import '../../../../../core/database/boxes/preferences_box.dart';
import '../../../../../core/database/secure/secure_storage.dart';
import '../../models/dto models/logout_dto.dart';
import '../../repo/auth_repo.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tarouq/app/features/notifications/cubit/notifications_cubit.dart';
import 'package:tarouq/app/features/notifications/cubit/system_notifications_cubit.dart';
import 'package:tarouq/core/notifications/notifications_controller.dart';

part 'app_wrapper_cubit_state.dart';

class AppWrapperCubit extends Cubit<AppWrapperCubitState> {
  final SecureStorage? secureStorage;
  final AuthRepo repo;

  AppWrapperCubit({required this.secureStorage, required this.repo})
      : super(const AppWrapperCubitState());

  final Completer<void> _started = Completer<void>();

  /// Completes once [appStarted] has looked for a saved session, whatever
  /// it found. "No session" leaves the state `initial`, like before the
  /// check, so the splash waits for this rather than reading the state.
  Future<void> get started => _started.future;

  Future<void> appStarted() async {
    try {
      await _cleanIfFirstUseAfterUninstall();
      final hasAccessToken = await secureStorage!.hasAccessToken();
      if (!hasAccessToken) {
        emit(state.copyWith(userState: UserState.initial));
      } else {
        SocketService.instance.start();
        getIt<ChatCubit>().initializeSocket();
        emit(state.copyWith(userState: UserState.userAuthenticated));
      }
    } catch (error) {
      developer.log(error.toString());
      emit(state.copyWith(userState: UserState.userUnauthenticated));
    } finally {
      if (!_started.isCompleted) _started.complete();
    }
  }

  Future<void> clear({bool isLogout = false}) async {
    // Every request that fails with 401 (and the socket) ends up here; only
    // the first one logs out, so the user sees one "session expired" dialog.
    // A blocked account (41a) is already logged out.
    if (!isLogout &&
        (state.userState == UserState.userAuthLoading ||
            state.userState == UserState.userUnauthenticated ||
            state.userState == UserState.userAccountBlocked)) {
      return;
    }
    if (!isLogout) {
      emit(state.copyWith(userState: UserState.userAuthLoading));
    }
    await _clearSession();

    if (!isLogout) {
      emit(state.copyWith(userState: UserState.userUnauthenticated));
    } else {
      emit(state.copyWith(userState: UserState.userLoggingOutSuccess));
    }
  }

  /// 41a: an admin blocked the account (REST 403 `account_blocked`, or the
  /// socket). Log out like an expired session, then say why. Once: every
  /// request that fails the same way ends up here.
  Future<void> accountBlocked(String? reason) async {
    if (state.userState == UserState.userAccountBlocked) return;
    emit(state.copyWith(userState: UserState.userAuthLoading));
    await _clearSession();
    emit(AppWrapperCubitState(
        userState: UserState.userAccountBlocked, blockReason: reason));
  }

  /// Stops the socket and forgets the account on this device.
  Future<void> _clearSession() async {
    SocketService.instance.stop();
    // Unsent messages and chat state belong to the old account.
    await getIt<ChatCubit>().clearSession();
    getIt<NotificationsCubit>().clear();
    getIt<SystemNotificationsCubit>().clear();
    await NotificationsController.setBadge(0);
    await secureStorage!.deleteAll();
    await PreferencesBox(Hive.box(PreferencesBox.boxName)).box.clear();
    await UserBox(Hive.box(UserBox.boxName)).box.clear();
  }

  Future<void> logout(LogoutDto dto) async {
    emit(
        const AppWrapperCubitState(userState: UserState.userLoggingOutLoading));
    try {
      // Close the socket before the token is revoked.
      SocketService.instance.stop();
      dto.fcmToken = await FirebaseMessaging.instance.getToken();
      await repo.logout(dto: dto);
      await clear(isLogout: true);
    } on CustomDioException catch (e) {
      _resumeSession();
      _failed(e);
    } catch (e) {
      _resumeSession();
      _failed(null);
    }
  }

  /// The logout failed, so the user is still logged in: reopen the socket
  /// that was closed before the request.
  void _resumeSession() {
    SocketService.instance.start();
    getIt<ChatCubit>().initializeSocket();
  }

  /// A logout or account deletion that failed: report it (the app shows
  /// the error), then go back to logged in, so what needs a logged-in user
  /// (the logout button, comment actions) shows again. A new state, so the
  /// error doesn't stay behind for a later dialog.
  void _failed(CustomDioException? error) {
    emit(AppWrapperCubitState(
        userState: UserState.userLoggingOutFailed, error: error));
    emit(const AppWrapperCubitState(userState: UserState.userAuthenticated));
  }

  void userAuthenticated() {
    // A new token: the socket reconnects with it.
    SocketService.instance.start();
    getIt<ChatCubit>().initializeSocket();
    emit(state.copyWith(userState: UserState.userAuthenticated));
  }

  void forceUpdate() {
    emit(state.copyWith(userState: UserState.userForceUpdate));
  }

  Future<void> deleteAccount() async {
    emit(
        const AppWrapperCubitState(userState: UserState.userLoggingOutLoading));
    try {
      await repo.deleteAccount();
      await clear(isLogout: true);
    } on CustomDioException catch (e) {
      _failed(e);
    } catch (e) {
      _failed(null);
    }
  }

//helpful for ios as it depends on keyChain and not deleted when user uninstall the app
  Future<void> _cleanIfFirstUseAfterUninstall() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('first_run') ?? true) {
      await secureStorage!.deleteAll();
      await prefs.setBool('first_run', false);
    }
  }
}
