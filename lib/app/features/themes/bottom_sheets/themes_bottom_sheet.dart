// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:responsive_sizer/responsive_sizer.dart';
// import 'package:tarouq/app/features/themes/cubits/theme_cubit.dart';
// import 'package:tarouq/app/global/widgets/button.dart';
// import 'package:tarouq/app/global/widgets/divider_with_centered_text.dart';
// import 'package:tarouq/app/global/widgets/texts.dart';
// import 'package:tarouq/core/styles/style.dart';
// import 'package:tarouq/core/utils/app_image.dart';

// import '../../../../core/base_states/base_states.dart';
// import '../../../global/widgets/shimmer_loading.dart';
// import '../../../global/widgets/try_again.dart';

// class ThemesBottomSheet extends StatefulWidget {
//   const ThemesBottomSheet({super.key});

//   @override
//   State<ThemesBottomSheet> createState() => _ThemesBottomSheetState();
// }

// class _ThemesBottomSheetState extends State<ThemesBottomSheet> {
//   @override
//   void initState() {
//     context.read<ThemeCubit>().fetchThemes();
//     super.initState();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return DraggableScrollableSheet(
//       initialChildSize: 0.5,
//       minChildSize: 0.5,
//       maxChildSize: 0.9,
//       expand: false,
//       builder: (context, controller) {
//         return AnimatedPadding(
//           duration: const Duration(milliseconds: 150),
//           curve: Curves.easeOut,
//           padding:
//               EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
//           child: Container(
//             padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
//             decoration: BoxDecoration(
//               color: const Color(0xff000000).withOpacity(0.3),
//             ),
//             child: Stack(
//               children: [
//                 Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       Texts.medium('يمكنك اختيار ثيم', color: whiteColor),
//                       SizedBox(
//                         height: 1.h,
//                       ),
//                       const DividerWithCenteredText(
//                         text: 'الثيمات',
//                       ),
//                       BlocBuilder<ThemeCubit, ThemeState>(
//                         builder: (context, state) {
//                           switch (state.status) {
//                             case Status.loading:
//                               return Expanded(
//                                 child: ShimmerWidget(
//                                   type: ShimmerType.grid,
//                                   itemCount: 12,
//                                   width: 10.w,
//                                   height: 10.w,
//                                 ),
//                               );
//                             case Status.failed:
//                               return Padding(
//                                 padding: EdgeInsets.only(top: 3.5.h),
//                                 child: TryAgain(
//                                     error: state.e,
//                                     onPressed: () => fetch(context)),
//                               );
//                             case _:
//                               return Visibility(
//                                 visible: state.themeList.isNotEmpty,
//                                 child: Expanded(
//                                   child: GridView.builder(
//                                     padding: const EdgeInsets.all(10),
//                                     controller: controller,
//                                     itemCount: state.themeList.length,
//                                     gridDelegate:
//                                         SliverGridDelegateWithFixedCrossAxisCount(
//                                             crossAxisSpacing: 2.w,
//                                             mainAxisSpacing: 2.h,
//                                             crossAxisCount: 3,
//                                             childAspectRatio: 2 / 1.4),
//                                     itemBuilder: (context, index) {
//                                       return Stack(
//                                         alignment: Alignment.center,
//                                         children: [
//                                           AppCachedImage(
//                                             url: state.themeList[index].image,
//                                             fit: BoxFit.fitHeight,
//                                             isCircular: false,
//                                             radius: 8,
//                                             shimmerPlaceHolder: true,
//                                           ),
//                                           Container(
//                                             decoration: BoxDecoration(
//                                               gradient: LinearGradient(
//                                                 colors: [
//                                                   primaryColor.withOpacity(.3),
//                                                   sevenColor.withOpacity(.3)
//                                                 ],
//                                               ),
//                                               borderRadius:
//                                                   BorderRadius.circular(8),
//                                             ),
//                                           ),
//                                           Positioned(
//                                             bottom: .5.h,
//                                             left: 0,
//                                             right: 0,
//                                             child: Row(
//                                               mainAxisAlignment:
//                                               MainAxisAlignment.center,
//                                               mainAxisSize: MainAxisSize.min,
//                                               children: [
//                                                 Texts.small(
//                                                     '${state.themeList[index].cost}',
//                                                     color: Colors.white),
//                                                 const Icon(
//                                                     Icons.diamond_outlined,
//                                                     color: Colors.white,
//                                                     size: 15),
//                                               ],
//                                             ),
//                                           ),
//                                         ],
//                                       );
//                                     },
//                                   ),
//                                 ),
//                               );
//                           }
//                         },
//                       ),
//                     ]),
//                 Positioned(
//                     bottom: 0,
//                     left: 5.w,
//                     right: 5.w,
//                     child: Button(text: "شراء", onPressed: () {})),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//   }

//   Future<void> fetch(BuildContext context) =>
//       context.read<ThemeCubit>().fetchThemes();
// }
