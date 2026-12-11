import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/models/join_request.dart';
import 'package:tarouq/app/features/profile/utils/open_profile.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';

/// The poets asking to perform in this duel, for its hosts (30a): a card
/// each, with the poet's full name, to accept or reject without leaving the
/// room. It follows the live list, so a request another host answers goes
/// from here too, and the sheet closes once none is left.
class JoinRequestsBottomSheet extends StatefulWidget {
  const JoinRequestsBottomSheet({super.key});

  @override
  State<JoinRequestsBottomSheet> createState() =>
      _JoinRequestsBottomSheetState();
}

class _JoinRequestsBottomSheetState extends State<JoinRequestsBottomSheet> {
  late final GroupCubit _cubit = context.read<GroupCubit>();

  /// Requests being answered: their buttons wait for the server.
  final _busy = <int>{};

  @override
  void initState() {
    super.initState();
    _cubit.joinRequests.addListener(_closeWhenEmpty);
  }

  @override
  void dispose() {
    _cubit.joinRequests.removeListener(_closeWhenEmpty);
    super.dispose();
  }

  /// Nothing left to answer: close. Not while an answer from here is on its
  /// way (its dialog needs this sheet: it is shown, and closed, through its
  /// context), and not while a dialog is on top (that pop would close the
  /// dialog instead).
  void _closeWhenEmpty() {
    if (!mounted || _busy.isNotEmpty || _cubit.joinRequests.value.isNotEmpty) {
      return;
    }
    if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.of(context).pop();
  }

  Future<void> _answer(JoinRequest request, {required bool accept}) async {
    setState(() => _busy.add(request.requestId));
    final error = await _cubit.answerJoinRequest(request, accept: accept);
    if (!mounted) return;
    setState(() => _busy.remove(request.requestId));
    if (error != null) {
      await AppDialogs.failedDialog(context,
          title: 'تنبيه', contentText: error, buttonText: 'حسناً');
    }
    _closeWhenEmpty();
  }

  @override
  Widget build(BuildContext context) {
    return BottomSheet(
      constraints: BoxConstraints(minHeight: 30.h, maxHeight: 75.h),
      onClosing: () {},
      builder: (context) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color.fromRGBO(172, 198, 196, 0.01).withOpacity(.1),
              const Color(0xff135D59).withOpacity(0.5),
            ],
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
            child: ValueListenableBuilder<List<JoinRequest>>(
              valueListenable: _cubit.joinRequests,
              builder: (context, requests, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: 2.h),
                  Row(
                    children: [
                      Expanded(child: Texts.medium('طلبات الانضمام كشاعر')),
                      if (requests.isNotEmpty)
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 2.5.w, vertical: 0.3.h),
                          decoration: BoxDecoration(
                            color: primaryColor,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${requests.length}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 0.5.h),
                  Texts.xSmall(
                    'المقبول ينضم إلى شعراء المحاورة وأنت فيها',
                    color: Colors.grey.shade700,
                  ),
                  SizedBox(height: 1.5.h),
                  if (requests.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 3.h),
                      child: Center(
                        child: Texts.small('لا توجد طلبات حالياً'),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: requests.length,
                        itemBuilder: (context, i) => _card(requests[i]),
                      ),
                    ),
                  SizedBox(height: 1.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// One request: the poet in full, then accept / reject across the card.
  Widget _card(JoinRequest request) {
    final busy = _busy.contains(request.requestId);
    final name = request.poetName.trim().isEmpty
        ? 'شاعر'
        : request.poetName.trim();
    return Container(
      margin: EdgeInsets.only(bottom: 1.h),
      padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.2.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: secondaryColor.withOpacity(.35)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // The picture and the name open the poet's profile; the
              // sheet stays open underneath to answer after.
              GestureDetector(
                onTap: () => openUserProfile(context, request.poetId),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: secondaryColor.withOpacity(.35),
                  foregroundImage: request.poetImage == null
                      ? null
                      : NetworkImage(request.poetImage!),
                  child: Text(
                    name.characters.first,
                    style: const TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 15),
                  ),
                ),
              ),
              SizedBox(width: 2.5.w),
              Expanded(
                child: GestureDetector(
                  onTap: () => openUserProfile(context, request.poetId),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // The whole name: it wraps, it is never cut.
                      Text(
                        name,
                        style: Ts.bodySmall.copyWith(
                            color: blackColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 14),
                      ),
                      Texts.xSmall('يطلب الانضمام كشاعر',
                          color: Colors.grey.shade600),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 1.h),
          SizedBox(
            height: 36,
            child: busy
                ? const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: primaryColor),
                    ),
                  )
                : Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _answer(request, accept: true),
                          icon: const Icon(Icons.check_rounded, size: 16),
                          label: const Text('قبول'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: const Size.fromHeight(36),
                            padding: EdgeInsets.zero,
                            textStyle: Ts.bodySmall.copyWith(
                                fontWeight: FontWeight.w700, fontSize: 13),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                      SizedBox(width: 2.5.w),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _answer(request, accept: false),
                          icon: const Icon(Icons.close_rounded, size: 16),
                          label: const Text('رفض'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red.shade600,
                            side: BorderSide(color: Colors.red.shade400),
                            minimumSize: const Size.fromHeight(36),
                            padding: EdgeInsets.zero,
                            textStyle: Ts.bodySmall.copyWith(
                                fontWeight: FontWeight.w700, fontSize: 13),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
