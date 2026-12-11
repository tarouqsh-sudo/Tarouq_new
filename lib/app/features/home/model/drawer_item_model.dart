
import '../../../../core/routes/routing_models.dart';

class DrawerItemModel {
  final String title;
  final String? nextScreen;
  final ConfigRouteModel? arguments;

  const DrawerItemModel({
    required this.title,
    required this.nextScreen,
    this.arguments,
  });
}
