import 'dart:developer';
import 'dart:io';
import 'package:better_player_plus/better_player_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_svg/svg.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/post/cubit/post_cubit.dart';
import 'package:tarouq/app/features/post/local/select_media_item.dart';
import 'package:tarouq/app/features/post/model/post_model.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/input_field.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/app_image.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/core/utils/easy_loading_config.dart';
import 'package:video_compress/video_compress.dart';

import '../../../../core/utils/app_assets.dart';
import '../../../global/widgets/button.dart';

class CreatePostScreen extends StatefulWidget {
  static const routeName = '/CreatePostScreen';
  final PostModel? post;

  const CreatePostScreen({super.key, this.post});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  static const double reelsAspectRatio = 9 / 16;
  bool _isCompressing = false;
  File? _compressedVideo;
  late final UserModel? _user;
  BetterPlayerController? _controller;
  final ScrollController _scrollController = ScrollController();
  late TextEditingController _contentController;
  bool get isEditMode => widget.post != null;
  File _selectedMediaFile = File('');
  bool _isSelectedVideo = false;
  bool _isPlayingVideo = true;
  bool _isNetworkMedia = false;
  bool _isPublic = false;

  @override
  void initState() {
    super.initState();
    _contentController = TextEditingController(text: widget.post?.content);
    _user = context.read<ProfileCubit>().getCachedUser();
    if (isEditMode && widget.post?.media != null) {
      if (widget.post!.media.startsWith('http')) {
        _isNetworkMedia = true;
        if (widget.post?.mediaType == BlogModelMediaType.video) {
          _isSelectedVideo = true;
          initBetterPlayerController(url: widget.post!.media);
        }
      } else {
        _selectedMediaFile = File(widget.post!.media);
        if (widget.post?.mediaType == BlogModelMediaType.video) {
          _isSelectedVideo = true;
          initBetterPlayerController(selectedFile: _selectedMediaFile);
        }
      }
    }
    // Initialize isPublic based on the post if in edit mode
    if (isEditMode && widget.post?.isPublic != null) {
      _isPublic = widget.post!.isPublic!;
    }
  }

  Future<File?> compressImage(File file) async {
    try {
      // First crop the image
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: file.absolute.path,
        aspectRatio: const CropAspectRatio(ratioX: 9, ratioY: 16),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'تعديل الصورة',
            toolbarColor: primaryColor,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.ratio16x9,
            lockAspectRatio: true,
            hideBottomControls: true,
            // backgroundColor: Colors.black,
            dimmedLayerColor: Colors.black,
            showCropGrid: false,
          ),
          IOSUiSettings(
            title: 'تعديل الصورة',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
            minimumAspectRatio: 9 / 16,
            aspectRatioPickerButtonHidden: true,
          ),
        ],
      );

      if (croppedFile == null) return null;
      final croppedImage = File(croppedFile.path);

      try {
        // Then compress if needed
        final fileSize = await croppedImage.length();
        if (fileSize <= 2 * 1024 * 1024) return croppedImage;

        final result = await FlutterImageCompress.compressAndGetFile(
          croppedImage.path,
          '${croppedImage.path}_compressed.jpg',
          quality: 80,
          minWidth: 1024,
          minHeight: 1024,
        );

        return result != null
            ? File(result.path)
            : croppedImage; // Return original cropped image if compression fails
      } catch (e) {
        log('Image compression error: $e');
        return croppedImage; // Return original cropped image if compression fails
      }
    } catch (e) {
      log('Image cropping/compression error: $e');
      if (!mounted) return null;
      AppSnackbars.showSnackBar(
          context, 'حدث خطأ في معالجة الصورة', Colors.red);
      return null;
    }
  }

  Future<void> _startVideoCompression(File videoFile) async {
    setState(() => _isCompressing = true);
    try {
      final fileSize = await videoFile.length();
      log('Original video size: ${(fileSize / 1024 / 1024).toStringAsFixed(2)} MB');

      File? compressedFile;
      if (fileSize <= 5 * 1024 * 1024) {
        compressedFile = videoFile;
      } else {
        // First attempt with medium quality
        var info = await VideoCompress.compressVideo(
          videoFile.path,
          quality: VideoQuality.MediumQuality,
          deleteOrigin: false,
        );

        if (info?.file != null) {
          var compressedSize = await info!.file!.length();
          log('First compression video size: ${(compressedSize / 1024 / 1024).toStringAsFixed(2)} MB');

          if (compressedSize > 5 * 1024 * 1024) {
            info = await VideoCompress.compressVideo(
              videoFile.path,
              quality: VideoQuality.LowQuality,
              deleteOrigin: false,
            );

            if (info?.file != null) {
              compressedSize = await info!.file!.length();
              log('Second compression video size: ${(compressedSize / 1024 / 1024).toStringAsFixed(2)} MB');
            }
          }
          compressedFile = info?.file;
        }
      }

      if (compressedFile != null) {
        final finalSize = await compressedFile.length();
        if (finalSize > 5 * 1024 * 1024) {
          AppSnackbars.showSnackBar(
              context,
              'حجم الفيديو كبير جداً، الرجاء اختيار فيديو اصغر حجماً',
              Colors.red);
          setState(() {
            _selectedMediaFile = File('');
            _isSelectedVideo = false;
            _controller?.dispose();
          });
        } else {
          setState(() {
            _compressedVideo = compressedFile;
          });
        }
      } else {
        AppSnackbars.showSnackBar(context,
            'فشل في ضغط الفيديو، الرجاء المحاولة مرة أخرى', Colors.red);
      }
    } catch (e) {
      log('Video compression error: $e');
      AppSnackbars.showSnackBar(
          context, 'حدث خطأ اثناء ضغط الفيديو', Colors.red);
    } finally {
      setState(() => _isCompressing = false);
    }
  }

  void _handleSubmit() async {
    if (!_isNetworkMedia && _selectedMediaFile.path.isEmpty) {
      AppSnackbars.showSnackBar(
          context, 'الرجاء اخيتار صورة او فيديو', Colors.red);
      return;
    }

    if (_isCompressing) {
      AppSnackbars.showSnackBar(
          context, 'الرجاء الانتظار حتى يتم ضغط الفيديو', Colors.orange);
      return;
    }

    final content = _contentController.text.trim();
    final fileToUpload = _isSelectedVideo
        ? (_compressedVideo ?? _selectedMediaFile)
        : _selectedMediaFile;

    await context.read<PostCubit>().createOrUpdatePost(
        _isNetworkMedia ? null : fileToUpload, content.isEmpty ? null : content,
        postId: widget.post?.id, isPublic: _isPublic);
  }

  void initBetterPlayerController({File? selectedFile, String? url}) {
    _controller?.dispose();
    if (!_isPlayingVideo) {
      _isPlayingVideo = true;
      setState(() {});
    }

    final dataSource = selectedFile != null
        ? BetterPlayerDataSource(
            BetterPlayerDataSourceType.file, selectedFile.path)
        : BetterPlayerDataSource(
            BetterPlayerDataSourceType.network,
            url!,
            bufferingConfiguration: const BetterPlayerBufferingConfiguration(),
            cacheConfiguration: const BetterPlayerCacheConfiguration(
                maxCacheFileSize: 100 * 1024 * 1024,
                maxCacheSize: 1000 * 1024 * 1024,
                preCacheSize: 100 * 1024 * 1024,
                useCache: true),
          );
    _controller = BetterPlayerController(
      const BetterPlayerConfiguration(
        // aspectRatio: 1 / 1,
        // fit: BoxFit.fitHeight,
        aspectRatio: reelsAspectRatio,
        autoPlay: true,
        fit: BoxFit.cover,
        // rotation: 0,
        controlsConfiguration: BetterPlayerControlsConfiguration(
          enableFullscreen: true,
          enableMute: false,
          enablePip: false,
          enableOverflowMenu: false,
          enablePlayPause: false,
          enablePlaybackSpeed: false,
          enableSkips: false,
          enableRetry: true,
          fullscreenEnableIcon: Icons.fullscreen,
          enableAudioTracks: false,
          controlsHideTime: Duration.zero,
          showControls: false,
        ),
      ),
      betterPlayerDataSource: dataSource,
    );

    Future.delayed(const Duration(milliseconds: 500), () {
      _scrollController.jumpTo(
        _scrollController.position.maxScrollExtent,
      );
    });

    _controller?.removeEventsListener((p0) => p0);
    _controller?.addEventsListener((p0) {
      if (p0.betterPlayerEventType == BetterPlayerEventType.finished) {
        _controller?.seekTo(const Duration(seconds: 0));
        _controller?.play();
      }
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PostCubit, PostState>(
      listenWhen: (previous, current) =>
          previous.createOrUpdatePostStatus != current.createOrUpdatePostStatus,
      listener: (context, state) {
        state.createOrUpdatePostStatus == Status.loading
            ? Loader.show()
            : Loader.dismiss();
        switch (state.createOrUpdatePostStatus) {
          case Status.loaded:
            context.pop(value: true);
            if (state.updatedPost != null) {
              context.read<ProfileCubit>().handlePostUpdate(state.updatedPost!);
            }
            AppSnackbars.showSnackBar(
                context,
                isEditMode
                    ? 'تم تعديل المنشور بنجاح'
                    : 'تم انشاء المنشور بنجاح',
                Colors.green);
            break;
          case Status.failed:
            AppDialogs.failedDialog(context,
                contentText: state.error!.toString());
            break;
          default:
        }
      },
      child: CustomScaffold(
        leadingWidth: 35.w,
        leadingAppBar: Row(
          children: [
            context.canPop()
                ? IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: SvgPicture.asset(AppAssets.backIcon,
                        width: 30, height: 30),
                  )
                : const SizedBox.shrink(),
            Padding(
                padding:
                    EdgeInsetsDirectional.only(start: context.canPop() ? 0 : 8),
                child:
                    Texts.medium(isEditMode ? 'تعديل منشور' : 'انشاء منشور')),
          ],
        ),
        withAppbar: true,
        withGradientBackground: false,
        actionsAppBar: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Button(
              onPressed: _handleSubmit,
              text: isEditMode ? 'تعديل' : 'نشر',
              textColor: blackColor,
              raduis: 4,
              buttonColor: sixColor,
              borderColor: sevenColor.withOpacity(.5),
              boarderWidth: .5,
              buttonWidth: 18.w,
              buttonHight: 8.5.w,
            ),
          )
        ],
        body: Padding(
          padding: EdgeInsets.only(top: 2.5.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 3.w),
                child: Row(
                  children: [
                    AppCachedImage(
                      url: _user!.image,
                      isCircular: true,
                    ),
                    SizedBox(width: 2.w),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Texts.headlineLarge(
                            _user.name,
                            style: TextStyle(
                              color: primaryColor,
                              fontSize: 20.px,
                              fontWeight: FontWeight.w400,
                            ),
                            maxLines: 1,
                          ),
                          if (_user.accountRole == 'poet' &&
                              _user.poet?.literaryTitle != null)
                            Texts.small(_user.poet?.literaryTitle ?? '')
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // SizedBox(height: 2.h),
              Expanded(
                child: ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  controller: _scrollController,
                  children: [
                    InputField(
                      controller: _contentController,
                      withBorder: false,
                      fillColor: Colors.transparent,
                      hintText: 'بماذا تفكر ؟',
                      hintTextStyle:
                          Ts.bodyMedium.copyWith(color: fourGreyColor),
                      keyboardType: TextInputType.multiline,
                      multiLine: true,
                    ),
                    if (_isSelectedVideo == false)
                      if (_selectedMediaFile.path.isNotEmpty || _isNetworkMedia)
                        SizedBox(
                          width: 70.w,
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: 2.w, vertical: 2.h),
                            child: Stack(
                              alignment: AlignmentDirectional.topEnd,
                              children: [
                                AspectRatio(
                                  aspectRatio: 9 / 16,
                                  child: _isNetworkMedia
                                      ? Image.network(
                                          widget.post!.media,
                                          // width: double.infinity,
                                        )
                                      : Image.file(
                                          _selectedMediaFile,
                                          fit: BoxFit.cover,
                                          // width: double.infinity,
                                        ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    setState(() {
                                      _selectedMediaFile = File('');
                                    });
                                  },
                                  icon: SvgPicture.asset(
                                    AppAssets.closeIcon,
                                    width: 20,
                                    height: 20,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    if (_isSelectedVideo)
                      if (_selectedMediaFile.path.isNotEmpty || _isNetworkMedia)
                        SizedBox(
                          width: 70.w,
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: 2.w, vertical: 2.h),
                            child: Stack(
                              alignment: AlignmentDirectional.topEnd,
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    if (_controller?.isPlaying() == true) {
                                      _isPlayingVideo = false;
                                      _controller?.pause();
                                    } else {
                                      _isPlayingVideo = true;
                                      _controller?.play();
                                    }
                                    setState(() {});
                                  },
                                  child: _controller != null
                                      ? AspectRatio(
                                          aspectRatio: 9 / 16,
                                          child: BetterPlayer(
                                              controller: _controller!))
                                      : const SizedBox(),
                                ),
                                if (!_isPlayingVideo)
                                  const Positioned(
                                      left: 0,
                                      right: 0,
                                      top: 0,
                                      bottom: 0,
                                      child: Icon(
                                        Icons.play_circle_outline_outlined,
                                        color: Colors.white,
                                        size: 40,
                                      )),
                                IconButton(
                                  onPressed: () {
                                    setState(() {
                                      if (_isNetworkMedia) {
                                        _isNetworkMedia = false;
                                      }
                                      _selectedMediaFile = File('');
                                      _controller?.dispose();
                                      _isSelectedVideo = false;
                                    });
                                  },
                                  icon: SvgPicture.asset(AppAssets.closeIcon,
                                      width: 20, height: 20),
                                ),
                              ],
                            ),
                          ),
                        )
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 1),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(_isPublic ? Icons.public : Icons.lock,
                                  color: primaryColor, size: 23),
                              SizedBox(width: 7.w),
                              Texts.headlineMedium(
                                  _isPublic ? 'منشور عام' : 'منشور خاص'),
                            ],
                          ),
                          if (!isEditMode)
                            Switch(
                              inactiveTrackColor: whiteColor,
                              value: _isPublic,
                              onChanged: (value) {
                                setState(() {
                                  _isPublic = value;
                                });
                              },
                              activeColor: primaryColor,
                            ),
                        ],
                      ),
                    ),
                    SelectMediaWidget(
                      mediaIcon: AppAssets.imageIcon,
                      mediaTitle: 'صورة من المعرض',
                      mediaType: MediaType.imageGallery,
                      onSelect: (fileSelected) async {
                        if (_selectedMediaFile.path.isNotEmpty) {
                          _controller?.dispose();
                        }

                        if (!mounted) return;
                        final compressedFile =
                            await compressImage(fileSelected);
                        if (!mounted) return;

                        // User cancelled cropping
                        if (compressedFile == null) return;

                        setState(() {
                          _selectedMediaFile = compressedFile;
                          _isSelectedVideo = false;
                          _isNetworkMedia = false;
                        });
                      },
                    ),
                    SelectMediaWidget(
                      mediaIcon: AppAssets.videoIcon,
                      mediaTitle: 'فيديو من المعرض',
                      mediaType: MediaType.videoGallery,
                      onSelect: (fileSelected) {
                        if (_selectedMediaFile.path.isNotEmpty) {
                          _controller?.dispose();
                        }
                        setState(() {
                          _selectedMediaFile = fileSelected;
                          _isSelectedVideo = true;
                          _isNetworkMedia = false;
                        });
                        initBetterPlayerController(selectedFile: fileSelected);
                        _startVideoCompression(fileSelected);
                      },
                    ),
                    SelectMediaWidget(
                      mediaIcon: AppAssets.imageCameraIcon,
                      mediaTitle: 'صورة من الكاميرا',
                      mediaType: MediaType.imageCamera,
                      onSelect: (fileSelected) async {
                        if (_selectedMediaFile.path.isNotEmpty) {
                          _controller?.dispose();
                        }

                        if (!mounted) return;
                        final compressedFile =
                            await compressImage(fileSelected);
                        if (!mounted) return;

                        // User cancelled cropping
                        if (compressedFile == null) return;

                        setState(() {
                          _selectedMediaFile = compressedFile;
                          _isSelectedVideo = false;
                        });
                      },
                    ),
                    SelectMediaWidget(
                      mediaIcon: AppAssets.videoCameraIcon,
                      mediaTitle: 'فيديو من الكاميرا',
                      mediaType: MediaType.videoCamera,
                      onSelect: (fileSelected) {
                        if (_selectedMediaFile.path.isNotEmpty) {
                          _controller?.dispose();
                        }
                        setState(() {
                          _selectedMediaFile = fileSelected;
                          _isSelectedVideo = true;
                        });
                        initBetterPlayerController(selectedFile: fileSelected);
                        _startVideoCompression(fileSelected);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
