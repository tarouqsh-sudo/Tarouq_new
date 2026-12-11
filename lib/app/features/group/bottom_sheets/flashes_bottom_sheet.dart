import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/easy_loading_config.dart';

/// Pick one of the theme's flash voices and send it (47a: it plays for the
/// room and adds a line to the comments). A host also gets the flash switch
/// here; while flashes are off nobody can send, hosts included. Dark teal,
/// like the gift sheet.
class FlashesBottomSheet extends StatefulWidget {
  final GroupModel group;
  const FlashesBottomSheet({super.key, required this.group});

  @override
  State<FlashesBottomSheet> createState() => _FlashesBottomSheetState();
}

class _FlashesBottomSheetState extends State<FlashesBottomSheet> {
  static const _gold = Color(0xffFFE08A);
  static const _top = Color(0xff0B3F3C);

  Flash? selectedFlash;
  late final GroupCubit _cubit = context.read<GroupCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.flashesEnabled.addListener(_onFlashesSwitch);
  }

  @override
  void dispose() {
    _cubit.flashesEnabled.removeListener(_onFlashesSwitch);
    super.dispose();
  }

  /// Flashes turned off: close the sheet, except for a host, who keeps it
  /// to turn them back on.
  void _onFlashesSwitch() {
    if (!_cubit.flashesEnabled.value && !_cubit.isHost && mounted) {
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final flashes = widget.group.theme!.flashs;
    final text = Theme.of(context).textTheme;

    return BlocListener<GroupCubit, GroupState>(
      listenWhen: (previous, current) =>
          previous.sendFlashStatus != current.sendFlashStatus,
      listener: (context, state) {
        state.sendFlashStatus == Status.loading
            ? Loader.show()
            : Loader.dismiss();
        // No snackbar: the flash's line in the comments confirms it. A
        // refusal is told by the cubit's notice.
        if (state.sendFlashStatus == Status.loaded) Navigator.pop(context);
      },
      child: DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, controller) => DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_top, primaryColor],
            ),
          ),
          child: ValueListenableBuilder<bool>(
            valueListenable: _cubit.flashesEnabled,
            builder: (context, enabled, _) => Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    controller: controller,
                    slivers: [
                      SliverToBoxAdapter(child: _header(enabled, text)),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        sliver: SliverOpacity(
                          opacity: enabled ? 1 : 0.4,
                          sliver: SliverIgnorePointer(
                            ignoring: !enabled,
                            sliver: SliverGrid.builder(
                              itemCount: flashes.length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                                childAspectRatio: 2.4,
                              ),
                              itemBuilder: (context, i) {
                                final flash = flashes[i];
                                return _FlashChip(
                                  flash: flash,
                                  selected: selectedFlash?.id == flash.id,
                                  onTap: () => setState(() => selectedFlash =
                                      selectedFlash?.id == flash.id
                                          ? null
                                          : flash),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: enabled
                        ? _SendButton(
                            flash: selectedFlash,
                            onPressed: () => _cubit.sendFlash(
                                flash: selectedFlash!,
                                groupId: widget.group.id),
                          )
                        : const _FlashesClosedBar(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(bool enabled, TextTheme text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 8),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Row(
              children: [
                const Icon(Icons.bolt_rounded, color: _gold, size: 24),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('الرسائل الفورية',
                      style: text.titleMedium?.copyWith(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                ),
                // 47a: hosts only (the owner, a manager, a pool's host).
                if (_cubit.isHost) _FlashesToggle(enabled: enabled),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded,
                      color: Colors.white.withOpacity(0.8)),
                ),
              ],
            ),
          ],
        ),
      );
}

/// A flash voice by its title.
class _FlashChip extends StatelessWidget {
  final Flash flash;
  final bool selected;
  final VoidCallback onTap;

  const _FlashChip(
      {required this.flash, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const gold = _FlashesBottomSheetState._gold;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(selected ? 0.16 : 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: selected ? gold : Colors.white.withOpacity(0.12),
              width: selected ? 2 : 1),
        ),
        child: Text(
          flash.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: selected ? gold : Colors.white,
              fontWeight: FontWeight.w600,
              height: 1.2),
        ),
      ),
    );
  }
}

/// The host's switch (47a): turns flashes off for everyone, or back on. The
/// sheet changes when the server says so; meanwhile the switch waits.
class _FlashesToggle extends StatefulWidget {
  const _FlashesToggle({required this.enabled});

  /// Flashes are on now: a tap turns them off.
  final bool enabled;

  @override
  State<_FlashesToggle> createState() => _FlashesToggleState();
}

class _FlashesToggleState extends State<_FlashesToggle> {
  bool _busy = false;

  Future<void> _toggle() async {
    if (_busy) return;
    setState(() => _busy = true);
    await context.read<GroupCubit>().setFlashesEnabled(!widget.enabled);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.enabled
        ? const Color(0xffFFB4AB)
        : _FlashesBottomSheetState._gold;
    return TextButton.icon(
      onPressed: _busy ? null : _toggle,
      style: TextButton.styleFrom(
        foregroundColor: color,
        disabledForegroundColor: color.withOpacity(0.6),
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        shape: StadiumBorder(side: BorderSide(color: color.withOpacity(0.45))),
      ),
      icon: _busy
          ? SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: color))
          : Icon(widget.enabled ? Icons.flash_off : Icons.flash_on, size: 18),
      label: Text(
        widget.enabled ? 'إيقاف الفلاشات' : 'تفعيل الفلاشات',
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

/// "أرسل <flash>" once one is chosen.
class _SendButton extends StatelessWidget {
  final Flash? flash;
  final VoidCallback onPressed;

  const _SendButton({required this.flash, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final ready = flash != null;
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: ready ? onPressed : null,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: whiteColor,
          disabledBackgroundColor: Colors.white.withOpacity(0.1),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        ),
        child: Text(
          ready ? 'أرسل «${flash!.name}»' : 'اختر رسالة',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: ready ? primaryColor : Colors.white.withOpacity(0.55)),
        ),
      ),
    );
  }
}

/// In the send button's place while a host has turned flashes off (47a).
class _FlashesClosedBar extends StatelessWidget {
  const _FlashesClosedBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_outline_rounded,
              size: 18, color: Colors.white.withOpacity(0.75)),
          const SizedBox(width: 8),
          Text('الفلاشات مغلقة',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withOpacity(0.75))),
        ],
      ),
    );
  }
}
