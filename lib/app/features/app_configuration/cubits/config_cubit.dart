import 'dart:developer';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/app_configuration/repo/config_repo.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:equatable/equatable.dart';
import '../models/config_model.dart';

part 'config_state.dart';

class ConfigCubit extends Cubit<ConfigState> {
  final ConfigRepo configRepo;

  ConfigCubit({required this.configRepo}) : super(const ConfigState());

  Future<void> fetchConfig() async {
    emit(state.copyWith(configStatus: Status.loading));
    try {
      var config = await configRepo.fetchConfig();
      emit(state.copyWith(configStatus: Status.loaded, config: config));
    } on CustomDioException catch (e) {
      emit(state.copyWith(configStatus: Status.failed, configError: e));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(configStatus: Status.failed));
    }
  }
}
