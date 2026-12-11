import 'dart:async';
import 'dart:math' as math;

import 'package:animate_do/animate_do.dart' as animate_do;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/local/poet_seat.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/app/features/group/models/group_status.dart';
import 'package:tarouq/app/features/group/utils/block_utils.dart';
import 'package:tarouq/app/features/profile/utils/open_profile.dart';
import 'package:tarouq/core/utils/app_enums.dart';

/// The poets' seats in one row along the top of the carpet: the poets in
/// their order (the first at the start), then the seats still free. The
/// poet whose turn it is glows; tap opens a profile, a host long-presses to
/// block and removes with the red badge.
class CarpetSeats extends StatefulWidget {
  const CarpetSeats({super.key, required this.group, required this.width});

  final GroupModel group;

  /// The row's width (the carpet's, less its border).
  final double width;

  @override
  State<CarpetSeats> createState() => _CarpetSeatsState();
}

class _CarpetSeatsState extends State<CarpetSeats> {
  late final GroupCubit _cubit = context.read<GroupCubit>();
  int? _activePoetId;
  StreamSubscription? _voiceSubscription;

  @override
  void initState() {
    super.initState();
    // Whose turn it is now; the voice stream says when it changes.
    _activePoetId = _cubit.state.activePoetId;
    _voiceSubscription = _cubit.voiceStream.listen((data) {
      // Only the turn's own messages: a verse, crowd or stop-all message
      // carries no poetId and would blank the glow.
      if (!GroupCubit.carriesTurn(data) || !mounted) return;
      setState(() => _activePoetId = data['poetId'] == null
          ? null
          : int.tryParse(data['poetId'].toString()));
    });
  }

  @override
  void dispose() {
    _voiceSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Presence and the active poet's mic (32a) change on duel events.
    return ValueListenableBuilder<int>(
      valueListenable: _cubit.duelTick,
      builder: (context, _, __) {
        final group = widget.group;
        final poets = group.groupPoets ?? [];
        final open = group.status == GroupStatus.finished
            ? 0
            : math.max(0, group.requiredPoets - poets.length);
        final count = math.max(1, poets.length + open);
        final slot = widget.width / count;
        final compact = count >= 4;
        return SizedBox(
          width: widget.width,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, poet) in poets.indexed)
                SizedBox(
                  key: ValueKey('seat-${poet.id}'),
                  width: slot,
                  child: animate_do.ZoomIn(
                    duration: const Duration(milliseconds: 400),
                    child: PoetSeat(
                      order: i + 1,
                      username: poet.userName ?? '',
                      imageUrl: poet.userImage,
                      isActive: _activePoetId == poet.id,
                      isAway: poet.isAway,
                      activity: _cubit.recordingStateOf(poet.id),
                      onTap: () => openUserProfile(context, poet.id),
                      onLongPress: _cubit.canBlockUser(poet.id)
                          ? () => GroupBlockUtils.confirmBlock(context,
                              userId: poet.id!, name: poet.userName ?? '')
                          : null,
                      showRemoveButton: _cubit.canRemovePoet(poet),
                      onRemove: () =>
                          _cubit.removeMember(poet.id!, InvitedUserRole.poet),
                      compact: compact,
                    ),
                  ),
                ),
              for (var i = 0; i < open; i++)
                SizedBox(
                  key: ValueKey('open-$i'),
                  width: slot,
                  child: PoetSeat.empty(compact: compact),
                ),
            ],
          ),
        );
      },
    );
  }
}
