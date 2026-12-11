import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/loading_widget.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/app/global/widgets/try_again.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/utils/app_assets.dart';

enum PaginatedListType { vertical, horizontal, grid }

class PaginatedList<T> extends StatefulWidget {
  final Widget Function(BuildContext, T, int) itemBuilder;
  final Future<void> Function({bool refresh}) onFetch;
  final PaginatedState<T> state;
  final ScrollController? scrollController;
  final EdgeInsetsGeometry? padding;
  final bool withRefresh;
  final bool withScrollController;
  final PaginatedListType listType;
  final ScrollPhysics? physics;
  final bool shrinkWrap;
  final Widget? loadingWidget;
  final Widget? headerWidget;
  final Widget? emptyWidget;
  final bool customScrollHander;
  final SliverGridDelegate? gridDelegate;
  final bool reverse; // Add this parameter

  const PaginatedList(
      {super.key,
      required this.itemBuilder,
      required this.onFetch,
      required this.state,
      this.scrollController,
      this.padding = const EdgeInsets.fromLTRB(5, 5, 5, 75),
      this.withRefresh = true,
      this.withScrollController = true,
      this.listType = PaginatedListType.vertical,
      this.gridDelegate,
      this.physics,
      this.shrinkWrap = false,
      this.loadingWidget,
      this.headerWidget,
      this.emptyWidget,
      this.customScrollHander = false,
      this.reverse = false});

  @override
  State<PaginatedList<T>> createState() => _PaginatedListState<T>();
}

class _PaginatedListState<T> extends State<PaginatedList<T>> {
  late final ScrollController _scrollController;
  @override
  void initState() {
    super.initState();
    _scrollController = widget.scrollController ?? ScrollController();
  }

  @override
  void dispose() {
    if (widget.scrollController == null) {
      _scrollController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.state.status == Status.loading && widget.state.items.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 2.w),
        child: widget.loadingWidget ?? const Center(child: LoadingWidget()),
      );
    }

    if (widget.state.status == Status.failed && widget.state.items.isEmpty) {
      return TryAgain(error: widget.state.error, onPressed: widget.onFetch);
    } else if (widget.state.items.isEmpty) {
      return widget.emptyWidget ??
          const Center(child: Text('لا يوجد عناصر لعرضها حاليا'));
    }

    final bool showLoadingIndicator =
        widget.state.status == Status.loading && !widget.state.hasReachedMax;
    final bool showTryAgainWidget =
        widget.state.status == Status.failed && !widget.state.hasReachedMax;
    final itemsCount = widget.state.items.length +
        ((showLoadingIndicator || showTryAgainWidget) ? 1 : 0);

    Widget listWidget;

    switch (widget.listType) {
      case PaginatedListType.horizontal:
        listWidget = ListView.builder(
          scrollDirection: Axis.horizontal,
          controller: widget.withScrollController ? _scrollController : null,
          padding: widget.padding,
          itemCount: itemsCount,
          physics: widget.physics,
          shrinkWrap: widget.shrinkWrap,
          itemBuilder: _buildItem,
        );
        break;

      case PaginatedListType.grid:
        listWidget = ListView(
          controller: widget.withScrollController ? _scrollController : null,
          padding: widget.padding,
          physics: widget.physics,
          shrinkWrap: widget.shrinkWrap,
          children: [
            if (widget.headerWidget != null) widget.headerWidget!,
            SizedBox(height: 1.h),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(vertical: 1.h, horizontal: 2.w),
              itemCount: itemsCount,
              gridDelegate: widget.gridDelegate ??
                  SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 3 / 4,
                    crossAxisSpacing: 3,
                    mainAxisSpacing: 5,
                  ),
              itemBuilder: _buildItem,
            ),
          ],
        );
        break;

      case PaginatedListType.vertical:
      default:
        listWidget = ListView.builder(
          controller: widget.withScrollController ? _scrollController : null,
          padding: widget.padding,
          reverse: widget.reverse,
          itemCount: itemsCount,
          physics: widget.physics,
          shrinkWrap: widget.shrinkWrap,
          itemBuilder: _buildItem,
        );
    }

    if (widget.withRefresh) {
      listWidget = RefreshIndicator(
          onRefresh: () => widget.onFetch(refresh: true), child: listWidget);
    }
    if (widget.customScrollHander) {
      return listWidget;
    } else {
      return NotificationListener<ScrollNotification>(
          onNotification: _handleScrollNotification, child: listWidget);
    }
  }

  Widget _buildItem(BuildContext context, int index) {
    if (index >= widget.state.items.length && !widget.state.hasReachedMax) {
      switch (widget.state.status) {
        case Status.loading:
          return Padding(
            padding: EdgeInsets.symmetric(vertical: 1.h),
            child: const Center(child: LoadingWidget()),
          );
        case Status.failed:
          return Padding(
              padding: EdgeInsets.symmetric(vertical: 1.h),
              child: Center(
                child: TextButton.icon(
                  iconAlignment: IconAlignment.end,
                  onPressed: () => widget.onFetch(),
                  icon: const Icon(Icons.replay),
                  label: const Text('إعادة المحاولة'),
                ),
              ));

        default:
      }
    }
    return widget.itemBuilder(context, widget.state.items[index], index);
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification is ScrollEndNotification) {
      final metrics = notification.metrics;
      if (metrics.extentAfter < 100 &&
          widget.state.status == Status.loaded &&
          !widget.state.hasReachedMax) {
        widget.onFetch();
      }
    }
    return false;
  }
}
