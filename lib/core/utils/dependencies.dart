import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:tarouq/app/features/app_configuration/cubits/config_cubit.dart';
import 'package:tarouq/app/features/app_configuration/repo/config_repo.dart';
import 'package:tarouq/app/features/auth/cubits/auth_cubit/auth_cubit.dart';
import 'package:tarouq/app/features/chats/cubits/chat_cubit.dart';
import 'package:tarouq/app/features/pool/cubit/pool_cubit.dart';
import 'package:tarouq/app/features/pool/repo/pool_repo.dart';
import 'package:tarouq/app/features/chats/repo/chat_socket_repo.dart';
import 'package:tarouq/app/features/followers_and_following/cubit/followers_and_following_cubit.dart';
import 'package:tarouq/app/features/followers_and_following/repo/followers_and_following_repo.dart';
import 'package:tarouq/app/features/gifts/cubit/gifts_cubit.dart';
import 'package:tarouq/app/features/gifts/repo/gifts_repo.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/repo/group_repo.dart';
import 'package:tarouq/app/features/group/repo/group_socket_repo.dart';
import 'package:tarouq/app/features/home/repo/home_repo.dart';
import 'package:tarouq/app/features/home/view/tabs/all_groups_tab/cubit/group_list_cubit.dart';
import 'package:tarouq/app/features/home/view/tabs/posts_tab/cubit/posts_list_cubit.dart';
import 'package:tarouq/app/features/notifications/repo/notifications_repo.dart';
import 'package:tarouq/app/features/notifications/view/tabs/invite_notification_tab/cubit/invite_notification_cubit.dart';
import 'package:tarouq/app/features/notifications/view/tabs/poet_request_tab/cubit/poet_request_cubit.dart';
import 'package:tarouq/app/features/notifications/cubit/notifications_cubit.dart';
import 'package:tarouq/app/features/notifications/cubit/system_notifications_cubit.dart';
import 'package:tarouq/app/features/on_boarding/cubit/on_boarding_cubit.dart';
import 'package:tarouq/app/features/home/cubit/home_cubit.dart';
import 'package:tarouq/app/features/packages/cubit/packages_cubit.dart';
import 'package:tarouq/app/features/packages/repo/packages_repo.dart';
import 'package:tarouq/app/features/poets/cubit/poets_list_cubit.dart';
import 'package:tarouq/app/features/poets/repo/poets_repo.dart';
import 'package:tarouq/app/features/post/cubit/post_cubit.dart';
import 'package:tarouq/app/features/post/repo/post_repo.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/features/profile/repo/profile_repo.dart';
import 'package:tarouq/app/features/subscription/cubit/subscription_cubit.dart';
import 'package:tarouq/app/features/subscription/repo/subscription_repo.dart';
import 'package:tarouq/app/features/themes/cubits/theme_cubit.dart';
import 'package:tarouq/app/features/themes/repo/theme_repo.dart';
import 'package:tarouq/app/features/withdraw/cubit/withdraw_cubit.dart';
import 'package:tarouq/app/features/withdraw/repo/withdraw_repo.dart';
import 'package:tarouq/core/database/boxes/user_box.dart';

import '../../app/features/auth/cubits/app_wrapper_cubit/app_wrapper_cubit.dart';
import '../../app/features/auth/repo/auth_repo.dart';
import '../database/boxes/preferences_box.dart';
import '../database/secure/secure_storage.dart';

final getIt = GetIt.instance;

class Dependencies {
  static void register() {
//! Cubits
    getIt.registerFactory(() =>
        AppWrapperCubit(repo: getIt(), secureStorage: getIt())..appStarted());
    getIt.registerFactory(() => OnBoardingCubit());
    getIt.registerFactory(() => HomeCubit(getIt()));
    getIt.registerFactory(() => GroupListCubit(getIt()));
    getIt.registerFactory(() => PostsListCubit(homeRepo: getIt()));
    getIt.registerFactory(
        () => AuthCubit(repo: getIt(), secureStorage: getIt(), box: getIt()));
    getIt.registerFactory(() => ConfigCubit(configRepo: getIt()));
    getIt.registerFactory(() => PoetsListCubit(getIt(), getIt()));
    getIt.registerFactory(() =>
        ProfileCubit(profileRepo: getIt(), box: getIt(), followRepo: getIt()));
    getIt.registerFactory(() => FollowersAndFollowingCubit(repo: getIt()));

    getIt.registerFactory(() => PostCubit(getIt(), getIt()));
    getIt.registerFactory(() => ThemeCubit(getIt(), getIt()));
    getIt.registerFactory(() => GroupCubit(
        repo: getIt(),
        socketRepo: getIt(),
        user: getIt(),
        secureStorage: getIt()));
    getIt.registerFactory(() => WithdrawCubit(getIt()));
    getIt.registerFactory(() => PackageCubit(getIt()));
    getIt.registerFactory(() => GiftsCubit(getIt()));
    getIt.registerFactory(() => SubscriptionCubit(getIt(), getIt()));
    getIt.registerFactory(() => InviteNotificationCubit(getIt()));
    getIt.registerFactory(() => PoetRequestCubit(getIt()));
    getIt.registerLazySingleton<NotificationsCubit>(
        () => NotificationsCubit(getIt()));
    getIt.registerLazySingleton<SystemNotificationsCubit>(
        () => SystemNotificationsCubit(getIt(), getIt()));
    getIt.registerLazySingleton<PoolCubit>(() => PoolCubit(PoolRepo()));
    getIt.registerLazySingleton<ChatCubit>(() =>
        ChatCubit(socketRepo: getIt(), user: getIt(), secureStorage: getIt()));

//Repositories
    getIt.registerLazySingleton<AuthRepo>(() => AuthRepo());
    getIt.registerLazySingleton<HomeRepo>(() => HomeRepo());
    getIt.registerLazySingleton<ConfigRepo>(() => ConfigRepo());
    getIt.registerLazySingleton<PoetsRepo>(() => PoetsRepo());
    getIt.registerLazySingleton<ProfileRepo>(() => ProfileRepo());
    getIt.registerLazySingleton<PostRepo>(() => PostRepo());
    getIt.registerLazySingleton<ThemeRepo>(() => ThemeRepo());
    getIt.registerLazySingleton<FollowersAndFollowingRepo>(
        () => FollowersAndFollowingRepo());
    getIt.registerLazySingleton<GroupRepo>(() => GroupRepo());
    getIt.registerLazySingleton<WithdrawRepo>(() => WithdrawRepo());
    getIt.registerLazySingleton<PackagesRepo>(() => PackagesRepo());
    getIt.registerLazySingleton<GiftsRepo>(() => GiftsRepo());
    getIt.registerLazySingleton<SubscriptionRepo>(() => SubscriptionRepo());
    getIt.registerLazySingleton<NotificationsRepo>(() => NotificationsRepo());
    getIt.registerLazySingleton<GroupSocketRepo>(() => GroupSocketRepo());
    getIt.registerLazySingleton<ChatSocketRepo>(() => ChatSocketRepo());

//Database
    getIt.registerLazySingleton<SecureStorage>(() => SecureStorage());
    getIt.registerLazySingleton<PreferencesBox>(
        () => PreferencesBox(Hive.box(PreferencesBox.boxName)));
    getIt.registerLazySingleton<UserBox>(
        () => UserBox(Hive.box(UserBox.boxName)));
  }
}
