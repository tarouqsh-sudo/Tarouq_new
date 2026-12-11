enum GroupStatus {
  not_started,
  started,
  stopped,
  finished;

  factory GroupStatus.fromString(String status) {
    return GroupStatus.values.firstWhere(
      (e) => e.toString().split('.').last == status,
      orElse: () => GroupStatus.not_started,
    );
  }
}