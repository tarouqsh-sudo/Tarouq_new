import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/auth/view/auth_redirect_screen.dart';
import 'package:tarouq/app/features/poets/cubit/poets_list_cubit.dart';
import 'package:tarouq/app/features/profile/utils/open_profile.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/follow_button.dart';
import 'package:tarouq/app/global/widgets/paginated_list_view.dart';
import 'package:tarouq/app/global/widgets/shimmer_loading.dart';
import 'package:tarouq/core/database/models/user_model.dart';

import '../../../../core/styles/style.dart';
import '../../../global/widgets/card_with_buttons.dart';
import '../../../global/widgets/our_appbar.dart';
import '../../../global/widgets/small_button.dart';
import '../../../global/widgets/texts.dart';
import '../model/poets_list_model.dart';

class AllPoetsScreen extends StatefulWidget {
  static const String routeName = '/AllPoetsScreen';

  const AllPoetsScreen({super.key});

  @override
  State<AllPoetsScreen> createState() => _AllPoetsScreenState();
}

class _AllPoetsScreenState extends State<AllPoetsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    context.read<PoetsListCubit>().fetchPoetsList(refresh: true);
    super.initState();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleSearch(String query) {
    context.read<PoetsListCubit>().searchPoets(query);
  }

  void _clearSearch() {
    _searchController.clear();
    context.read<PoetsListCubit>().searchPoets('');
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      customAppbar: OurAppBar(
        currentTab: 'poets',
        onSearch: _handleSearch,
        onClear: _clearSearch,
        controller: _searchController,
      ),
      withNavBar: true,
      withAppbar: true,
      withGradientBackground: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
            child: Texts.headlineLarge("جميع الشعراء المميزين",
                color: primaryColor),
          ),
          Expanded(
            child: BlocBuilder<PoetsListCubit, PoetsListState>(
              builder: (context, state) {
                return PaginatedList<UserModel>(
                  state: state,
            physics: AlwaysScrollableScrollPhysics(),      
                  onFetch: ({bool refresh = false}) => context
                      .read<PoetsListCubit>()
                      .fetchPoetsList(refresh: refresh),
                  itemBuilder: (_, user, index) => CardWithButtons(
                    title: user.name,
                    subtitle: user.poet!.biography ?? '',
                    imageUrl: user.image ?? '',
                    presenceUserId: user.id.toString(),
                    initialOnline: user.isOnline,
                    username: user.username,
                    subtitleColor: primaryColor,
                    withMask: true,
                    // The picture and the name open the profile too.
                    onTap: () => openUserProfile(context, user.id),
                    thirdLineWidget: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 2.w),
                      child: Row(
                        children: [
                          SmallButton(
                              withBorder: true,
                              title: 'عرض الملف الشخصي',
                              onPressed: () =>
                                  openUserProfile(context, user.id),
                              primaryStyle: false),
                          const Spacer(),
                          FollowButton(
                              onPressed: () => context
                                  .read<PoetsListCubit>()
                                  .toggleFollow(user.id),
                              followStatus: user.status!)
                        ],
                      ),
                    ),
                  ),
                  loadingWidget: FadeInUp(
                    child: ShimmerWidget(
                        type: ShimmerType.verticalList,
                        width: 70.w,
                        height: 15.h),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
