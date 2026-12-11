class PaginationHelper<T> {
  int _page = 1;
  int _totalItems = 0;
  int _itemsPerPage = 10; // Default value, can be made configurable
  List<T> _data = [];
  bool _hasReceivedResponse = false;
  final Future<dynamic> Function(int, Map<String, dynamic>) _fetchFunction;

  PaginationHelper(this._fetchFunction);

  int get page => _page;
  bool get hasReachedMax =>
      _hasReceivedResponse && (_totalItems == 0 || _data.length >= _totalItems);
  List<T> get data => _data;

  Future<PaginationResult<T>> fetchData({
    bool refresh = false,
    Map<String, dynamic> params = const {},
  }) async {
    if (refresh) {
      _page = 1;
      _totalItems = 0;
      _data = [];
      _hasReceivedResponse = false;
    } else if (hasReachedMax && params['query'] == null) {
      return PaginationResult<T>(data: _data, hasReachedMax: hasReachedMax);
    }

    try {
      final response = await _fetchFunction(_page, params);
      final newData = response.data;
      _totalItems = response.total;
      _hasReceivedResponse = true;

      // Reset data if it's a new search
      if (params['query'] != null && _page == 1) {
        _data = [];
      }

      _data = refresh ? newData : [..._data, ...newData];
      if (!hasReachedMax) _page++;

      return PaginationResult<T>(data: _data, hasReachedMax: hasReachedMax);
    } catch (error) {
      rethrow;
    }
  }

  Future<List<T>> fetchFirstN(
    int count, {
    Map<String, dynamic> params = const {},
  }) async {
    try {
      final response = await _fetchFunction(1, params);
      final List<T> items = response.data;
      return items.take(count).toList();
    } catch (error) {
      rethrow;
    }
  }
}

class PaginationResult<T> {
  final List<T> data;
  final bool hasReachedMax;
  PaginationResult({required this.data, required this.hasReachedMax});
}
