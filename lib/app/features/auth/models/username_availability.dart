/// `GET /users/username-available`: `{ available, normalized, suggestions }`.
class UsernameAvailability {
  final bool available;
  final String normalized;
  final List<String> suggestions;

  const UsernameAvailability({
    required this.available,
    required this.normalized,
    required this.suggestions,
  });

  factory UsernameAvailability.fromJson(Map<String, dynamic> json) =>
      UsernameAvailability(
        available: json['available'] == true,
        normalized: json['normalized']?.toString() ?? '',
        suggestions: (json['suggestions'] as List? ?? [])
            .map((e) => e.toString())
            .toList(),
      );
}
