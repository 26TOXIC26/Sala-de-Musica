import 'package:app/core/validation/field_rules.dart';
import 'package:flutter_test/flutter_test.dart';

// The rules of the forms (Register: mini phase 1.6; Edit profile: 2.10). A rule
// returns the problem as a sentence, or `null` when the text is fine.

void main() {
  group('displayNameError', () {
    test('an empty name is a problem', () {
      expect(displayNameError(''), 'Write your name.');
    });

    test(
      'a name with only spaces is a problem (the backend refuses it too)',
      () {
        expect(displayNameError('   '), 'Write your name.');
        expect(displayNameError('\t \n'), 'Write your name.');
      },
    );

    test('a normal name is fine', () {
      expect(displayNameError('Maya'), isNull);
      expect(displayNameError('Maya Lopez'), isNull);
    });

    test('one letter is enough, in any alphabet', () {
      expect(displayNameError('M'), isNull);
      expect(displayNameError('سلمى'), isNull);
      expect(displayNameError('李'), isNull);
    });

    test('spaces around the name do not matter', () {
      expect(displayNameError('  Maya  '), isNull);
    });

    test('150 characters are fine, 151 are too many (the backend says the '
        'same)', () {
      expect(displayNameError('x' * 150), isNull);
      expect(displayNameError('x' * 151), 'Use 150 characters or fewer.');
      expect(maxDisplayNameLength, 150);
    });

    test('the spaces around a name of 150 do not count', () {
      expect(displayNameError('  ${'x' * 150}  '), isNull);
    });

    test('an emoji is one character, like for the backend', () {
      expect(displayNameError('😀' * 150), isNull);
      expect(displayNameError('😀' * 151), 'Use 150 characters or fewer.');
    });
  });

  group('avatarLinkError', () {
    test('no address is fine (the user has no picture)', () {
      expect(avatarLinkError(''), isNull);
      expect(avatarLinkError('   '), isNull);
    });

    test('a web address is fine', () {
      expect(avatarLinkError('https://example.com/me.png'), isNull);
      expect(avatarLinkError('http://example.com/me.png'), isNull);
      expect(
        avatarLinkError('https://cdn.example.com/a/b.jpg?size=96'),
        isNull,
      );
      expect(avatarLinkError('http://localhost:8000/me.png'), isNull);
      expect(avatarLinkError('HTTPS://EXAMPLE.COM/ME.PNG'), isNull);
    });

    test('spaces around the address do not matter', () {
      expect(avatarLinkError('  https://example.com/me.png  '), isNull);
    });

    test('something that is not a web address is a problem', () {
      const sentence =
          'Write a web address that starts with http:// or https://.';
      for (final text in [
        'not a url',
        'example.com/me.png',
        'www.example.com',
        'https://',
        'http://',
        'https:///me.png',
        'ftp://example.com/me.png',
        'javascript:alert(1)',
        'file:///etc/passwd',
        'mailto:me@example.com',
        'https://exa mple.com/me.png',
        'https://example.com/my picture.png',
        '//example.com/me.png',
      ]) {
        expect(avatarLinkError(text), sentence, reason: text);
      }
    });

    test('200 characters are fine, 201 are too many (the backend says the '
        'same)', () {
      final base = 'https://example.com/';
      expect(avatarLinkError(base + 'a' * (200 - base.length)), isNull);
      expect(
        avatarLinkError(base + 'a' * (201 - base.length)),
        'Use 200 characters or fewer.',
      );
      expect(maxAvatarLinkLength, 200);
    });

    test(
      'a long text that is also not an address says that it is too long',
      () {
        expect(avatarLinkError('x' * 201), 'Use 200 characters or fewer.');
      },
    );
  });

  group('genreNameError', () {
    test('an empty name, or only spaces, asks to write one', () {
      expect(genreNameError('', const []), 'Write a genre name.');
      expect(genreNameError('   ', const []), 'Write a genre name.');
    });

    test(
      'a normal name is fine, and so are a dash, a number and an accent',
      () {
        expect(genreNameError('Deep House', const []), isNull);
        expect(genreNameError('Lo-Fi', const []), isNull);
        expect(genreNameError('90s Rock', const []), isNull);
        expect(genreNameError('Électro', const []), isNull);
        expect(genreNameError('  Jazz  ', const []), isNull);
      },
    );

    test('30 characters are fine, 31 are too many', () {
      expect(genreNameError('x' * 30, const []), isNull);
      expect(genreNameError('x' * 31, const []), 'Use 30 characters or fewer.');
      expect(maxGenreNameLength, 30);
    });

    test('20 genres at most: the backend refuses more (gap G20)', () {
      final nineteen = [for (var n = 0; n < 19; n++) 'Genre $n'];
      expect(genreNameError('Jazz', nineteen), isNull);
      expect(
        genreNameError('Jazz', [...nineteen, 'Soul']),
        'You can have 20 genres at most.',
      );
      expect(maxGenres, 20);
    });

    test('a genre that the user has is a problem, whatever the case and the '
        'spaces', () {
      const have = ['Soul', 'Neo-Psychedelia'];
      const sentence = 'You already have this genre.';
      expect(genreNameError('Soul', have), sentence);
      expect(genreNameError('soul', have), sentence);
      expect(genreNameError('SOUL', have), sentence);
      expect(genreNameError('  Soul ', have), sentence);
      expect(genreNameError('neo-psychedelia', have), sentence);
      expect(genreNameError('Souls', have), isNull);
      expect(genreNameError('Neo', have), isNull);
    });
  });

  group('emailError', () {
    test('an empty email asks to write it', () {
      expect(emailError(''), 'Write your email address.');
      expect(emailError('   '), 'Write your email address.');
    });

    test('real emails are fine', () {
      for (final email in [
        'maya@studio.cc',
        'alice@42.fr', // the domain may start with a number
        'first.last+music@sub.example.com',
        'a@b.co',
        '  maya@studio.cc  ', // spaces around do not matter
      ]) {
        expect(emailError(email), isNull, reason: email);
      }
    });

    test('a text that does not look like an email is a problem', () {
      for (final email in [
        'maya', // no @
        'maya@', // nothing after the @
        '@studio.cc', // nothing before the @
        'maya@studio', // no dot after the @
        'maya@studio.', // nothing after the dot
        'maya@studio.c', // one letter after the dot is too short
        'maya@@studio.cc', // two @
        'ma@ya@studio.cc',
        'ma ya@studio.cc', // a space inside
        'maya@stu dio.cc',
      ]) {
        expect(
          emailError(email),
          'This is not a valid email address.',
          reason: email,
        );
      }
    });
  });

  group('emailError and the backend', () {
    test('two rare cases where the phone and the backend do not agree', () {
      // We tried both on the real backend (mini phase 1.6). The backend has the
      // last word, so a difference is fine as long as it is rare.
      //
      // The backend accepts `maya@localhost`. The phone does not: a real user
      // has a dot in the domain, and a missing `.com` is the most common typo.
      expect(emailError('maya@localhost'), isNotNull);
      // The backend refuses `maya@studio..cc`. The phone does not look that
      // close: the backend will say it (mini phase 1.7 shows its message).
      expect(emailError('maya@studio..cc'), isNull);
    });
  });

  group('loginPasswordError', () {
    test('an empty password, or only spaces, is a problem', () {
      expect(loginPasswordError(''), 'Write your password.');
      expect(loginPasswordError('     '), 'Write your password.');
    });

    test('any written password is fine: the backend knows if it is right', () {
      expect(loginPasswordError('x'), isNull);
      expect(loginPasswordError('short'), isNull); // an old account may have it
      expect(loginPasswordError('Password123!'), isNull);
      expect(loginPasswordError(' with spaces inside '), isNull);
    });
  });

  group('currentPasswordError', () {
    test('an empty password, or only spaces, is a problem', () {
      expect(currentPasswordError(''), 'Write your current password.');
      expect(currentPasswordError('     '), 'Write your current password.');
    });

    test('any written password is fine: the backend knows if it is right', () {
      expect(currentPasswordError('x'), isNull);
      expect(
        currentPasswordError('short'),
        isNull,
      ); // an old account may have it
      expect(currentPasswordError(' with spaces inside '), isNull);
    });
  });

  group('resetCodeError', () {
    test('an empty code, or only spaces, is a problem', () {
      expect(resetCodeError(''), 'Write the code from the email.');
      expect(resetCodeError('   \n '), 'Write the code from the email.');
    });

    test('any written code is fine: the backend knows if it is right', () {
      expect(resetCodeError('x'), isNull);
      expect(resetCodeError('Xk3-9fT_abc'), isNull);
      expect(resetCodeError('  Xk3-9fT_abc \n'), isNull); // a paste brings them
    });
  });

  group('confirmPasswordError', () {
    test('the same password is fine', () {
      expect(confirmPasswordError('NewSecret99', 'NewSecret99'), isNull);
    });

    test('a different password is a problem', () {
      expect(
        confirmPasswordError('NewSecret98', 'NewSecret99'),
        'The passwords do not match.',
      );
      expect(
        confirmPasswordError('', 'NewSecret99'),
        'The passwords do not match.',
      );
    });

    test('a capital letter makes it different', () {
      expect(
        confirmPasswordError('newsecret99', 'NewSecret99'),
        'The passwords do not match.',
      );
    });

    test('spaces at the start and the end do not count (the backend removes '
        'them)', () {
      expect(confirmPasswordError('NewSecret99 ', 'NewSecret99'), isNull);
      expect(confirmPasswordError(' NewSecret99', 'NewSecret99  '), isNull);
      // Spaces inside do count.
      expect(
        confirmPasswordError('New Secret99', 'NewSecret99'),
        'The passwords do not match.',
      );
    });
  });

  group('passwordError', () {
    test('the minimum is 8 characters, like the backend', () {
      expect(minPasswordLength, 8);
    });

    test('an empty password is a problem', () {
      expect(passwordError(''), 'Use at least 8 characters.');
    });

    test('7 characters is too short, 8 is fine', () {
      expect(passwordError('1234567'), 'Use at least 8 characters.');
      expect(passwordError('12345678'), isNull);
      expect(passwordError('a much longer password'), isNull);
    });

    test('spaces at the start and the end do not count (the backend removes '
        'them)', () {
      // We sent these to the real backend: it counts 7, 7, 7 and 0.
      expect(passwordError('1234567 '), 'Use at least 8 characters.');
      expect(passwordError(' 1234567'), 'Use at least 8 characters.');
      expect(passwordError('  1234567  '), 'Use at least 8 characters.');
      expect(passwordError('\t1234567'), 'Use at least 8 characters.');
      expect(passwordError('        '), 'Use at least 8 characters.');
      // 8 real characters, and spaces around them: fine.
      expect(passwordError('12345678 '), isNull);
      expect(passwordError(' 12345678'), isNull);
    });

    test('spaces inside the password count', () {
      expect(passwordError('1234 567'), isNull); // 8 characters with the space
      expect(passwordError('1234 5678'), isNull);
      expect(passwordError('a b c d'), 'Use at least 8 characters.'); // 7
    });

    test('an emoji is one character, not two', () {
      // 7 emojis: 14 code units in Dart, but only 7 characters for a person.
      expect(passwordError('😀' * 7), 'Use at least 8 characters.');
      expect(passwordError('😀' * 8), isNull);
    });
  });

  group('playlistTitleError', () {
    test('an empty title is a problem', () {
      expect(playlistTitleError(''), 'Give your playlist a name.');
    });

    test(
      'a title with only spaces is a problem (the backend refuses it too)',
      () {
        expect(playlistTitleError('   '), 'Give your playlist a name.');
        expect(playlistTitleError('\t \n'), 'Give your playlist a name.');
      },
    );

    test('a normal title is fine, in any alphabet, with one letter', () {
      expect(playlistTitleError('Late Night Synthesis'), isNull);
      expect(playlistTitleError('M'), isNull);
      expect(playlistTitleError('سهرة'), isNull);
    });

    test('spaces around the title do not matter', () {
      expect(playlistTitleError('  Late Night  '), isNull);
    });

    test('200 characters are fine, 201 are too many (the backend says the '
        'same)', () {
      expect(playlistTitleError('x' * 200), isNull);
      expect(playlistTitleError('x' * 201), 'Use 200 characters or fewer.');
      expect(maxPlaylistTitleLength, 200);
    });

    test('spaces around a title of 200 do not count', () {
      expect(playlistTitleError('  ${'x' * 200}  '), isNull);
    });
  });
}
