import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/gifts/cubit/gifts_cubit.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/app_image.dart';
import 'package:tarouq/core/utils/easy_loading_config.dart';

/// Pick a poet of the duel and a gift of its theme, then send. A dark teal
/// sheet in the gift banner's colours.
class GiftsBottomSheet extends StatefulWidget {
  final GroupModel group;
  const GiftsBottomSheet({super.key, required this.group});

  @override
  State<GiftsBottomSheet> createState() => _GiftsBottomSheetState();
}

class _GiftsBottomSheetState extends State<GiftsBottomSheet> {
  static const _gold = Color(0xffFFE08A);
  static const _top = Color(0xff0B3F3C);

  Gift? selectedGift;
  int? selectedPoetId;

  /// The server's poet list, once a send was refused for its receiver.
  List<GroupMember>? _poets;

  /// 422 on `to_user_id`: the receiver is no longer a poet of this duel.
  /// Show the duel's current poets and drop the choice if it left.
  Future<void> _refreshPoets() async {
    try {
      final group = await context
          .read<GroupCubit>()
          .repo
          .getGroupDetail(groupId: widget.group.id);
      if (!mounted) return;
      setState(() {
        _poets = group.databaseGroupPoets ?? [];
        if (!_poets!.any((p) => p.id == selectedPoetId)) selectedPoetId = null;
      });
    } catch (_) {
      // Keep the list we have; the dialog already said why.
    }
  }

  void _send() {
    context.read<GiftsCubit>().sendGift(
          userId: selectedPoetId!,
          giftId: selectedGift!.id,
          groupId: widget.group.id,
          diamond: selectedGift!.diamond,
        );
  }

  @override
  Widget build(BuildContext context) {
    final gifts = widget.group.theme!.gifts;
    final poets = _poets ?? widget.group.databaseGroupPoets ?? [];
    final text = Theme.of(context).textTheme;

    return BlocListener<GiftsCubit, GiftsState>(
      listenWhen: (previous, current) =>
          previous.sendGiftStatus != current.sendGiftStatus,
      listener: (context, state) {
        state.sendGiftStatus == Status.loading
            ? Loader.show()
            : Loader.dismiss();
        if (state.sendGiftStatus == Status.loaded) {
          // No snackbar: the room's gift banner (46a) is the confirmation.
          Navigator.pop(context);
        } else if (state.sendGiftStatus == Status.failed) {
          AppDialogs.failedDialog(context, networkError: state.error);
          if (state.error?.response?.statusCode == 422) _refreshPoets();
        }
      },
      child: DraggableScrollableSheet(
        initialChildSize: 0.62,
        minChildSize: 0.45,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, controller) {
          return DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_top, primaryColor],
              ),
            ),
            // The send button stays at the bottom while the gifts scroll.
            child: Column(
              children: [
                Expanded(child: _content(controller, poets, gifts, text)),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: _SendButton(
                      gift: selectedGift,
                      poetChosen: selectedPoetId != null,
                      ready: selectedGift != null && selectedPoetId != null,
                      onPressed: _send,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _content(ScrollController controller, List<GroupMember> poets,
      List<Gift> gifts, TextTheme text) {
    return CustomScrollView(
      controller: controller,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    const Icon(Icons.card_giftcard_rounded,
                        color: _gold, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('أرسل هدية',
                          style: text.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700)),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded,
                          color: Colors.white.withOpacity(0.8)),
                    ),
                  ],
                ),
                _label('إلى', text),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 104,
            child: poets.isEmpty
                ? Center(
                    child: Text('لا يوجد شعراء في هذه المحاورة',
                        style:
                            text.bodyMedium?.copyWith(color: Colors.white70)))
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: poets.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (context, i) {
                      final poet = poets[i];
                      return _PoetChoice(
                        poet: poet,
                        selected: selectedPoetId == poet.id,
                        onTap: () => setState(() => selectedPoetId = poet.id),
                      );
                    },
                  ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: _label('الهدايا', text),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid.builder(
            itemCount: gifts.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.78,
            ),
            itemBuilder: (context, i) {
              final gift = gifts[i];
              return _GiftTile(
                gift: gift,
                selected: selectedGift?.id == gift.id,
                onTap: () => setState(() =>
                    selectedGift = selectedGift?.id == gift.id ? null : gift),
              );
            },
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
      ],
    );
  }

  Widget _label(String s, TextTheme text) => Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 6),
        child: Text(s,
            style: text.bodySmall?.copyWith(
                color: Colors.white.withOpacity(0.65),
                fontWeight: FontWeight.w600)),
      );
}

/// A poet to send to: the avatar with a gold ring and a tick when chosen.
class _PoetChoice extends StatelessWidget {
  final GroupMember poet;
  final bool selected;
  final VoidCallback onTap;

  const _PoetChoice(
      {required this.poet, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const gold = _GiftsBottomSheetState._gold;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 78,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: selected ? gold : Colors.white.withOpacity(0.25),
                        width: selected ? 2.5 : 1),
                  ),
                  child: AppCachedImage(
                      url: poet.userImage, isCircular: true, radius: 24),
                ),
                if (selected)
                  const PositionedDirectional(
                    bottom: -2,
                    end: -2,
                    child: CircleAvatar(
                      radius: 10,
                      backgroundColor: gold,
                      child: Icon(Icons.check_rounded,
                          size: 14, color: primaryColor),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              poet.userName ?? poet.username ?? '',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: selected ? gold : Colors.white,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

/// A gift of the duel's theme with its price.
class _GiftTile extends StatelessWidget {
  final Gift gift;
  final bool selected;
  final VoidCallback onTap;

  const _GiftTile(
      {required this.gift, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const gold = _GiftsBottomSheetState._gold;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: selected ? 1.04 : 1,
        duration: const Duration(milliseconds: 150),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(selected ? 0.16 : 0.07),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: selected ? gold : Colors.white.withOpacity(0.12),
                width: selected ? 2 : 1),
          ),
          child: Column(
            children: [
              Expanded(
                child: CachedNetworkImage(
                  imageUrl: gift.icon,
                  fit: BoxFit.contain,
                  errorWidget: (_, __, ___) => Icon(Icons.card_giftcard_rounded,
                      color: Colors.white.withOpacity(0.5)),
                ),
              ),
              const SizedBox(height: 6),
              Text(gift.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.diamond_rounded, color: gold, size: 12),
                  const SizedBox(width: 3),
                  Text('${gift.diamond}',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: gold, fontWeight: FontWeight.w700)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "أرسل <gift> · <price>" once a poet and a gift are chosen.
class _SendButton extends StatelessWidget {
  final Gift? gift;
  final bool poetChosen;
  final bool ready;
  final VoidCallback onPressed;

  const _SendButton(
      {required this.gift,
      required this.poetChosen,
      required this.ready,
      required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        fontSize: 15,
        color: ready ? primaryColor : Colors.white.withOpacity(0.55));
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
        child: ready
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('أرسل ${gift!.name}', style: style),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text('·', style: style),
                  ),
                  const Icon(Icons.diamond_rounded,
                      color: primaryColor, size: 16),
                  const SizedBox(width: 3),
                  Text('${gift!.diamond}', style: style),
                ],
              )
            : Text(
                gift != null
                    ? 'اختر الشاعر'
                    : poetChosen
                        ? 'اختر الهدية'
                        : 'اختر الشاعر والهدية',
                style: style),
      ),
    );
  }
}
