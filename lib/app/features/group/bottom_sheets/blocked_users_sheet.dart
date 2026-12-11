import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/bottom_sheets/comment_bottom_sheet.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/models/group_block.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/core/utils/date_util.dart';

/// 41a/41b: the people this duel's hosts blocked, for a host to let them
/// back in. They block from a comment or a poet's seat (long press).
class BlockedUsersSheet extends StatefulWidget {
  const BlockedUsersSheet({super.key});

  @override
  State<BlockedUsersSheet> createState() => _BlockedUsersSheetState();
}

class _BlockedUsersSheetState extends State<BlockedUsersSheet> {
  late Future<List<GroupBlock>> _blocks;
  final Set<int> _unblocking = {};

  @override
  void initState() {
    super.initState();
    _blocks = context.read<GroupCubit>().fetchBlocks();
  }

  void _reload() =>
      setState(() => _blocks = context.read<GroupCubit>().fetchBlocks());

  Future<void> _unblock(GroupBlock block) async {
    setState(() => _unblocking.add(block.userId));
    final error = await context.read<GroupCubit>().unblockUser(block.userId);
    if (!mounted) return;
    setState(() => _unblocking.remove(block.userId));
    AppSnackbars.showSnackBar(
        context,
        error ?? 'تم إلغاء حظر ${block.name}',
        error == null ? primaryColor : redColor);
    if (error == null) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: 70.h, minHeight: 30.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 1.h),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(4.w, 0.6.h, 1.w, 0.2.h),
              child: Row(
                children: [
                  const Icon(Icons.block_rounded, color: primaryColor, size: 22),
                  SizedBox(width: 2.w),
                  Text(
                    'المحظورون',
                    style: Ts.bodySmall.copyWith(
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w700,
                        color: blackColor),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'إغلاق',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            Divider(height: 1, thickness: 1, color: Colors.grey.shade200),
            Flexible(
              child: FutureBuilder<List<GroupBlock>>(
                future: _blocks,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(
                          child: CircularProgressIndicator(color: primaryColor)),
                    );
                  }
                  if (snapshot.hasError) {
                    return _Message(
                      text: 'تعذر تحميل القائمة',
                      action: TextButton(
                          onPressed: _reload,
                          child: const Text('إعادة المحاولة')),
                    );
                  }
                  final blocks = snapshot.data ?? const [];
                  if (blocks.isEmpty) {
                    // A pool duel's poets can't be blocked (52a).
                    final pool =
                        context.read<GroupCubit>().state.group?.isPool == true;
                    return _Message(
                      text: 'لا يوجد محظورون في هذه المحاورة',
                      hint: pool
                          ? 'لحظر مستمع اضغط مطولاً على تعليقه.'
                          : 'لحظر شخص اضغط مطولاً على تعليقه أو على مقعده إن كان شاعراً.',
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    padding: EdgeInsets.symmetric(vertical: 1.h),
                    itemCount: blocks.length,
                    separatorBuilder: (_, __) => Divider(
                        height: 1, indent: 4.w, color: Colors.grey.shade200),
                    itemBuilder: (_, i) => _BlockTile(
                      block: blocks[i],
                      busy: _unblocking.contains(blocks[i].userId),
                      onUnblock: () => _unblock(blocks[i]),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BlockTile extends StatelessWidget {
  const _BlockTile(
      {required this.block, required this.busy, required this.onUnblock});

  final GroupBlock block;
  final bool busy;
  final VoidCallback onUnblock;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (block.blockedByName != null) 'حظره ${block.blockedByName}',
      if (block.createdAt != null) getTimeAgo(block.createdAt!.toLocal()),
    ].join(' · ');
    return ListTile(
      leading: CommentAvatar(url: block.image ?? '', radius: 20),
      title: Text(block.name,
          style: Ts.bodySmall.copyWith(
              fontSize: 15.sp, fontWeight: FontWeight.w600, color: blackColor)),
      subtitle: details.isEmpty
          ? null
          : Text(details,
              style: Ts.bodySmall
                  .copyWith(fontSize: 12.sp, color: Colors.grey.shade600)),
      trailing: busy
          ? const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: primaryColor))
          : TextButton(
              onPressed: onUnblock,
              style: TextButton.styleFrom(
                foregroundColor: primaryColor,
                shape: StadiumBorder(
                    side: BorderSide(color: primaryColor.withOpacity(0.35))),
                visualDensity: VisualDensity.compact,
              ),
              child: Text('إلغاء الحظر',
                  style: Ts.bodySmall.copyWith(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: primaryColor)),
            ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.hint, this.action});

  final String text;
  final String? hint;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text,
              textAlign: TextAlign.center,
              style: Ts.bodySmall.copyWith(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700)),
          if (hint != null) ...[
            SizedBox(height: 1.h),
            Text(hint!,
                textAlign: TextAlign.center,
                style: Ts.bodySmall
                    .copyWith(fontSize: 13.sp, color: Colors.grey.shade600)),
          ],
          if (action != null) action!,
        ],
      ),
    );
  }
}
