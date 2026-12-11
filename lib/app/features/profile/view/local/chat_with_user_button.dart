import 'package:flutter/material.dart';
import 'package:tarouq/app/features/chats/view/conversation_screen.dart';
import 'package:tarouq/app/global/widgets/small_button_with_icon.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/routes/routing_models.dart';

/// "مراسلة" on every other user's profile: anyone can message anyone,
/// following or not (38a). A guest is asked to sign in instead.
class ChatWithUserButton extends StatelessWidget {
  final UserModel user;

  const ChatWithUserButton({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return SmallButtonWithIcon(
      title: 'مراسلة',
      icon: const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 16),
      onPressed: () => _openConversation(context),
    );
  }

  Future<void> _openConversation(BuildContext context) async {
    if (await context.isGuestUser() != null) return;
    if (!context.mounted) return;
    context.go(
      ConversationScreen.routeName,
      arguments: ConversationRouteModel(
        receiverId: user.id.toString(),
        receiverName: user.name,
        receiverImage: user.image ?? '',
      ),
    );
  }
}



