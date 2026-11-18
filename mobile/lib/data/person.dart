/// Somebody who is not the user: a friend, or a person who asked to be one. It is
/// the part of a friendship row that the pages of the Friends area need.
class Person {
  const Person({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.premium = false,
  });

  /// The id of the user.
  final String id;

  final String name;

  /// The address of the picture, or `null` when the person has none.
  final String? avatarUrl;

  /// `true` when the account of the person is on the Premium offer (bonus VI.3): their picture has the
  /// ring of the primary color. The backend only says yes or no (`is_premium`); an older backend says
  /// nothing: `false`.
  final bool premium;

  @override
  bool operator ==(Object other) {
    return other is Person &&
        other.id == id &&
        other.name == name &&
        other.avatarUrl == avatarUrl &&
        other.premium == premium;
  }

  @override
  int get hashCode => Object.hash(id, name, avatarUrl, premium);

  @override
  String toString() => 'Person($name)';
}
