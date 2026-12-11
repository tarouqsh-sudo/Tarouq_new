// import 'package:appinio_social_share/appinio_social_share.dart';
import 'dart:io';

import 'package:appinio_social_share/appinio_social_share.dart';
import 'package:dio/dio.dart'; // Import Dio for downloading
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:path_provider/path_provider.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/post/cubit/post_cubit.dart';
import 'package:tarouq/app/features/post/local/post_comments_sheets.dart';
import 'package:tarouq/app/features/post/local/reel_more_options_icon.dart';
import 'package:tarouq/app/features/post/model/post_model.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/core/utils/easy_loading_config.dart';
import 'package:tarouq/core/utils/sheet_util.dart';

class PostInteractiveButtons extends StatefulWidget {
  final bool isMyPost;
  const PostInteractiveButtons(
      {super.key, required this.post, required this.isMyPost});

  final PostModel post;

  @override
  State<PostInteractiveButtons> createState() => _PostInteractiveButtonsState();
}

class _PostInteractiveButtonsState extends State<PostInteractiveButtons> {
  final DefaultCacheManager _cacheManager = DefaultCacheManager();
  int likesCount = 0;
  int commentsCount = 0;
  final AppinioSocialShare _appinioSocialShare = AppinioSocialShare();

  @override
  void initState() {
    commentsCount = widget.post.commentsCount;
    super.initState();
  }

  Future<String?> _downloadMediaToTempFile(String url, String fileName) async {
    try {
      // First check if the file exists in cache
      final FileInfo? fileInfo = await _cacheManager.getFileFromCache(url);

      if (fileInfo != null) {
        debugPrint('File found in cache: ${fileInfo.file.path}');
        return fileInfo.file.path;
      }

      // If not in cache, download and cache it
      final File file = await _cacheManager.getSingleFile(url);
      debugPrint('File downloaded and cached: ${file.path}');
      return file.path;
    } catch (e) {
      debugPrint('Error getting media file: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
        bottom: 18.h,
        left: 2.w,
        child: Column(
          children: [
            BlocConsumer<PostCubit, PostState>(
              listener: (context, state) {
                switch (state.status) {
                  case Status.loaded:
                    setState(() {
                      commentsCount = state.items.length;
                    });

                    break;
                  default:
                }
                switch (state.likeStatus) {
                  case LikeStatus.failed:
                    widget.post.likeStatus = !widget.post.likeStatus!;
                    widget.post.likeCount += widget.post.likeStatus! ? 1 : -1;
                    AppSnackbars.showSnackBar(
                        context, 'حدث خطأ اثناء التعديل', Colors.red);
                    break;
                  default:
                }
              },
              builder: (context, state) {
                return InkWell(
                    onTap: () async {
                      if (await context.isGuestUser() ?? false) return;
                      setState(() {
                        widget.post.likeStatus = !widget.post.likeStatus!;
                        widget.post.likeCount +=
                            widget.post.likeStatus! ? 1 : -1;
                      });
                      context.read<PostCubit>().likeOnPost(widget.post.id,
                          isDelete: !widget.post.likeStatus!);
                    },
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 1.5.h),
                      child: Column(
                        children: [
                          widget.post.likeStatus == false
                              ? const Icon(CupertinoIcons.suit_heart,
                                  size: 25, color: Colors.white)
                              : const Icon(CupertinoIcons.heart_fill,
                                  size: 25, color: Colors.red),
                          Texts.xSmall(widget.post.likeCount.toString(),
                              color: Colors.white),
                        ],
                      ),
                    ));
              },
            ),
            InkWell(
              onTap: () {
                context
                    .read<PostCubit>()
                    .fetchPostComments(postId: widget.post.id, refresh: true);
                showSheet(context, PostCommentsBottomSheet(post: widget.post),
                    isScrollControlled: true);
              },
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 1.5.h),
                child: Column(
                  children: [
                    const Icon(CupertinoIcons.chat_bubble_text_fill,
                        size: 25, color: Colors.white),
                    Texts.xSmall(commentsCount.toString(), color: Colors.white),
                  ],
                ),
              ),
            ),
            BlocListener<PostCubit, PostState>(
              listenWhen: (previous, current) =>
                  previous.createOrUpdatePostStatus !=
                  current.createOrUpdatePostStatus,
              listener: (context, state) {
                state.createOrUpdatePostStatus == Status.loading
                    ? Loader.show()
                    : Loader.dismiss();
                switch (state.createOrUpdatePostStatus) {
                  case Status.loaded:
                    if (state.updatedPost != null) {
                      context
                          .read<ProfileCubit>()
                          .handlePostUpdate(state.updatedPost!);
                    }
                    AppSnackbars.showSnackBar(
                        context, 'تم تحويل الخصوصية الى عامة', Colors.green);
                    break;
                  case Status.failed:
                    AppDialogs.failedDialog(context,
                        contentText: state.error!.toString());
                    break;
                  default:
                }
              },
              child: widget.isMyPost
                  ? InkWell(
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          backgroundColor: Colors.transparent,
                          builder: (context) => Container(
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(20)),
                            ),
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('مشاركة المنشور',
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold)),
                                const SizedBox(height: 20),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    // _shareOption(
                                    //   icon: AppAssets.tiktok,
                                    //   label: 'تيك توك',
                                    //   onTap: () async {
                                    //     try {
                                    //       String? localPath;
                                    //       if (widget.post.mediaType ==
                                    //           BlogModelMediaType.image) {
                                    //         localPath =
                                    //             await _downloadMediaToTempFile(
                                    //                 widget.post.media,
                                    //                 '${widget.post.id}.jpg');
                                    //       } else if (widget.post.mediaType ==
                                    //           BlogModelMediaType.video) {
                                    //         localPath =
                                    //             await _downloadMediaToTempFile(
                                    //                 widget.post.media,
                                    //                 '${widget.post.id}.mp4');
                                    //       }

                                    //       if (localPath != null) {
                                    //         await _appinioSocialShare.android
                                    //             .shareToTiktokStatus(
                                    //                 [localPath]);
                                    //       } else {
                                    //         throw Exception(
                                    //             'Failed to get local media path.');
                                    //       }
                                    //     } catch (e) {
                                    //       ScaffoldMessenger.of(context)
                                    //           .showSnackBar(
                                    //         SnackBar(
                                    //             content: Text(
                                    //                 'Failed to share to TikTok: $e')),
                                    //       );
                                    //     }
                                    //     Navigator.pop(context);
                                    //   },
                                    // ),
                                    _shareOption(
                                      icon: AppAssets.twitterCircle,
                                      label: 'تويتر',
                                      onTap: () async {
                                        try {
                                          String? localPath;
                                          if (widget.post.mediaType ==
                                              BlogModelMediaType.image) {
                                            localPath =
                                                await _downloadMediaToTempFile(
                                                    widget.post.media,
                                                    '${widget.post.id}.jpg');
                                          } else if (widget.post.mediaType ==
                                              BlogModelMediaType.video) {
                                            localPath =
                                                await _downloadMediaToTempFile(
                                                    widget.post.media,
                                                    '${widget.post.id}.mp4');
                                          }

                                          if (localPath != null) {
                                            await _appinioSocialShare.android
                                                .shareToTwitter(
                                                    widget.post.content ?? '',
                                                    localPath); // Twitter share takes image path and text
                                          } else {
                                            throw Exception(
                                                'Failed to get local media path.');
                                          }
                                        } catch (e) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                                content: Text(
                                                    'Failed to share to Twitter: $e')),
                                          );
                                        }
                                        Navigator.pop(context);
                                      },
                                    ),
                                    // _shareOption(
                                    //   icon: Icons
                                    //       .camera_alt, // Using a generic camera icon for Instagram
                                    //   label: 'Instagram',
                                    //   onTap: () async {
                                    //     try {
                                    //       String? localPath;
                                    //       if (widget.post.mediaType ==
                                    //           BlogModelMediaType.image) {
                                    //         localPath =
                                    //             await _downloadMediaToTempFile(
                                    //                 widget.post.media,
                                    //                 '${widget.post.id}.jpg');
                                    //         if (localPath != null) {
                                    //           await _appinioSocialShare.android
                                    //               .shareFilesToInstagramFeed(
                                    //                   [localPath]);
                                    //         } else {
                                    //           throw Exception(
                                    //               'Failed to get local image path.');
                                    //         }
                                    //       } else if (widget.post.mediaType ==
                                    //           BlogModelMediaType.video) {
                                    //         localPath =
                                    //             await _downloadMediaToTempFile(
                                    //                 widget.post.media,
                                    //                 '${widget.post.id}.mp4');
                                    //         if (localPath != null) {
                                    //           await _appinioSocialShare.android
                                    //               .shareToInstagramReels(
                                    //                   [localPath]);
                                    //         } else {
                                    //           throw Exception(
                                    //               'Failed to get local video path.');
                                    //         }
                                    //       }
                                    //     } catch (e) {
                                    //       ScaffoldMessenger.of(context)
                                    //           .showSnackBar(
                                    //         SnackBar(
                                    //             content: Text(
                                    //                 'Failed to share to Instagram: $e')),
                                    //       );
                                    //     }
                                    //     Navigator.pop(context);
                                    //   },
                                    // ),
                                    if (widget.post.isPublic == false)
                                      _shareOption(
                                        icon: AppAssets.blogger,
                                        label: 'المدونة',
                                        onTap: () {
                                          context
                                              .read<PostCubit>()
                                              .createOrUpdatePost(
                                                null,
                                                null,
                                                postId: widget.post.id,
                                                isPublic:
                                                    !widget.post.isPublic!,
                                              );
                                          Navigator.pop(context);
                                        },
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 1.5.h),
                        child: Column(
                          children: [
                            const Icon(CupertinoIcons.arrowshape_turn_up_right,
                                size: 25, color: whiteColor),
                            Texts.xSmall('مشاركة', color: Colors.white),
                          ],
                        ),
                      ),
                    )
                  // InkWell(
                  //     onTap: () {
                  //       // AppDialogs
                  //       context.read<PostCubit>().createOrUpdatePost(null, null,
                  //           postId: widget.post.id,
                  //           isPublic: !widget.post.isPublic!);
                  //     },
                  //     child: Padding(
                  //         padding: EdgeInsets.symmetric(vertical: 1.5.h),
                  //         child: Column(
                  //           children: [
                  //             Icon(CupertinoIcons.arrowshape_turn_up_right,
                  //                 size: 25, color: whiteColor),
                  //             Texts.xSmall('مشاركة', color: Colors.white),
                  //           ],
                  //         )),
                  //   )
                  : const SizedBox.shrink(),
            ),
            if (widget.isMyPost)
              ReelMoreOptionsIcon(context: context, post: widget.post)
          ],
        ));
  }

  Widget _shareOption({
    required dynamic icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon is IconData
              ? Icon(icon, size: 40)
              : SvgPicture.asset(icon, width: 40, height: 40),
          const SizedBox(height: 8),
          Text(label),
        ],
      ),
    );
  }
}
