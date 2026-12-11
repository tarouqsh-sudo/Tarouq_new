import 'package:tarouq/core/api/api_client.dart';
import 'package:tarouq/core/api/endpoints.dart';

class PoolRepo {
  /// `{ queued, size, position, matchId? }`: where this user is in the pool
  /// (after a reconnect, or an `already_queued` answer).
  Future<Map<String, dynamic>> status() async {
    final res = await ApiClient().defaultRequest(Endpoints.poolStatus, {},
        method: HttpMethod.get);
    return Map<String, dynamic>.from(res['data']);
  }
}
