import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/features/themes/repo/theme_repo.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/boxes/user_box.dart';
import 'package:tarouq/core/database/models/user_model.dart';

part 'theme_state.dart';

class ThemeCubit extends Cubit<ThemeState> {
  final ThemeRepo repo;
  final UserBox userBox;
  ThemeCubit(this.repo, this.userBox) : super(const ThemeState());

  Future<void> fetchThemeDetails() async {
    emit(state.copyWith(status: Status.loading, buyStatus: Status.initial));
    try {
      final themeDetails = await repo.fetchThemeDetail();
      emit(state.copyWith(status: Status.loaded, themeDetails: themeDetails));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(
          status: Status.failed, e: e is CustomDioException ? e : null));
    }
  }

  Future<void> switchToPaidTheme(int themeId, int groupId) async {
    emit(state.copyWith(buyStatus: Status.loading));
    try {
      await repo.switchToPaidTheme(themeId, groupId);
      emit(state.copyWith(buyStatus: Status.loaded));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(
          buyStatus: Status.failed, e: e is CustomDioException ? e : null));
    }
  }
}
