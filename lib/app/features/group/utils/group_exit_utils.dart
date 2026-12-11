import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/app/features/group/models/group_status.dart';
import 'package:tarouq/app/features/group/view/group_screen.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/navigation/route_observer.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';

class GroupExitUtils {
  /// Opens duel [groupId] from outside its screen, like a notification tap.
  /// The app has one GroupCubit, and two duel screens in the stack break
  /// each other, so from a duel this first goes back to its screen. The
  /// same duel is reloaded there; another one replaces it, after the usual
  /// leave dialog when the user takes part in the open duel.
  static Future<void> openDuel(NavigatorState navigator, int groupId) async {
    var onDuel = false;
    if (AppRouteObserver.isOnGroupScreen) {
      navigator.popUntil((route) {
        onDuel = route.settings.name == GroupScreen.routeName;
        return onDuel || route.isFirst;
      });
    }
    if (!onDuel) {
      navigator.pushNamed(GroupScreen.routeName, arguments: groupId);
      return;
    }
    final context = navigator.context;
    final cubit = context.read<GroupCubit>();
    final group = cubit.state.group;
    if (group?.id == groupId) {
      cubit.fetchGroupDetail(groupId);
      return;
    }
    final takesPart = group != null &&
        (group.isCreator ||
            group.isGroupPoet ||
            group.isManager ||
            group.isJoined);
    if (takesPart) {
      await showExitConfirmationDialog(context, group,
          destinationScreen: GroupScreen.routeName, arguments: groupId);
    } else {
      navigator.pushReplacementNamed(GroupScreen.routeName,
          arguments: groupId);
    }
  }

  /// A poet of a running duel who leaves the room is taken out of it, which
  /// stops the duel for everyone (a pool duel ends instead: its own text).
  static bool leavingStopsDuel(GroupModel group) =>
      group.isGroupPoet &&
      !group.isPool &&
      group.status == GroupStatus.started;

  /// Shows a confirmation dialog before leaving a group
  /// Returns true if user confirmed exit, false otherwise
  static Future<bool> showExitConfirmationDialog(
    BuildContext context,
    GroupModel group, {
    String? destinationScreen,
    dynamic arguments,
  }) async {
    // The owner keeps the group, and a performing owner (25b) keeps their
    // poet seat: POST /groups/leave would give the seat up. Like the back
    // button, the owner only leaves the live channel.
    if (group.isCreator) {
      // A performing owner in a running duel: say what leaving does first.
      if (leavingStopsDuel(group)) {
        var leave = false;
        await AppDialogs.generalDialog(
          context,
          title: "مغادرة المحاورة؟",
          contentText: "خروجك من الغرفة سيوقف المحاورة لجميع الحضور.",
          firstButtonText: "نعم، خروج",
          secondButtonText: "البقاء",
          firstButtonFunc: () {
            leave = true;
            context.pop();
          },
          secondButtonFunc: () => context.pop(),
        );
        if (!leave || !context.mounted) return false;
      }
      await context.read<GroupCubit>().leaveGroupChannel();
      if (!context.mounted) return true;
      destinationScreen != null
          ? context.go(destinationScreen,
              arguments: arguments, replacement: true)
          : context.pop();
      return true;
    }
    bool result = false;
    await AppDialogs.generalDialog(
      context,
      title: "تنبيه",
      // Leaving a live pool duel ends it for everyone (not once it ended).
      contentText: group.isPool && group.isGroupPoet && !group.isFinishedPool
          ? "خروجك سينهي المحاورة لجميع الشعراء. هل تريد الخروج؟"
          : leavingStopsDuel(group)
              ? "خروجك سيوقف المحاورة لجميع الحضور. هل تريد الخروج؟"
              : "هل تريد الخروج من المحاورة؟",
      firstButtonText: "نعم",
      secondButtonText: "لا",
      firstButtonFunc: () {
        context.read<GroupCubit>().leaveGroup(group.id,
            destinationScreen: destinationScreen, arguments: arguments);
        result = true;
        context.pop();
      },
      secondButtonFunc: () {
        context.pop();
        result = false;
      },
    );
    return result;
  }

  /// Leaves group without confirmation (used for conversation navigation)
  static void leaveGroupWithoutConfirmation(
    BuildContext context,
    int groupId,
  ) {
    try {
      context.read<GroupCubit>().leaveGroup(groupId);
    } catch (e) {
      log('Error leaving group: $e');
    }
  }
}
