import 'package:tarouq/app/features/group/models/group_model.dart';

/// A duel that just started, for the intro card.
class DuelIntro {
  /// In turn order.
  final List<GroupMember> poets;

  /// Who sings first.
  final int? firstPoetId;

  /// Verses each poet sings in a row: 2 in a two-poet duel, 1 with four.
  final int versesInARow;

  const DuelIntro({
    required this.poets,
    required this.firstPoetId,
    required this.versesInARow,
  });
}
