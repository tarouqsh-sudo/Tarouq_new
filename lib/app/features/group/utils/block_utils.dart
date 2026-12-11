import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';

/// 41a: a duel's host blocks someone (from a comment or a poet's seat).
class GroupBlockUtils {
  GroupBlockUtils._();

  /// Asks first: the person leaves the duel at once and can't come back
  /// until a host unblocks them.
  static void confirmBlock(BuildContext context,
      {required int userId, required String name}) {
    final cubit = context.read<GroupCubit>();
    final who = name.trim().isEmpty ? 'هذا المستخدم' : name.trim();
    AppDialogs.generalDialog(
      context,
      title: 'حظر من المحاورة',
      contentText:
          'سيخرج $who من المحاورة ولن يستطيع العودة إليها حتى يُلغى الحظر.',
      firstButtonText: 'حظر',
      secondButtonText: 'إلغاء',
      firstButtonFunc: () async {
        context.pop();
        final error = await cubit.blockUser(userId);
        if (!context.mounted) return;
        AppSnackbars.showSnackBar(context, error ?? 'تم حظر $who',
            error == null ? primaryColor : redColor);
      },
    );
  }
}
