import 'package:app/core/validation/field_rules.dart';
import 'package:flutter_test/flutter_test.dart';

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

    test('20 genres at most: the backend refuses more', () {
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
        'alice@42.fr',
        'first.last+music@sub.example.com',
        'a@b.co',
        '  maya@studio.cc  ',
      ]) {
        expect(emailError(email), isNull, reason: email);
      }
    });

    test('a text that does not look like an email is a problem', () {
      for (final email in [
        'maya',
        'maya@',
        '@studio.cc',
        'maya@studio',
        'maya@studio.',
        'maya@studio.c',
        'maya@@studio.cc',
        'ma@ya@studio.cc',
        'ma ya@studio.cc',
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
      expect(emailError('maya@localhost'), isNotNull);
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
      expect(loginPasswordError('short'), isNull);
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
      expect(currentPasswordError('short'), isNull);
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
      expect(resetCodeError('  Xk3-9fT_abc \n'), isNull);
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
      expect(passwordError('1234567 '), 'Use at least 8 characters.');
      expect(passwordError(' 1234567'), 'Use at least 8 characters.');
      expect(passwordError('  1234567  '), 'Use at least 8 characters.');
      expect(passwordError('\t1234567'), 'Use at least 8 characters.');
      expect(passwordError('        '), 'Use at least 8 characters.');
      expect(passwordError('12345678 '), isNull);
      expect(passwordError(' 12345678'), isNull);
    });

    test('spaces inside the password count', () {
      expect(passwordError('1234 567'), isNull);
      expect(passwordError('1234 5678'), isNull);
      expect(passwordError('a b c d'), 'Use at least 8 characters.');
    });

    test('an emoji is one character, not two', () {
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
