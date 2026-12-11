import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/app/features/group/models/group_status.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';

/// A host moves the duel on: start or resume it (the top bar's gold
/// button), or stop it (the button over the seats while it's live). A finished duel has no next status.
void changeDuelStatus(BuildContext context, GroupModel group) {
  final cubit = context.read<GroupCubit>();
  final next = switch (group.status) {
    GroupStatus.not_started || GroupStatus.stopped => 'started',
    GroupStatus.started => 'stopped',
    GroupStatus.finished => null,
  };
  if (next == null) return;
  // A start needs exactly the group's poet count, all connected: say who
  // it waits for.
  if (next == 'started' && !cubit.canStart) {
    AppSnackbars.showSnackBar(
        context,
        cubit.startBlockReason ??
            'يجب أن يتصل ${group.requiredPoets} شعراء لبدء المحاورة',
        primaryColor);
    return;
  }
  // A manual stop sends the turn back to the first poet (guide 05 §3.8):
  // confirm it first.
  if (next == 'stopped') {
    AppDialogs.generalDialog(
      context,
      title: 'إيقاف المحاورة؟',
      contentText: 'سيعود الدور إلى الشاعر الأول عند الاستئناف.',
      firstButtonText: 'نعم، إيقاف',
      firstButtonFunc: () {
        context.pop();
        cubit.changeGroupStatus(group.id, next);
      },
      secondButtonText: 'لا',
      secondButtonFunc: () => context.pop(),
    );
    return;
  }
  cubit.changeGroupStatus(group.id, next);
}

/// 42a: the host skips the active poet's turn, after confirming. The seats
/// move on when the room hears the skip (`turn:changed`), not from the ack.
void confirmSkipTurn(BuildContext context) {
  final cubit = context.read<GroupCubit>();
  final active = cubit.state.activePoetId;
  final mine = active == cubit.currentUserId;
  final name = active == null
      ? 'الشاعر'
      : (cubit.getActivePoet(active)?.userName ?? 'الشاعر');
  final recording = active != null && cubit.recordingStateOf(active) != null;
  AppDialogs.generalDialog(
    context,
    title: mine ? 'تخطّي دورك؟' : 'تخطّي دور $name؟',
    contentText: !recording
        ? 'سينتقل الدور إلى الشاعر التالي.'
        : mine
            ? 'سيُحذف تسجيلك وينتقل الدور إلى الشاعر التالي.'
            : '$name يسجّل الآن. سيُحذف تسجيله وينتقل الدور إلى الشاعر التالي.',
    firstButtonText: 'تخطّي',
    secondButtonText: 'إلغاء',
    firstButtonFunc: () async {
      context.pop();
      final error = await cubit.skipTurn();
      if (error != null && context.mounted) {
        AppSnackbars.showSnackBar(context, error, redColor);
      }
    },
  );
}
