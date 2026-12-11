import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/view/group_screen.dart';
import 'package:tarouq/app/features/notifications/view/tabs/poet_request_tab/cubit/poet_request_cubit.dart';
import 'package:tarouq/app/features/notifications/view/tabs/poet_request_tab/model/poet_request_model.dart';
import 'package:tarouq/app/features/profile/utils/open_profile.dart';
import 'package:tarouq/app/global/widgets/paginated_list_view.dart';
import 'package:tarouq/app/global/widgets/small_button.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/app_image.dart';
import 'package:tarouq/core/utils/date_util.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/base_states/base_states.dart';

class PoetRequestTab extends StatefulWidget {
  const PoetRequestTab({super.key});

  @override
  State<PoetRequestTab> createState() => _PoetRequestTabState();
}

class _PoetRequestTabState extends State<PoetRequestTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // A refused answer (e.g. 403: not the invited person, or not the owner
    // or a manager) rolls the row back; show the server's reason.
    return BlocListener<PoetRequestCubit, PoetRequestState>(
      listenWhen: (a, b) =>
          a.requestRespondStatus != b.requestRespondStatus && b.requestRespondStatus == Status.failed,
      listener: (context, state) => AppDialogs.failedDialog(context,
          networkError: state.error,
          contentText: 'تعذر إرسال الرد، حاول مرة أخرى'),
      child: _list(),
    );
  }

  Widget _list() {
    return BlocBuilder<PoetRequestCubit, PoetRequestState>(
        builder: (context, state) {
      return PaginatedList<PoetRequestModel>(
        state: state,
        withRefresh: true,
        physics: AlwaysScrollableScrollPhysics(),
        onFetch: ({bool refresh = false}) => context
            .read<PoetRequestCubit>()
            .fetchPoetRequests(refresh: refresh),
        itemBuilder: (_, request, index) => Card(
          elevation: 0,
          color: Colors.transparent,
          margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
          child: ListTile(
            isThreeLine: true,
            // The poet's picture and the sentence with their name open
            // their profile.
            leading: GestureDetector(
              onTap: () => openUserProfile(
                  context, request.user?.id ?? request.userId),
              child:
                  AppCachedImage(isCircular: true, url: request.user?.image),
            ),
            title: Row(
              children: [
                Texts.headlineMedium("طلب انضمام شاعر للمجموعة"),
                const Spacer(),
                Texts.small(getTimeAgo(request.createdAt!),
                    fontFamily: AppConstants.appfontFamily2),
              ],
            ),
            dense: true,
            contentPadding: const EdgeInsets.all(0),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => openUserProfile(
                      context, request.user?.id ?? request.userId),
                  child: Texts.small(
                      "طلب الشاعر ${request.user?.name} الانضمام إلى مجموعة ${request.group!.name} كشاعر",
                      color: secondaryGrayColor,
                      fontFamily: AppConstants.appfontFamily2),
                ),
                switch (request.status) {
                  FollowStatus.requested => Row(
                      children: [
                        SmallButton(
                            title: 'رفض',
                            onPressed: () => context
                                .read<PoetRequestCubit>()
                                .handleRespondToRequest(request.groupId!, false,
                                    request.role, request.user!.id),
                            primaryStyle: false),
                        SizedBox(width: 2.w),
                        SmallButton(
                            title: 'قبول',
                            onPressed: () => context
                                .read<PoetRequestCubit>()
                                .handleRespondToRequest(request.groupId!, true,
                                    request.role, request.user!.id)),
                      ],
                    ),
                  FollowStatus.accepted => SmallButton(
                      title: 'تم قبول الطلب ',
                      onPressed: () => {},
                      primaryStyle: false,
                      withBorder: true),
                  FollowStatus.rejected => SmallButton(
                      title: 'تم رفض الطلب',
                      onPressed: () => (),
                      primaryStyle: false,
                      withBorder: true),
                  FollowStatus.pending => SmallButton(
                      title: 'تمت دعوة الشاعر',
                      onPressed: () => (),
                      primaryStyle: false,
                      withBorder: true),
                },
              ],
            ),
          ),
        ),
      );
    });
  }
}
