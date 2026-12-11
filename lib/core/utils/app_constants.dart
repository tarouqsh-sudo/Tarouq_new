import 'package:tarouq/app/features/app_configuration/view/configuration_screen.dart';
import 'package:tarouq/app/features/app_configuration/view/contact_info_screen.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/features/notifications/view/notification_screen.dart';
import 'package:tarouq/app/features/on_boarding/model/on_boarding_item_model.dart';
import 'package:tarouq/app/features/profile/view/profile_screen.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_enums.dart';

import '../../app/features/group/models/group_type_model.dart';
import '../../app/features/group/models/poet_count_system_model.dart';
import '../../app/features/home/model/drawer_item_model.dart';

import '../routes/routing_models.dart';

class AppConstants {
  static const String appName = 'طاروق';
  static const String globalError = 'لقد حدث خطأ ما الرجاء الاتصال بنا';

  static late String appVersion;

  /// Language of the server's messages (`Accept-Language`). The app's UI is
  /// Arabic only, so this is fixed.
  static const String serverLanguage = 'ar';

  static const String appStoreUrl = 'https://apps.apple.com/us/app/tarouq/id6744902669';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.metagate.tarouq';
  static const String appfontFamily1 = 'Aljazeera';
  static const String appfontFamily2 = 'Hacen';
  static const htmlText =
      "<p style='color:#B22222'>Color text and <span style='color:limegreen;'>another color</span>, Lorem Ipsum is simply dummy text of the printing and typesetting industry. Lorem Ipsum has been the industry's standard dummy text ever since the 1500s, when an unknown printer took a galley of type and scrambled it to make a type specimen book. It has survived not only five centuries, but also the leap into electronic typesetting, remaining essentially unchanged. It was popularised in the 1960s with the release of Letraset sheets containing Lorem Ipsum passages, and more recently with desktop publishing software like Aldus PageMaker including versions of Lorem Ipsum. <span style='background-color:PaleGreen;' >different background color</span> just in case you need it!</p>";
  static List<OnBoardingItemModel> onBoardingList = [
    OnBoardingItemModel(
      title: 'مع طاروق',
      desc: 'طور علاقتك وتعرف على شعراء مبدعين من كل مكان',
      backgroundImage: AppAssets.onBoardingBackgroundImage1,
    ),
    OnBoardingItemModel(
      title: 'مع طاروق',
      desc: 'اجعل من ابياتك صدى يسمع وكن جزءاً من مشهد ادبي نابض بالحياة',
      backgroundImage: AppAssets.onBoardingBackgroundImage2,
    ),
    OnBoardingItemModel(
      title: 'ابدأ مع طاروق',
      desc:
          'طور موهبتك وادعم لياقتك الشعرية بممارسة المحاورة مع نخبة من شعراء الخليج',
      backgroundImage: AppAssets.onBoardingBackgroundImage3,
    ),
  ];

  static List<DrawerItemModel> drawerItemList = [
    const DrawerItemModel(title: 'الرئيسية', nextScreen: HomeWrapper.routeName),
    const DrawerItemModel(
        title: 'الاشعارات', nextScreen: NotificationScreen.routeName),
    DrawerItemModel(
        title: 'الشروط والاحكام',
        nextScreen: ConfigurationScreen.routeName,
        arguments: ConfigRouteModel(
          title: 'الشروط والاحكام',
          isTermsOfUse: true,
        )),
    DrawerItemModel(
        title: 'حول التطبيق',
        nextScreen: ConfigurationScreen.routeName,
        arguments: ConfigRouteModel(
          title: "حول التطبيق",
          isAboutUs: true,
        )),
    const DrawerItemModel(
      title: 'اتصل بنا',
      nextScreen: ContactInfoScreen.routeName,
    ),
    const DrawerItemModel(
        title: 'الملف الشخصي', nextScreen: ProfileScreen.routeName),
  ];

  static List<PoetCountSystemModel> poetCountSystemList = [
    PoetCountSystemModel(
        id: 1, poetCountSystem: PoetCountSystem.two, name: '2 شعراء'),
    PoetCountSystemModel(
        id: 2, poetCountSystem: PoetCountSystem.four, name: '4 شعراء'),
  ];

  static List<GroupTypeModel> groupTypesList = [
    GroupTypeModel(id: 1, groupTypes: GroupTypes.public, name: 'مجموعة عامة'),
    GroupTypeModel(id: 2, groupTypes: GroupTypes.private, name: 'مجموعة خاصة'),
  ];
}
