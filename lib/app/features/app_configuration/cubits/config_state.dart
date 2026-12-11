part of 'config_cubit.dart';

class ConfigState extends Equatable {
  final ConfigModel? config;
  final Status configStatus;
  final CustomDioException? configError;

  const ConfigState({
    this.config,
    this.configStatus = Status.initial,
    this.configError,
  });

  @override
  List<Object?> get props => [config, configStatus, configError];

  ConfigState copyWith({
    ConfigModel? config,
    Status? configStatus,
    CustomDioException? configError,
  }) {
    return ConfigState(
      config: config ?? this.config,
      configStatus: configStatus ?? this.configStatus,
      configError: configError ?? this.configError,
    );
  }
}
