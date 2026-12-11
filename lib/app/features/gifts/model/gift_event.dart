/// A gift sent in a duel room (`receive:gift`, 46a). Every phone in the room
/// shows it as a floating banner, the sender's too. Live only: nothing is
/// replayed after a reconnect or a late join.
class GiftEvent {
  final String groupId;
  final String giftEventId;
  final GiftPerson sender;
  final GiftPerson receiver;
  final String giftId;
  final String giftName;
  final String? giftImage;
  final int diamond;

  GiftEvent.fromJson(Map<String, dynamic> j)
      : groupId = j['groupId'].toString(),
        giftEventId = j['giftEventId'].toString(),
        sender = GiftPerson.fromJson(_map(j['sender'])),
        receiver = GiftPerson.fromJson(_map(j['receiver'])),
        giftId = _map(j['gift'])['id'].toString(),
        giftName = _map(j['gift'])['name']?.toString() ?? '',
        giftImage = _map(j['gift'])['image']?.toString(),
        diamond =
            num.tryParse(_map(j['gift'])['diamond']?.toString() ?? '')
                    ?.toInt() ??
                0;

  /// The same sender, receiver and gift again soon after: one banner, "xN".
  String get comboKey => '${sender.id}|${receiver.id}|$giftId';

  static Map<String, dynamic> _map(Object? v) =>
      v is Map ? Map<String, dynamic>.from(v) : const {};
}

class GiftPerson {
  final String id;
  final String? name;
  final String? username;
  final String? image;

  GiftPerson.fromJson(Map<String, dynamic> j)
      : id = j['id'].toString(),
        name = j['name']?.toString(),
        username = j['username']?.toString(),
        image = j['image']?.toString();

  /// The name, else the username.
  String get display =>
      (name?.trim().isNotEmpty ?? false) ? name! : (username ?? '');
}
