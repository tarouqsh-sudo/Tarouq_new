import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/view/group_screen.dart';
import 'package:tarouq/app/features/chats/view/conversation_screen.dart';

@pragma('vm:entry-point')
class AppRouteObserver extends NavigatorObserver {
  // Track if we're currently on the GroupScreen (even with dialogs/sheets)
  static bool isOnGroupScreen = false;
  
  // Track the current active route name
  static String? currentRouteName;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    log("Pushed route: ${route.settings.name}");
    currentRouteName = route.settings.name;
    if (route.settings.name == GroupScreen.routeName) {
      isOnGroupScreen = true;
    }
    super.didPush(route, previousRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // When popping a route, we need to determine if we're now on GroupScreen
    log("Popped route: ${route.settings.name}, previous: ${previousRoute?.settings.name}");
    
    // Update current route name to the previous route
    currentRouteName = previousRoute?.settings.name;
    
    // If we popped FROM GroupScreen, we're no longer on it
    if (route.settings.name == GroupScreen.routeName) {
      isOnGroupScreen = false;
      log("Popped FROM GroupScreen, setting isOnGroupScreen = false");
      
      // We don't need to handle group leaving here as the WillPopScope in GroupScreen
      // will handle showing the confirmation dialog and leaving the group
    } 
    // If we popped TO GroupScreen, we are now on it
    else if (previousRoute?.settings.name == GroupScreen.routeName || isOnGroupScreen) {
      isOnGroupScreen = true;
      log("Popped TO GroupScreen or already on it, setting isOnGroupScreen = true");
      
      // Try to get context from the navigator
      final context = navigator?.context;
      if (context != null) {
        try {
          final groupCubit = BlocProvider.of<GroupCubit>(context, listen: false);
          if (!groupCubit.socketRepo.isConnected) {
            log("Reinitializing socket after popping back to GroupScreen");
            groupCubit.initializeGroupSocket();
          }
        } catch (e) {
          log("Error reinitializing socket: $e");
        }
      }
    }
    
    super.didPop(route, previousRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route.settings.name == GroupScreen.routeName) {
      isOnGroupScreen = false;
    }
    // Update current route name when removing routes
    currentRouteName = previousRoute?.settings.name;
    super.didRemove(route, previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    // Update current route name when replacing routes
    currentRouteName = newRoute?.settings.name;
    
    if (newRoute?.settings.name == GroupScreen.routeName) {
      isOnGroupScreen = true;
    } else if (oldRoute?.settings.name == GroupScreen.routeName) {
      isOnGroupScreen = false;
    }
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
  }
  
  // Helper method to get the current route name
  static String? getCurrentRouteName() {
    return currentRouteName;
  }
}
