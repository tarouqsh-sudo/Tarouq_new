import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:sleek_circular_slider/sleek_circular_slider.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AudioControlDialog extends StatefulWidget {
  final double initialAudienceSpeed;
  final double initialClappingSpeed;

  const AudioControlDialog({
    super.key,
    required this.initialAudienceSpeed,
    required this.initialClappingSpeed,
  });

  @override
  State<AudioControlDialog> createState() => _AudioControlDialogState();
}

class _AudioControlDialogState extends State<AudioControlDialog> {
  late double audienceSpeed;
  late double clappingSpeed;
  late double originalAudienceSpeed;
  late double originalClappingSpeed;

  @override
  void initState() {
    super.initState();
    audienceSpeed = widget.initialAudienceSpeed;
    clappingSpeed = widget.initialClappingSpeed;
    originalAudienceSpeed = widget.initialAudienceSpeed;
    originalClappingSpeed = widget.initialClappingSpeed;
  }

  void _handleConfirm() {
    context.read<GroupCubit>().sendCustomSpeedAudio(
          applauseSpeed: clappingSpeed,
          audienceSpeed: audienceSpeed,
        );
    Navigator.of(context).pop();
  }

  void _handleCancel() {
    final groupCubit = context.read<GroupCubit>();
    groupCubit.audienceAudioPlayer.setSpeed(originalAudienceSpeed);
    groupCubit.clappingPlayer.setSpeed(originalClappingSpeed);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final groupCubit = context.read<GroupCubit>();
    return AlertDialog(
      title: const Text('ضبط مستوى الصوت'),
      content: SizedBox(
        height: 450,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Column(
              children: [
                const Text('سرعة صوت الجمهور'),
                SizedBox(height: 1.h),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SleekCircularSlider(
                      innerWidget: (percentage) {
                        return Center(
                          child: Text(
                            '${audienceSpeed.toStringAsFixed(2)}x',
                            style: const TextStyle(
                              color: secondaryColor,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                      appearance: CircularSliderAppearance(
                        customWidths: CustomSliderWidths(
                          trackWidth: 20,
                          progressBarWidth: 20,
                        ),
                        customColors: CustomSliderColors(
                          trackColor: Colors.grey[300],
                          progressBarColor: secondaryColor,
                        ),
                        size: 150,
                      ),
                      min: 0.1,
                      max: 3.0,
                      initialValue: audienceSpeed,
                      onChange: (value) {
                        setState(() {
                          audienceSpeed = value;
                        });
                        groupCubit.audienceAudioPlayer.setSpeed(value);
                      },
                    ),
                  ],
                ),
              ],
            ),
            Column(
              children: [
                const Text('سرعة صوت التصفيق'),
                SizedBox(height: 1.h),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SleekCircularSlider(
                      innerWidget: (percentage) {
                        return Center(
                          child: Text(
                            '${clappingSpeed.toStringAsFixed(2)}x',
                            style: const TextStyle(
                              color: primaryColor,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                      appearance: CircularSliderAppearance(
                          customWidths: CustomSliderWidths(
                              trackWidth: 20, progressBarWidth: 20),
                          customColors: CustomSliderColors(
                            trackColor: Colors.grey[300],
                            progressBarColor: primaryColor,
                          ),
                          size: 150),
                      min: 0.1,
                      max: 3.0,
                      initialValue: clappingSpeed,
                      onChange: (value) {
                        setState(() {
                          clappingSpeed = value;
                        });
                        groupCubit.clappingPlayer.setSpeed(value);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _handleCancel, child: const Text('إلغاء')),
        TextButton(onPressed: _handleConfirm, child: const Text('تأكيد')),
      ],
    );
  }
}
