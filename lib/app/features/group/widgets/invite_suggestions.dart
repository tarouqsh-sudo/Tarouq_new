import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/models/invite_suggestion.dart';
import 'package:tarouq/app/global/widgets/small_button.dart';
import 'package:tarouq/app/global/widgets/username_text.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/app_image.dart';

/// 35: the invite sheet's search. As the owner or a manager types (id,
/// @username or name), up to 10 matching users show, and each one that
/// can be invited as [role] has a "دعوة" button. Those already invited or
/// in the group are greyed out.
///
/// The picture and the name call [onOpenProfile]. [whenEmpty] shows while
/// nothing is typed.
class InviteSuggestions extends StatefulWidget {
  final int groupId;
  final InvitedUserRole role;
  final void Function(int userId) onOpenProfile;
  final Widget? whenEmpty;

  const InviteSuggestions({
    super.key,
    required this.groupId,
    required this.role,
    required this.onOpenProfile,
    this.whenEmpty,
  });

  @override
  State<InviteSuggestions> createState() => _InviteSuggestionsState();
}

class _InviteSuggestionsState extends State<InviteSuggestions> {
  final TextEditingController _ctrl = TextEditingController();
  Timer? _debounce;

  /// Bumped on every search; an answer for an older one is dropped, so a
  /// slow "ah" can't replace "ahm".
  int _searchId = 0;

  String _query = '';

  /// The query the shown [_results] answer.
  String? _answered;
  List<InviteSuggestion> _results = const [];
  bool _loading = false;
  final Set<int> _inviting = {};

  /// One line under the field: an error in red, a done invite in green.
  String? _notice;
  bool _noticeIsError = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    final q = text.trim();
    _debounce?.cancel();
    if (q == _query) return;
    setState(() {
      _query = q;
      _notice = null;
    });
    if (q.isEmpty) {
      // Nothing to ask: the server would answer [] anyway.
      _searchId++;
      setState(() {
        _results = const [];
        _answered = null;
        _loading = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 250), () => _search(q));
  }

  Future<void> _search(String q) async {
    final id = ++_searchId;
    setState(() => _loading = true);
    try {
      final rows = await context
          .read<GroupCubit>()
          .inviteSuggestions(widget.groupId, q, widget.role);
      if (!mounted || id != _searchId) return;
      setState(() {
        _results = rows;
        _answered = q;
        _loading = false;
      });
    } on CustomDioException catch (e) {
      if (!mounted || id != _searchId) return;
      final status = e.response?.statusCode;
      setState(() {
        _loading = false;
        // 429: keep the last list; the next keystroke tries again.
        if (status == 429) return;
        _noticeIsError = true;
        if (status == 403) {
          _results = const [];
          _answered = q;
          _notice = _serverMessage(e) ?? 'ليس لديك صلاحية';
        } else {
          _notice = 'تعذر البحث، حاول مرة أخرى';
        }
      });
    } catch (_) {
      if (!mounted || id != _searchId) return;
      setState(() {
        _loading = false;
        _noticeIsError = true;
        _notice = 'تعذر البحث، حاول مرة أخرى';
      });
    }
  }

  static String? _serverMessage(CustomDioException e) {
    final m = e.backendError?.message;
    return m != null && m.trim().isNotEmpty ? m : null;
  }

  Future<void> _invite(InviteSuggestion s) async {
    setState(() {
      _inviting.add(s.id);
      _notice = null;
    });
    final error = await context
        .read<GroupCubit>()
        .inviteUser(s.id, widget.groupId, widget.role);
    if (!mounted) return;
    setState(() {
      _inviting.remove(s.id);
      if (error == null) {
        // A later search returns them as invited too.
        _results = [
          for (final r in _results) r.id == s.id ? r.invited() : r,
        ];
        _noticeIsError = false;
        _notice = 'تم إرسال الدعوة إلى ${s.name}';
      } else {
        _noticeIsError = true;
        _notice = error;
      }
    });
  }

  void _clear() {
    _ctrl.clear();
    _onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final noMatch = _query.isNotEmpty &&
        !_loading &&
        _answered == _query &&
        _results.isEmpty &&
        _notice == null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SearchField(
          controller: _ctrl,
          loading: _loading,
          onChanged: _onChanged,
          onClear: _query.isEmpty ? null : _clear,
        ),
        if (_notice != null)
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(2.w, 1.h, 2.w, 0),
            child: Text(
              _notice!,
              style: Ts.bodySmall.copyWith(
                  fontSize: 14.sp,
                  color: _noticeIsError ? redColor : primaryColor),
            ),
          ),
        if (_query.isEmpty)
          widget.whenEmpty ?? const SizedBox.shrink()
        else if (noMatch)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 2.h),
            child: Text(
              'لا يوجد مستخدم بهذا الاسم أو المعرف',
              textAlign: TextAlign.center,
              style: Ts.bodySmall
                  .copyWith(fontSize: 14.sp, color: secondaryGrayColor),
            ),
          )
        else if (_results.isNotEmpty)
          Container(
            margin: EdgeInsets.only(top: 1.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            constraints: BoxConstraints(maxHeight: 34.h),
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.5.h),
              itemCount: _results.length,
              separatorBuilder: (_, __) =>
                  Divider(height: 1, color: Colors.grey.shade200),
              itemBuilder: (context, i) => _SuggestionRow(
                suggestion: _results[i],
                inviting: _inviting.contains(_results[i].id),
                onInvite: () => _invite(_results[i]),
                onOpenProfile: () => widget.onOpenProfile(_results[i].id),
              ),
            ),
          ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final bool loading;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;

  const _SearchField({
    required this.controller,
    required this.loading,
    required this.onChanged,
    this.onClear,
  });

  /// An id or @username (Latin, digits or @ first) reads left to right,
  /// so "@zeze" doesn't show as "zeze@"; Arabic stays right to left.
  static TextDirection _directionOf(String text) {
    final t = text.trimLeft();
    return t.isNotEmpty && RegExp(r'^[A-Za-z0-9@_.]').hasMatch(t)
        ? TextDirection.ltr
        : TextDirection.rtl;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: secondaryGrayColor),
          const SizedBox(width: 8),
          Expanded(
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) => TextField(
                controller: controller,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                textDirection: _directionOf(value.text),
                style:
                    Ts.bodySmall.copyWith(fontSize: 15.sp, color: blackColor),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: 'ابحث بالاسم أو @المعرف أو رقم الحساب',
                  hintStyle: Ts.bodySmall
                      .copyWith(fontSize: 14.sp, color: secondaryGrayColor),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: primaryColor),
              ),
            )
          else if (onClear != null)
            IconButton(
              tooltip: 'مسح',
              onPressed: onClear,
              icon: Icon(Icons.close_rounded, color: Colors.grey.shade600),
            ),
        ],
      ),
    );
  }
}

/// A matching user: picture, name and @username, then "دعوة", or
/// "تمت دعوته" / "عضو" greyed out.
class _SuggestionRow extends StatelessWidget {
  final InviteSuggestion suggestion;
  final bool inviting;
  final VoidCallback onInvite;
  final VoidCallback onOpenProfile;

  const _SuggestionRow({
    required this.suggestion,
    required this.inviting,
    required this.onInvite,
    required this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context) {
    final s = suggestion;
    final username = s.username;
    return Opacity(
      opacity: s.canInvite ? 1 : 0.55,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 0.9.h),
        child: Row(
          children: [
            GestureDetector(
              onTap: onOpenProfile,
              child: SizedBox.square(
                dimension: 40,
                child: AppCachedImage(
                    isCircular: true, radius: 20, url: s.image ?? ''),
              ),
            ),
            SizedBox(width: 3.w),
            Expanded(
              child: GestureDetector(
                onTap: onOpenProfile,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Ts.bodySmall.copyWith(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                          color: blackColor),
                    ),
                    if (username != null && username.isNotEmpty)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: UsernameText(username),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(width: 2.w),
            if (inviting)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: primaryColor),
                ),
              )
            else if (s.canInvite)
              SmallButton(title: 'دعوة', onPressed: onInvite)
            else
              _StateLabel(state: s.inviteState!),
          ],
        ),
      ),
    );
  }
}

class _StateLabel extends StatelessWidget {
  final String state;
  const _StateLabel({required this.state});

  @override
  Widget build(BuildContext context) {
    final (icon, text) = switch (state) {
      'invited' => (Icons.check_rounded, 'تمت دعوته'),
      'member' => (Icons.group_rounded, 'عضو'),
      _ => (Icons.block_rounded, 'غير متاح'),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: secondaryGrayColor),
          const SizedBox(width: 4),
          Text(
            text,
            style: Ts.bodySmall
                .copyWith(fontSize: 13.sp, color: secondaryGrayColor),
          ),
        ],
      ),
    );
  }
}
