import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/group/repo/group_socket_repo.dart';
import 'package:tarouq/app/features/pool/cubit/pool_cubit.dart';
import 'package:tarouq/app/features/profile/models/switch_role_model.dart';
import 'package:tarouq/app/features/profile/repo/profile_repo.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/boxes/user_box.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/dependencies.dart';

class SwitchRoleState extends Equatable {
  final Status status;
  final SwitchRoleResult? result;
  final CustomDioException? error;

  /// After a 409 (the account already has that role): the fresh profile,
  /// since the cached role was out of date.
  final UserModel? refreshedUser;

  const SwitchRoleState(
      {this.status = Status.initial,
      this.result,
      this.error,
      this.refreshedUser});

  @override
  List<Object?> get props => [status, result, error, refreshedUser];
}

/// `POST /profile/switch-role`. The server takes nobody out of a duel or
/// the pool queue, so switching to user leaves both first.
class SwitchRoleCubit extends Cubit<SwitchRoleState> {
  final ProfileRepo repo;
  final UserBox box;

  SwitchRoleCubit(this.repo, this.box) : super(const SwitchRoleState());

  Future<void> switchRole(SwitchRoleDto dto) async {
    emit(const SwitchRoleState(status: Status.loading));
    try {
      if (dto.role == AccountRole.user) await _leavePoetPlaces();
      final result = await repo.switchRole(dto);
      await box.saveOrUpdateUser(result.user);
      emit(SwitchRoleState(status: Status.loaded, result: result));
    } on CustomDioException catch (e) {
      emit(SwitchRoleState(
          status: Status.failed,
          error: e,
          refreshedUser: e.errorType == ErrorType.conflict
              ? await _refreshProfile()
              : null));
    } catch (e) {
      log('switch role: $e');
      emit(const SwitchRoleState(status: Status.failed));
    }
  }

  Future<UserModel?> _refreshProfile() async {
    try {
      final user = await repo.fetchProfile();
      await box.saveOrUpdateUser(user);
      return user;
    } catch (e) {
      log('switch role: profile refresh failed: $e');
      return null;
    }
  }

  /// In the pool queue or subscribed to a duel (as poet or host).
  bool get inPoetPlace =>
      getIt<PoolCubit>().state.phase != PoolPhase.idle ||
      getIt<GroupSocketRepo>().subscribedRole != null;

  Future<void> _leavePoetPlaces() async {
    final pool = getIt<PoolCubit>();
    if (pool.state.phase != PoolPhase.idle) await pool.leave();
    final group = getIt<GroupSocketRepo>();
    if (group.subscribedRole != null) group.groupUnsubscribe();
  }
}
