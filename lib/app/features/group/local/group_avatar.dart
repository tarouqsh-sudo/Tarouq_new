import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'dart:math' show max;

class GroupAvatar extends StatelessWidget {
  final String username;
  final bool isSpeaker;
  final bool isActive;
  final VoidCallback? onTap;

  /// A host's long press on another poet's seat: block them (41a).
  final VoidCallback? onLongPress;
  final bool isBottomSheet;
  final EdgeInsetsGeometry padding;
  final bool showRemoveButton;
  final VoidCallback? onRemove;

  /// Dropped off during a duel (grace period): dimmed with a clock badge.
  final bool isAway;

  /// 32a: the active poet's mic in their turn, `recording` or `uploading`,
  /// said on their seat instead of the speaker badge.
  final String? activity;

  /// The person's picture (39a): fills the circle, and follows their
  /// changes live. Without one (or while it loads, or if it fails) the
  /// person icon shows, as before.
  final String? imageUrl;

  const GroupAvatar({
    super.key,
    required this.username,
    this.isSpeaker = false,
    this.isActive = false,
    this.onTap,
    this.onLongPress,
    this.isBottomSheet = false,
    this.padding = EdgeInsets.zero,
    this.showRemoveButton = false,
    this.onRemove,
    this.isAway = false,
    this.activity,
    this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    final bool showSpeakerIcon = !isBottomSheet && isActive;
    final String? activityText = showSpeakerIcon
        ? switch (activity) {
            'recording' => 'يسجّل…',
            'uploading' => 'يرسل…',
            _ => null,
          }
        : null;
    final Color avatarColor = isBottomSheet
        ? (isSpeaker
            ? Colors.green.withOpacity(0.4)
            : blackColor.withOpacity(0.4))
        : (isActive
            ? primaryColor.withOpacity(0.4)
            : blackColor.withOpacity(0.4));

    // The circle is the icon plus its 2px ring; the name (up to two lines)
    // starts 25px down it. Keep the room the name needs below the circle
    // inside this widget, so a parent that clips (the stage row, a
    // scrolling list) never cuts the second line.
    final circleHeight = 35.Q + 4;
    final nameFontSize = 13.sp;
    final nameHeight = 2 * nameFontSize * 1.15 + 4;
    final roomBelow = max(0.0, 25 + nameHeight - circleHeight);

    return GestureDetector(
      // With an [onTap] (the poet's profile), only the red badge removes.
      onTap: onTap ??
          (showRemoveButton ? () => _confirmRemove(context) : null),
      onLongPress: onLongPress,
      child: Padding(
        padding: padding,
        child: Opacity(
          opacity: isAway ? 0.45 : 1,
          child: Container(
          width: 15.w,
          padding: EdgeInsets.only(bottom: roomBelow),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                // The icon sits inside a 2 px ring; a picture fills it all.
                padding: _hasImage ? EdgeInsets.zero : const EdgeInsets.all(2),
                width: double.infinity,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: avatarColor,
                      spreadRadius: 1,
                      blurRadius: 5,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      avatarColor,
                      Colors.white.withOpacity(1),
                    ],
                  ),
                ),
                child: _face(),
              ),
              // Bottom corner: the top-left one holds the host's remove button.
              if (isAway)
                const Positioned(
                  bottom: 18,
                  left: -6,
                  child: CircleAvatar(
                    radius: 9,
                    backgroundColor: Colors.orange,
                    child: Icon(Icons.schedule, size: 12, color: whiteColor),
                  ),
                ),
              if (showSpeakerIcon)
                Positioned(
                  top: -8,
                  right: -10,
                  child: Card(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5)),
                    color: activityText == null
                        ? Colors.green.withOpacity(0.4)
                        : (activity == 'recording' ? Colors.red : primaryColor),
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: activityText == null
                          ? const Icon(CupertinoIcons.speaker_2,
                              size: 10, color: whiteColor)
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                    activity == 'recording'
                                        ? Icons.mic_rounded
                                        : Icons.upload_rounded,
                                    size: 10,
                                    color: whiteColor),
                                const SizedBox(width: 2),
                                Text(activityText,
                                    style: const TextStyle(
                                        fontSize: 9,
                                        height: 1,
                                        color: whiteColor)),
                              ],
                            ),
                    ),
                  ),
                ),
              // The whole name, on up to two lines: a scrolling single line
              // never showed a long name in full. A little wider than the
              // circle but narrower than the 19% gap between seats.
              Positioned(
                top: 25,
                child: Material(
                  // Darker than the circle's glow, so the name reads on the
                  // light stage.
                  color: avatarColor.withOpacity(0.7),
                  elevation: 1,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 17.w,
                    padding:
                        EdgeInsets.symmetric(horizontal: 0.8.w, vertical: 2),
                    child: Text(
                      username,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Ts.bodySmall.copyWith(
                          fontSize: nameFontSize,
                          height: 1.15,
                          color: Colors.white),
                    ),
                  ),
                ),
              ),
              // The host's remove button, last so it's on top. It has its
              // own tap, so a tap on the seat can open the profile.
              if (showRemoveButton)
                Positioned(
                  left: -5,
                  top: -5,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _confirmRemove(context),
                    child: Padding(
                      // A bigger target than the 16 px badge.
                      padding: const EdgeInsets.only(right: 10, bottom: 10),
                      child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close,
                              size: 12, color: Colors.white)),
                    ),
                  ),
                ),
            ],
          ),
          ),
        ),
      ),
    );
  }

  /// The picture in the circle, or the person icon.
  bool get _hasImage => imageUrl != null && imageUrl!.isNotEmpty;

  /// The picture in the circle, or the person icon. A picture fills the
  /// whole circle (the icon's 2 px ring would show as a white rim around
  /// it); while it loads, or if it fails, the icon shows in its place.
  Widget _face() {
    final icon = Icon(Icons.person_2_rounded, size: 35.Q, color: whiteColor);
    if (!_hasImage) return icon;
    return Center(
      heightFactor: 1,
      child: ClipOval(
        child: SizedBox.square(
          dimension: 35.Q + 4,
          child: CachedNetworkImage(
            imageUrl: imageUrl!,
            fit: BoxFit.cover,
            placeholder: (_, __) => Center(child: icon),
            errorWidget: (_, __, ___) => Center(child: icon),
          ),
        ),
      ),
    );
  }

  void _confirmRemove(BuildContext context) {
    AppDialogs.generalDialog(
      context,
      title: "تنبيه",
      contentText: "هل تريد إزالة هذا الشاعر من المحاورة؟",
      firstButtonText: "نعم",
      secondButtonText: "لا",
      firstButtonFunc: () {
        onRemove?.call();
        context.pop();
      },
    );
  }
}
