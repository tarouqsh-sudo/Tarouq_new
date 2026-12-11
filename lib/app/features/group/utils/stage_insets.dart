import 'package:flutter/widgets.dart';

/// How far the duel screen's bottom row (the poet's mic bar, or the comment
/// field with the comments and side buttons above it) sits lower than the
/// safe area, so it doesn't float high over the home indicator: most of
/// the bottom inset, keeping the indicator's own strip clear. Nothing
/// while the keyboard is up (it covers that area), or on phones without
/// an inset.
double stageBottomDrop(BuildContext context) {
  if (MediaQuery.viewInsetsOf(context).bottom > 0) return 0;
  return bottomInset(context) * 0.6;
}

/// The screen's own bottom inset (the home indicator's strip), from the
/// window itself: inside a SafeArea the inherited one is already taken
/// away.
double bottomInset(BuildContext context) {
  final view = View.of(context);
  return view.viewPadding.bottom / view.devicePixelRatio;
}

/// The gap the duel screen keeps under its bottom row, measured from the
/// screen's bottom edge: the bottom inset less the [stageBottomDrop]. The
/// screen's body runs down into the inset (`extendBodyIntoBottomInset`),
/// so the row sits low and still gets every tap; a row pushed below its
/// parent's box (a translate, a negative offset) would be drawn there but
/// never hit.
double stageBottomGap(BuildContext context) =>
    bottomInset(context) - stageBottomDrop(context);

/// Keeps [stageBottomGap] under [child]. Its own widget, so the keyboard's
/// moves rebuild only this.
class StageBottomGap extends StatelessWidget {
  const StageBottomGap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
      padding: EdgeInsets.only(bottom: stageBottomGap(context)), child: child);
}

/// The screen's height, from the window itself, in the same coordinates
/// as the keyboard and `localToGlobal`. (In debug the Device Preview
/// toolbar makes the app's own MediaQuery shorter than the screen.)
double screenHeight(BuildContext context) {
  final view = View.of(context);
  return view.physicalSize.height / view.devicePixelRatio;
}
