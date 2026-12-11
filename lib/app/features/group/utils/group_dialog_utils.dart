import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/app/features/group/view/group_screen.dart';
import 'package:tarouq/core/database/secure/secure_storage.dart';

class GroupSheetUtils {
  /// A duel tapped in a list. Someone signed in who isn't in it yet joins
  /// it as a viewer at once, no question asked (poets only get a seat by
  /// invitation); the home screen opens the duel
  /// when the join is done. Members, a kept seat, a finished pool duel and
  /// guests just open it.
  static Future<void> openDuel(BuildContext context, GroupModel group) async {
    final signedIn = await SecureStorage().hasAccessToken();
    if (!context.mounted) return;
    final inIt = group.hasPrivileges ||
        group.isJoined ||
        group.isGroupPoet ||
        group.isRequested ||
        // A finished pool duel is only watched: no joining.
        group.isFinishedPool ||
        // Our poet seat is kept: the server refuses a join.
        group.hasKeptPoetSeat;
    if (!signedIn || inIt) {
      context.go(GroupScreen.routeName, arguments: group.id);
      return;
    }
    context.read<GroupCubit>().joinGroup(group.id, role: "user");
  }
}
