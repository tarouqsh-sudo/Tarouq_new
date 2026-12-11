import 'dart:async';
import 'dart:developer';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/home/model/banner_model.dart';
import 'package:tarouq/app/features/home/repo/home_repo.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';

part 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  final HomeRepo repo;
  // Initialize with a default PageController to avoid late initialization error
  PageController dashboardCTRL = PageController(initialPage: 0);

  HomeCubit(this.repo) : super( HomeState());

  dashboardCTRLInit(PageController ctrl) => dashboardCTRL = ctrl;

  Future<void> fetchBanner() async {
    emit( HomeState(bannerStatus: Status.loading));
    _bannerRetries = 0;
    // Always a new request, never the one already running: a request
    // answered 401 never completes (ErrorInterceptor signs out instead of
    // passing the error on), so after signing in again the slider waited on
    // it for good.
    _bannerLoad = null;
    await _loadBanner();
  }

  /// A slider opened (e.g. a duel's header) while the banners had failed:
  /// try again now, quietly, and a few more times after that.
  void retryBanner() {
    if (state.bannerStatus != Status.failed) return;
    _bannerRetries = 0;
    _loadBanner();
  }

  Timer? _bannerRetry;
  int _bannerRetries = 0;
  Future<void>? _bannerLoad;

  /// The latest fetch's number: an older fetch that answers late is ignored.
  int _bannerFetch = 0;

  /// One fetch at a time ([fetchBanner] starts over).
  Future<void> _loadBanner() {
    final running = _bannerLoad;
    if (running != null) return running;
    final fetch = ++_bannerFetch;
    return _bannerLoad = _fetchBanner(fetch).whenComplete(() {
      if (fetch == _bannerFetch) _bannerLoad = null;
    });
  }

  Future<void> _fetchBanner(int fetch) async {
    _bannerRetry?.cancel();
    try {
      final res = await repo.fetchBanner();
      if (fetch != _bannerFetch) return;
      emit(state.copyWith(bannerList: res, bannerStatus: Status.loaded));
    } on CustomDioException catch (e) {
      if (fetch != _bannerFetch) return;
      emit(state.copyWith(bannerStatus: Status.failed, e: e));
      _retryBannerLater(e.response?.statusCode);
    } catch (e) {
      log(e.toString());
      if (fetch != _bannerFetch) return;
      emit(state.copyWith(bannerStatus: Status.failed));
    }
  }

  /// No connection or a server error: try again by itself 5, 15 and 45 s
  /// later, so a slider doesn't stay on its error until someone taps it. A
  /// refusal (4xx) won't change by itself, so it isn't tried again.
  void _retryBannerLater(int? status) {
    if (status != null && status >= 400 && status < 500) return;
    if (_bannerRetries >= 3) return;
    final delay = Duration(seconds: 5 * math.pow(3, _bannerRetries++).toInt());
    _bannerRetry = Timer(delay, () {
      if (!isClosed && state.bannerStatus == Status.failed) _loadBanner();
    });
  }

  @override
  Future<void> close() {
    _bannerRetry?.cancel();
    return super.close();
  }
}
