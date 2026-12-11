import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/features/profile/view/profile_screen.dart';
import 'package:tarouq/app/features/profile/view/user_detail_screen.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';

/// Opens the profile of the person whose name or picture was tapped:
/// your own profile for your own id, theirs for anyone else.
///
/// A name or picture never opens a chat: chats start from the profile
/// ("مراسلة"), the chat list or a chat notification.
///
/// [userId] is an int or a numeric string. Nothing opens without one, or
/// for 0 (a comment from "مستخدم غير معروف").
void openUserProfile(BuildContext context, Object? userId) {
  final id = userId is int ? userId : int.tryParse('${userId ?? ''}');
  if (id == null || id <= 0) return;
  final me = context.read<ProfileCubit>().getCachedUser()?.id;
  if (id == me) {
    context.go(ProfileScreen.routeName);
  } else {
    context.go(UserDetailScreen.routeName, arguments: id);
  }
}
