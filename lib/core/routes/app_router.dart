import 'package:tarouq/app/features/pool/view/pool_screen.dart';
import 'package:flutter/material.dart';
import 'package:tarouq/app/features/app_configuration/view/contact_info_screen.dart';
import 'package:tarouq/app/features/auth/view/auth_redirect_screen.dart';
import 'package:tarouq/app/features/auth/view/forget_password_screen.dart';
import 'package:tarouq/app/features/auth/view/login_screen.dart';
import 'package:tarouq/app/features/auth/view/register_screen.dart';
import 'package:tarouq/app/features/auth/view/reset_password_screen.dart';
import 'package:tarouq/app/features/auth/view/success_reset_password_screen.dart';
import 'package:tarouq/app/features/auth/view/verification_screen.dart';
import 'package:tarouq/app/features/group/view/group_screen.dart';
import 'package:tarouq/app/features/followers_and_following/view/followers_and_following_screen.dart';
import 'package:tarouq/app/features/gifts/view/gifts_screen.dart';
import 'package:tarouq/app/features/chats/view/chat_list_screen.dart';
import 'package:tarouq/app/features/chats/view/conversation_screen.dart';
import 'package:tarouq/app/features/gifts/view/my_gifts_received_screen.dart';
import 'package:tarouq/app/features/notifications/view/notification_screen.dart';
import 'package:tarouq/app/features/on_boarding/view/on_boarding_screen.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/features/post/model/post_model.dart';
import 'package:tarouq/app/features/profile/view/profile_screen.dart';
import 'package:tarouq/app/features/profile/view/user_detail_screen.dart';
import 'package:tarouq/app/features/profile/view/update_profile_screen.dart';
import 'package:tarouq/app/features/post/view/create_post_screen.dart';
import 'package:tarouq/app/features/subscription/view/subscription_plans_screen.dart';
import 'package:tarouq/app/features/subscription/view/trial_info_screen.dart';
import 'package:tarouq/app/features/themes/view/theme_detail_screen.dart';
import 'package:tarouq/app/features/withdraw/model/request_withdraw_dto.dart';
import 'package:tarouq/app/features/withdraw/view/withdraw_request_detail_screen.dart';
import 'package:tarouq/app/features/withdraw/view/withdraw_history_screen.dart';
import 'package:tarouq/core/routes/routing_models.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import '../../app/features/app_configuration/view/configuration_screen.dart';
import '../../app/features/group/view/create_group_screen.dart';
import '../../app/features/poets/view/all_poets_screen.dart';
import '../../app/features/post/view/post_detail_screen.dart';
import '../../app/features/splash/view/splash_screen.dart';
import '../../app/features/withdraw/view/withdraw_request_screen.dart';
import 'package:tarouq/app/features/profile/view/switch_role_screen.dart';

class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings? settings) {
    return MaterialPageRoute(
      settings: settings,
      builder: (context) {
        switch (settings!.name) {
          case HomeWrapper.routeName:
            return HomeWrapper(initialIndex: settings.arguments as int?);
          case SplashScreen.routeName:
            return const SplashScreen();
          case OnBoardingScreen.routeName:
            return const OnBoardingScreen();
          case AuthRedirectScreen.routeName:
            return const AuthRedirectScreen();
          case LoginScreen.routeName:
            return const LoginScreen();
          case RegisterScreen.routeName:
            return RegisterScreen(
                accountRole: settings.arguments as AccountRole);
          case ForgetPasswordScreen.routeName:
            return const ForgetPasswordScreen();
          case VerificationScreen.routeName:
            VerificationRouteModel args =
                settings.arguments as VerificationRouteModel;
            return VerificationScreen(
              phone: args.phone,
              phoneCode: args.phoneCode,
              formForgetPassword: args.fromForgetPassword,
              autoSendCode: args.autoSendCode,
            );
          case ResetPasswordScreen.routeName:
            ChangePasswordRouteModel? args;
            if (settings.arguments is ChangePasswordRouteModel) {
              if (settings.arguments != null) {
                args = settings.arguments as ChangePasswordRouteModel;
              }
            }
            // if changePasswordRouteModel != null ==> this screen is change password screen
            //if changePasswordRouteModel == null ==> this screen is update password screen this means the user is logged in.
            return ResetPasswordScreen(
              changePasswordRouteModel: args,
            );
          case SuccessResetPasswordScreen.routeName:
            return SuccessResetPasswordScreen(
              isChangePassword: settings.arguments as bool,
            );
          case PostDetailScreen.routeName:
            final args = settings.arguments as Map<String, dynamic>;
            return PostDetailScreen(
              initialIndex: args['index'],
              isFollowing: args['isFollowing'],
              uid: args["uid"],
            );
          case CreatePostScreen.routeName:
            return CreatePostScreen(post: settings.arguments as PostModel?);
          case GiftsScreen.routeName:
            return const GiftsScreen();
          case MyGiftsReceivedScreen.routeName:
            return const MyGiftsReceivedScreen();
          case ChatListScreen.routeName:
            return const ChatListScreen();
          case ConversationScreen.routeName:
            ConversationRouteModel args =
                settings.arguments as ConversationRouteModel;
            return ConversationScreen(
              receiverId: args.receiverId,
              receiverName: args.receiverName,
              receiverImage: args.receiverImage,
              existingChat: args.existingChat,
            );

          case NotificationScreen.routeName:
            return NotificationScreen(initialIndex: settings.arguments as int?);
          case ProfileScreen.routeName:
            return const ProfileScreen();
          case SwitchRoleScreen.routeName:
            return const SwitchRoleScreen();
          case UpdateProfileScreen.routeName:
            return const UpdateProfileScreen();
          case TrialInfoScreen.routeName:
            return const TrialInfoScreen();
          case CreateGroupScreen.routeName:
            return CreateGroupScreen(
              isEditGroup: settings.arguments != null
                  ? settings.arguments as bool
                  : false,
            );
          case SubscriptionPlansScreen.routeName:
            return const SubscriptionPlansScreen();

          case ConfigurationScreen.routeName:
            ConfigRouteModel args = settings.arguments as ConfigRouteModel;
            return ConfigurationScreen(
              titleScreen: args.title,
              isTermsOfUse: args.isTermsOfUse,
              isPrivacyPolicy: args.isPrivacyPolicy,
              isAboutUs: args.isAboutUs,
            );
          case ContactInfoScreen.routeName:
            return const ContactInfoScreen();
          case AllPoetsScreen.routeName:
            return const AllPoetsScreen();
          case PoolScreen.routeName:
            return const PoolScreen();
          case GroupScreen.routeName:
            return GroupScreen(groupId: settings.arguments as int);
          case WithdrawRequestScreen.routeName:
            return const WithdrawRequestScreen();
          case WithdrawHistoryScreen.routeName:
            return const WithdrawHistoryScreen();
          case WithdrawRequestDetailScreen.routeName:
            RequestWithdrawDto args = settings.arguments as RequestWithdrawDto;
            return WithdrawRequestDetailScreen(requestWithdrawDto: args);
          case FollowersAndFollowingScreen.routeName:
            FollowAndFollowingRouteModel args =
                settings.arguments as FollowAndFollowingRouteModel;
            return FollowersAndFollowingScreen(
                tabIndex: args.tabIndex, uid: args.uid);
          case UserDetailScreen.routeName:
            return UserDetailScreen(userId: settings.arguments as int);
          case ThemeDetailScreen.routeName:
            return ThemeDetailScreen();

          default:
            return const SplashScreen();
        }
      },
    );
  }
}
