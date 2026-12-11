/// A poet asking to join a group, as the live room sends it to the hosts
/// (30a: `group:join-requests`, `group:join-request`).
class JoinRequest {
  final int requestId;
  final int poetId;
  final String poetName;
  final String? poetImage;

  const JoinRequest({
    required this.requestId,
    required this.poetId,
    required this.poetName,
    this.poetImage,
  });

  /// Null when the payload has no request or poet id.
  static JoinRequest? fromJson(Object? data) {
    if (data is! Map) return null;
    final poet = data['poet'];
    if (poet is! Map) return null;
    final requestId = int.tryParse(data['requestId']?.toString() ?? '');
    final poetId = int.tryParse(poet['id']?.toString() ?? '');
    if (requestId == null || poetId == null) return null;
    final image = poet['image']?.toString();
    return JoinRequest(
      requestId: requestId,
      poetId: poetId,
      poetName: poet['name']?.toString() ?? '',
      poetImage: image == null || image.isEmpty ? null : image,
    );
  }
}
