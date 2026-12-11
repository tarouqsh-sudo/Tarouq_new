import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/custom_circle_image.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/app/features/chats/models/message_model.dart';
import 'package:tarouq/core/styles/style.dart';

// Update MessageBubble
class MessageBubble extends StatelessWidget {
  final String message;
  final bool isMe;
  final String time;
  final String senderImage;

  /// Delivery state of my own messages (null for the other person's).
  final MessageStatus? status;
  final VoidCallback? onFailedTap;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.time,
    required this.senderImage,
    this.status,
    this.onFailedTap,
  });

  Widget? _statusIcon() => switch (status) {
        MessageStatus.sending =>
          const Icon(Icons.schedule, size: 13, color: Colors.white70),
        MessageStatus.sent =>
          const Icon(Icons.done, size: 14, color: Colors.white70),
        MessageStatus.read =>
          const Icon(Icons.done_all, size: 14, color: Colors.lightBlueAccent),
        MessageStatus.failed =>
          const Icon(Icons.error, size: 15, color: Colors.redAccent),
        null => null,
      };

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: isMe ? MainAxisAlignment.start : MainAxisAlignment.end,
      children: [
        if (isMe)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 1.w),
            child: CustomCircleImage(
              networkImage: senderImage,
              size: 60,
              withBorder: false,
            ),
          ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              constraints: BoxConstraints(maxWidth: 70.w),
              margin: EdgeInsets.symmetric(vertical: 2.h),
              padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 8),
              decoration: BoxDecoration(
                color: isMe ? secondaryColor : primaryColor,
                borderRadius: isMe
                    ? const BorderRadius.only(
                        topRight: Radius.circular(20),
                        bottomLeft: Radius.circular(20),
                        topLeft: Radius.circular(20),
                      )
                    : const BorderRadius.only(
                        topRight: Radius.circular(20),
                        bottomRight: Radius.circular(20),
                        topLeft: Radius.circular(20),
                      ),
              ),
              child: _statusIcon() == null
                  ? Texts.xSmall(message, color: whiteColor)
                  : GestureDetector(
                      onTap: onFailedTap,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Flexible(
                              child: Texts.xSmall(message, color: whiteColor)),
                          SizedBox(width: 1.5.w),
                          _statusIcon()!,
                        ],
                      ),
                    ),
            ),
            Positioned(
              bottom: -8,
              right: isMe ? 0 : null,
              left: !isMe ? 0 : null,
              child: Texts.xSmall(
                time,
                style: const TextStyle(fontFamily: 'Roboto', fontSize: 11),
              ),
            ),
          ],
        ),
        if (!isMe)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 1.w),
            child: CustomCircleImage(
              networkImage: senderImage,
              size: 60,
              withBorder: false,
            ),
          ),
      ],
    );
  }
}
