import 'package:tarouq/app/features/pool/view/pool_widgets.dart';
import 'package:tarouq/app/features/pool/cubit/pool_cubit.dart';
import 'package:tarouq/core/services/socket_service.dart';
import 'dart:async';
import 'package:device_preview/device_preview.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:loader_overlay/loader_overlay.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/app_configuration/cubits/config_cubit.dart';
import 'package:tarouq/app/features/auth/cubits/auth_cubit/auth_cubit.dart';
import 'package:tarouq/app/features/chats/cubits/chat_cubit.dart';
import 'package:tarouq/app/features/followers_and_following/cubit/followers_and_following_cubit.dart';
import 'package:tarouq/app/features/gifts/cubit/gifts_cubit.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/utils/group_exit_utils.dart';
import 'package:tarouq/app/features/home/cubit/home_cubit.dart';
import 'package:tarouq/app/features/home/view/tabs/all_groups_tab/cubit/group_list_cubit.dart';
import 'package:tarouq/app/features/home/view/tabs/posts_tab/cubit/posts_list_cubit.dart';
import 'package:tarouq/app/features/notifications/view/tabs/invite_notification_tab/cubit/invite_notification_cubit.dart';
import 'package:tarouq/app/features/notifications/view/tabs/poet_request_tab/cubit/poet_request_cubit.dart';
import 'package:tarouq/app/features/notifications/cubit/notifications_cubit.dart';
import 'package:tarouq/app/features/notifications/cubit/system_notifications_cubit.dart';
import 'package:tarouq/app/features/on_boarding/cubit/on_boarding_cubit.dart';
import 'package:tarouq/app/features/packages/cubit/packages_cubit.dart';
import 'package:tarouq/app/features/poets/cubit/poets_list_cubit.dart';
import 'package:tarouq/app/features/post/cubit/post_cubit.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/features/splash/view/splash_screen.dart';
import 'package:tarouq/app/features/subscription/cubit/subscription_cubit.dart';
import 'package:tarouq/app/features/themes/cubits/theme_cubit.dart';
import 'package:tarouq/app/features/withdraw/cubit/withdraw_cubit.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/navigation/route_observer.dart';
import 'package:tarouq/core/notifications/firebase_notification.dart';
import 'package:tarouq/core/notifications/notifications_controller.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:tarouq/firebase_options.dart';
import 'app/features/auth/view/auth_redirect_screen.dart';
import 'app/global/widgets/loading_widget.dart';
import 'app_wrapper.dart';
import 'core/database/config_db.dart';
import 'core/extensions/context_shortcuts.dart';
import 'core/routes/app_router.dart';
import 'core/styles/style.dart';
import 'core/utils/app_dialogs.dart';
import 'core/utils/app_snackbars.dart';
import 'core/utils/bloc_observer.dart';
import 'core/utils/dependencies.dart';
import 'core/utils/easy_loading_config.dart';
import 'core/database/secure/secure_storage.dart';
import 'app/features/auth/cubits/app_wrapper_cubit/app_wrapper_cubit.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:permission_handler/permission_handler.dart';

final RouteObserver<PageRoute> routeObserver = RouteObserver<PageRoute>();

/// Makes `image_picker` use the Android system photo picker instead of
/// `ACTION_GET_CONTENT`. The system picker needs no storage permission, which
/// is what lets us drop READ_MEDIA_IMAGES / READ_MEDIA_VIDEO (required by the
/// Google Play "Photo and Video Permissions" policy).
void _useAndroidSystemPhotoPicker() {
  final ImagePickerPlatform picker = ImagePickerPlatform.instance;
  if (picker is ImagePickerAndroid) {
    picker.useAndroidPhotoPicker = true;
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConstants.appVersion = (await PackageInfo.fromPlatform()).version;

  //TODO: save it in .env later
  Stripe.publishableKey =
      'pk_test_51Qs3EHFqt64OWUdcDHwC6RfyT6Ub5ycz0fV8yKpOtWvGt5xDkYfgVCf5vSL6IDPryEhRXVeFurQgC2vnY9VI3NWE00O2sngy4s';
  await Stripe.instance.applySettings();

  _useAndroidSystemPhotoPicker();
  portraitModeOnly();
  Bloc.observer = AppBlocObserver();
  await Hive.initFlutter();
  Hive.registerAdapter(UserModelAdapter());
  Hive.registerAdapter(PoetModelAdapter());
  Hive.registerAdapter(SpecializationAdapter());
  Hive.registerAdapter(FollowStatusAdapter());
  Hive.registerAdapter(ThemeDetailAdapter());
  Hive.registerAdapter(BackgroundAdapter());
  Hive.registerAdapter(FlashAdapter());
  Hive.registerAdapter(GiftAdapter());
  Hive.registerAdapter(UserSubscriptionAdapter());

  await ConfigDB.initDB();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Before anything else starts the messaging plugin, so the tap that
  // launched the app isn't dropped.
  FcmNotification.listenForTaps();
  await NotificationsController.initializeLocalNotifications();
  FirebaseMessaging.onBackgroundMessage(FcmNotification.messageHandler);

  await Permission.notification.isDenied.then((value) {
    if (value) {
      Permission.notification.request();
    }
  });
  EasyLoadingConfig.config();
  runApp(
    DevicePreview(
      enabled: !kReleaseMode,
      builder: (context) => const MyApp(),
    ),
  );
  // EasyLoadingConfig.config();
}

class MyApp extends StatefulWidget {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    NotificationsController.initializeNotificationsEventListeners();
    FcmNotification.setupInteractedMessage();
    FirebaseMessaging.instance.requestPermission();
    // Cache FCM token whenever iOS provisions or rotates it so _getFcmToken()
    // can return it immediately on next socket/login call.
    FirebaseMessaging.instance.onTokenRefresh.listen((token) {
      SecureStorage().saveFcmToken(token);
    });
    Dependencies.register();
    _socketSessionEnd = SocketService.instance.sessionEnded.listen(_onSessionEnded);
    _socketErrors = SocketService.instance.errors.listen(_onSocketError);
    _removeJoinAnswerListener =
        SocketService.instance.onAny(_onJoinRequestAnswered);
    _removeUserUpdatedListener = SocketService.instance.onAny(_onUserUpdated);
    super.initState();
  }

  VoidCallback? _removeJoinAnswerListener;
  VoidCallback? _removeUserUpdatedListener;

  /// 39a: we changed name, @username or picture (here or on another
  /// device): refresh our cached profile. Chats and duels patch their own
  /// copies.
  void _onUserUpdated(String event, dynamic data) {
    if (event != 'user:updated' || data is! Map) return;
    final context = MyApp.navigatorKey.currentContext;
    if (context == null) return;
    context
        .read<ProfileCubit>()
        .applyOwnProfileUpdate(Map<String, dynamic>.from(data));
  }

  /// 30a: our request to perform in a duel was answered while we aren't in
  /// that duel's room. In the room GroupCubit handles it and takes the seat.
  void _onJoinRequestAnswered(String event, dynamic data) {
    if (event != 'group:join-request-resolved' || data is! Map) return;
    final context = MyApp.navigatorKey.currentContext;
    if (context == null) return;
    final groupCubit = context.read<GroupCubit>();
    final me = groupCubit.currentUserId;
    if (me == null || data['poetId']?.toString() != me.toString()) return;
    final groupId = int.tryParse(data['groupId']?.toString() ?? '');
    if (groupId == null) return;
    final onItsScreen = AppRouteObserver.isOnGroupScreen &&
        groupCubit.state.group?.id == groupId;
    // In the room (subscribed): the duel answers it itself.
    if (onItsScreen && groupCubit.socketRepo.subscribedRole != null) return;
    final accepted = data['status']?.toString() == 'accepted';
    // On its screen without a seat or membership yet: reload it, now with
    // the poet seat Laravel just gave us, instead of opening it again.
    if (onItsScreen && accepted) groupCubit.fetchGroupDetail(groupId);
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 6),
      backgroundColor: accepted ? primaryColor : Colors.grey.shade800,
      content: Text(
        accepted ? 'تم قبول طلب انضمامك كشاعر' : 'لم يُقبل طلب انضمامك كشاعر',
        style: Ts.bodySmall.copyWith(color: Colors.white),
      ),
      action: accepted && !onItsScreen
          ? SnackBarAction(
              label: 'فتح المحاورة',
              textColor: Colors.white,
              // Never on top of another duel's screen: the same helper as a
              // notification tap (asks first when leaving matters).
              onPressed: () {
                final navigator = MyApp.navigatorKey.currentState;
                if (navigator != null) {
                  GroupExitUtils.openDuel(navigator, groupId);
                }
              },
            )
          : null,
    ));
  }

  StreamSubscription<SocketSessionEnd>? _socketSessionEnd;
  StreamSubscription<SocketError>? _socketErrors;

  @override
  void dispose() {
    _socketSessionEnd?.cancel();
    _socketErrors?.cancel();
    _removeJoinAnswerListener?.call();
    _removeUserUpdatedListener?.call();
    super.dispose();
  }

  /// Fallback for socket errors no feature handles itself: a short message,
  /// chosen from the code (the server's text is only used where it is meant
  /// for the user).
  void _onSocketError(SocketError error) {
    if (SocketService.instance.isErrorClaimed(error.event)) return;
    final String? text = switch (error.code) {
      // App bugs: logged by SocketService, nothing the user can do.
      SocketErrorCode.validation => null,
      SocketErrorCode.forbidden => 'غير مسموح لك بهذا الإجراء',
      SocketErrorCode.notFound => 'العنصر غير موجود',
      SocketErrorCode.conflict => error.message ?? 'لا يمكن تنفيذ ذلك الآن',
      SocketErrorCode.stale => 'تغيّرت الحالة، حاول مرة أخرى',
      // Laravel's own text is Arabic and meant for the user; Node's
      // fallback text is English.
      SocketErrorCode.upstream =>
        _isArabic(error.message) ? error.message! : 'الخدمة غير متاحة حالياً، حاول بعد قليل',
      SocketErrorCode.server => 'حدث خطأ في الخادم، حاول مرة أخرى',
      _ => null,
    };
    final context = MyApp.navigatorKey.currentContext;
    if (text == null || context == null) return;
    AppSnackbars.showSnackBar(context, text, redColor);
  }

  static bool _isArabic(String? text) =>
      text != null && RegExp(r'[\u0600-\u06FF]').hasMatch(text);

  /// The socket's session ended: the token was revoked (log out), or the
  /// same account connected on another device.
  void _onSessionEnded(SocketSessionEnd end) {
    final context = MyApp.navigatorKey.currentContext;
    if (context == null) return;
    switch (end) {
      case SocketSessionEnd.unauthorized:
        context.read<AppWrapperCubit>().clear();
        break;
      case SocketSessionEnd.accountBlocked:
        context
            .read<AppWrapperCubit>()
            .accountBlocked(SocketService.instance.blockReason);
        break;
      case SocketSessionEnd.replaced:
        AppDialogs.generalDialog(
          context,
          preventBackword: true,
          title: 'تم تسجيل الدخول من جهاز آخر',
          contentText:
              'حسابك مفتوح الآن على جهاز آخر. يمكنك متابعة الاستخدام هنا وسيتم إيقافه على الجهاز الآخر.',
          firstButtonText: 'استخدم هنا',
          firstButtonFunc: () {
            Navigator.of(context).pop();
            SocketService.instance.useHere();
          },
          secondButtonText: 'لاحقاً',
        );
        break;
    }
  }

  @override
  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => getIt<OnBoardingCubit>()),
        BlocProvider(
            create: (context) => getIt<AppWrapperCubit>()..appStarted()),
        BlocProvider(create: (context) => getIt<HomeCubit>()),
        BlocProvider(create: (context) => getIt<AuthCubit>()),
        BlocProvider(create: (context) => getIt<GroupListCubit>()),
        BlocProvider(create: (context) => getIt<PostsListCubit>()),
        BlocProvider(create: (context) => getIt<ConfigCubit>()),
        BlocProvider(create: (context) => getIt<PoetsListCubit>()),
        BlocProvider(
            create: (context) => getIt<ProfileCubit>()..init(), lazy: false),
        BlocProvider(create: (context) => getIt<PostCubit>()),
        BlocProvider(create: (context) => getIt<ThemeCubit>()),
        BlocProvider(create: (context) => getIt<FollowersAndFollowingCubit>()),
        BlocProvider(create: (context) => getIt<GroupCubit>()),
        BlocProvider(create: (context) => getIt<WithdrawCubit>()),
        BlocProvider(create: (context) => getIt<PackageCubit>()),
        BlocProvider(create: (context) => getIt<GiftsCubit>()),
        BlocProvider(create: (context) => getIt<SubscriptionCubit>()),
        BlocProvider(create: (context) => getIt<InviteNotificationCubit>()),
        BlocProvider(create: (context) => getIt<PoetRequestCubit>()),
        BlocProvider(create: (context) => getIt<NotificationsCubit>()),
        BlocProvider(create: (context) => getIt<SystemNotificationsCubit>()),
        BlocProvider(create: (context) => getIt<ChatCubit>()),
        BlocProvider(create: (context) => getIt<PoolCubit>(), lazy: false),
      ],
      child: ResponsiveSizer(builder: (context, orientation, screenType) {
        return GestureDetector(
          onTap: () {
            FocusManager.instance.primaryFocus!.unfocus();
          },
          child: BlocListener<AppWrapperCubit, AppWrapperCubitState>(
            listener: (BuildContext context, state) {
              if (state.userState == UserState.userForceUpdate) {
                Loader.dismiss();
                AppDialogs.showForceUpdateDialog(
                    MyApp.navigatorKey.currentState!.context);
              }
              if (state.userState == UserState.userUnauthenticated) {
                Loader.dismiss();
                AppDialogs.failedDialog(
                  MyApp.navigatorKey.currentState!.context,
                  networkError: state.error,
                  preventBackword: true,
                  buttonText: 'تسجيل الدخول',
                  title: 'انتهت صلاحية الجلسة',
                  contentText:
                      'لقد انتهت صلاحية الجلسة الرجاء إعادة تسجيل الدخول',
                  buttonFunc: () {
                    MyApp.navigatorKey.currentState!.context
                        .goUntil(SplashScreen.routeName);
                  },
                );
              }
              // 41a: an admin blocked the account; the session is cleared.
              if (state.userState == UserState.userAccountBlocked) {
                Loader.dismiss();
                final reason = state.blockReason;
                AppDialogs.failedDialog(
                  MyApp.navigatorKey.currentState!.context,
                  preventBackword: true,
                  buttonText: 'حسناً',
                  title: 'تم حظر حسابك',
                  contentText: reason == null
                      ? 'تم حظر حسابك من استخدام التطبيق.'
                      : 'تم حظر حسابك من استخدام التطبيق.\nالسبب: $reason',
                  buttonFunc: () {
                    MyApp.navigatorKey.currentState!.context
                        .goUntil(SplashScreen.routeName);
                  },
                );
              }
              if (state.userState == UserState.userAuthenticated) {
                Loader.dismiss();
              }
              state.userState == UserState.userLoggingOutLoading
                  ? Loader.show()
                  : Loader.dismiss();
              switch (state.userState) {
                case UserState.userLoggingOutSuccess:
                  Loader.dismiss();
                  MyApp.navigatorKey.currentState!.context
                      .goUntil(AuthRedirectScreen.routeName);
                case UserState.userLoggingOutFailed:
                  // This listener sits above the MaterialApp: its own
                  // context has no Navigator to show the dialog on.
                  AppDialogs.failedDialog(
                    MyApp.navigatorKey.currentState!.context,
                    networkError: state.error,
                    contentText: 'تعذر إكمال العملية، حاول مرة أخرى',
                  );
                  break;
                default:
              }
            },
            child: GlobalLoaderOverlay(
              useDefaultLoading: false,
              overlayColor: Colors.black.withOpacity(0.7),
              overlayWidgetBuilder: (_) {
                return const Center(child: LoadingWidget());
              },
              child: MaterialApp(
                useInheritedMediaQuery: true,
                locale: DevicePreview.locale(context),
                builder: (context, child) {
                  return Directionality(
                      textDirection: TextDirection.rtl,
                      // Pool events come on any screen.
                      child: PoolListener(
                        child: DevicePreview.appBuilder(
                            context, EasyLoading.init()(context, child)),
                      ));
                },
                title: AppConstants.appName,
                debugShowCheckedModeBanner: false,
                navigatorKey: MyApp.navigatorKey,
                navigatorObservers: [routeObserver, AppRouteObserver()],
                home: const AppWrapper(),
                theme: appTheme(),
                onGenerateRoute: AppRouter.generateRoute,
              ),
            ),
          ),
        );
      }),
    );
  }
}

// class MyHttpOverrides extends HttpOverrides {
//   @override
//   HttpClient createHttpClient(SecurityContext? context) {
//     return super.createHttpClient(context)
//       ..badCertificateCallback =
//           (X509Certificate cert, String host, int port) => true;
//   }
// }
