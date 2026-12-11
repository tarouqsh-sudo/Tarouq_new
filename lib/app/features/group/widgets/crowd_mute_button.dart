import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/core/database/boxes/preferences_box.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/core/utils/dependencies.dart';

/// The duel's top bar button that mutes or unmutes the crowd (chant and
/// claps) on this phone only, for anyone in the room. Shows the state:
/// 🔊 playing, 🔇 muted. The choice is kept for the next duels.
class CrowdMuteButton extends StatelessWidget {
  const CrowdMuteButton({super.key});

  void _toggle(BuildContext context, GroupCubit groupCubit) {
    final muted = !groupCubit.crowdMix.muted;
    groupCubit.crowdMix.update(muted: muted);
    getIt<PreferencesBox>().setDuelCrowdMuted(muted);
    AppSnackbars.showSnackBar(
        context,
        muted
            ? 'تم كتم صوت الصف والتصفيق على جهازك'
            : 'تم تشغيل صوت الصف والتصفيق',
        primaryColor);
  }

  @override
  Widget build(BuildContext context) {
    final groupCubit = context.read<GroupCubit>();
    return ListenableBuilder(
      listenable: groupCubit.crowdMix,
      builder: (context, _) {
        final muted = groupCubit.crowdMix.muted;
        return CircleAvatar(
          radius: 15,
          child: IconButton(
            padding: EdgeInsets.zero,
            tooltip: muted ? 'تشغيل صوت الصف' : 'كتم صوت الصف',
            onPressed: () => _toggle(context, groupCubit),
            icon: Icon(
              muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              size: 20,
            ),
          ),
        );
      },
    );
  }
}
