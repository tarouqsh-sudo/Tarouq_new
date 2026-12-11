import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/home/repo/home_repo.dart';
import 'package:tarouq/app/features/post/model/post_model.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/utils/pagination_helper.dart';

part 'posts_list_state.dart';

class PostsListCubit extends Cubit<PostsListState> {
  final HomeRepo homeRepo;
  late final PaginationHelper<PostModel> _paginationHelper;
  int _currentIndex = 0;
  PostsListCubit({required this.homeRepo}) : super(const PostsListState()) {
    _paginationHelper = PaginationHelper<PostModel>(
        (int page,_) async => await homeRepo.fetchBlogsList(page: page));
  }

  void fetchPostsList({bool refresh = false}) async {
    emit(state.copyWith(
        status: Status.loading, items: refresh ? [] : state.items));
    try {
      final result = await _paginationHelper.fetchData(refresh: refresh);
      emit(state.copyWith(
          status: Status.loaded,
          items: result.data,
          hasReachedMax: result.hasReachedMax));
    } on CustomDioException catch (e) {
      emit(state.copyWith(status: Status.failed, error: e));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(status: Status.failed));
    }
  }

  void setCurrentIndex(int index) {
    _currentIndex = index;
    if (_currentIndex + 5 >= state.items.length && !state.hasReachedMax) {
      fetchPostsList();
    }
  }
  // List<PostModel> get currentPosts => state.items;
  // int get currentIndex => _currentIndex;
}
