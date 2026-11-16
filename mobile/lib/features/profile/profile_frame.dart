import '../../app/theme/app_layout.dart';

/// The widths of the pages about a person on a wide window (bonus VI.1): the
/// Profile tab, the page of another user and the Edit profile page.
///
/// On a phone these pages are one column (Figma). On a wide page the card of the
/// person (or the photo and the name) stays a column of [personaWidth] on the
/// left, and the layers of information take the rest of the width, so the three
/// pages look like one family.
class ProfileFrame {
  // This class only holds numbers, so nobody should make an object of it.
  ProfileFrame._();

  /// The column of the card of the person: about the width of that card on a
  /// phone (350).
  static const double personaWidth = 340;

  /// The narrowest content that is cut in two columns. Under it the page keeps
  /// the one column of the phone. It is the width of a column of reading: the
  /// column of the person (340) and the gap leave about 400 for the layers, so
  /// below it the layer cards would be too narrow to read.
  static const double twoColumnsFrom = AppLayout.readingMaxWidth;

  /// The widest content of the Profile tab and of the page of another user: the
  /// column of the person, the gap, and a column of reading for the layers.
  static const double maxWidth =
      personaWidth + AppLayout.columnGap + AppLayout.readingMaxWidth;

  /// The widest content of the Edit profile page with its two columns (340 + 24
  /// + 560): the column of the photo, the gap, and a column of form for the
  /// layers (a field must stay short to read). It is not [AppLayout.formMaxWidth],
  /// which is only the second column (and the whole page with one column).
  static const double editMaxWidth =
      personaWidth + AppLayout.columnGap + AppLayout.formMaxWidth;

  /// The widest that a big button gets on a wide page (*Edit Profile*, *Sign
  /// out*, *Add friend*, *Save changes*): about its width on a phone, so it is
  /// never a long bar across the screen.
  static const double buttonMaxWidth = 320;

  /// `true` when a page [width] pixels wide has the two columns: what is left
  /// between its side paddings ([AppLayout.pagePadding]) holds
  /// [twoColumnsFrom]. A phone never has them.
  static bool hasTwoColumns(double width) {
    final padding = AppLayout.pagePadding(WindowSize.forWidth(width));
    return width - 2 * padding >= twoColumnsFrom;
  }
}
