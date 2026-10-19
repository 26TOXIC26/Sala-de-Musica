import 'package:app/core/config/server_address.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('defaultServerAddress', () {
    test('the Android emulator sees the computer as 10.0.2.2', () {
      expect(
        defaultServerAddress(isWeb: false, platform: TargetPlatform.android),
        'http://10.0.2.2:8000',
      );
    });

    test('Chrome uses localhost, whatever the system is', () {
      for (final platform in TargetPlatform.values) {
        expect(
          defaultServerAddress(isWeb: true, platform: platform),
          'http://localhost:8000',
          reason: '$platform',
        );
      }
    });

    test('the iOS simulator and the computers use localhost', () {
      for (final platform in [
        TargetPlatform.iOS,
        TargetPlatform.macOS,
        TargetPlatform.linux,
        TargetPlatform.windows,
      ]) {
        expect(
          defaultServerAddress(isWeb: false, platform: platform),
          'http://localhost:8000',
          reason: '$platform',
        );
      }
    });
  });

  group('cleanServerAddress', () {
    test('removes the spaces around the address', () {
      expect(
        cleanServerAddress('  http://192.168.1.20:8000  '),
        'http://192.168.1.20:8000',
      );
    });

    test('removes the / at the end (one or more)', () {
      expect(
        cleanServerAddress('http://localhost:8000/'),
        'http://localhost:8000',
      );
      expect(
        cleanServerAddress('http://localhost:8000///'),
        'http://localhost:8000',
      );
    });

    test('does not touch a clean address', () {
      expect(
        cleanServerAddress('https://music.example.com'),
        'https://music.example.com',
      );
    });

    test('never removes the // of http:// itself', () {
      expect(cleanServerAddress('http://'), 'http://');
      expect(cleanServerAddress('https://'), 'https://');
    });
  });

  group('serverAddressError', () {
    test('accepts a good address', () {
      const good = [
        'http://localhost:8000',
        'http://10.0.2.2:8000',
        'http://192.168.1.20:8000',
        'https://music.example.com',
        'http://localhost',
        'HTTP://Localhost:8000',
        // A `/` at the end is cleaned, so it is not a problem.
        'http://192.168.1.20:8000/',
        '  http://localhost:8000  ',
      ];
      for (final address in good) {
        expect(serverAddressError(address), isNull, reason: address);
      }
    });

    test('an empty text is a problem', () {
      expect(serverAddressError(''), 'Write the server address.');
      expect(serverAddressError('   '), 'Write the server address.');
      expect(serverAddressError('/'), 'Write the server address.');
    });

    test('an address without http:// is a problem', () {
      const startProblem = 'The address must start with http:// or https://';
      expect(serverAddressError('localhost:8000'), startProblem);
      expect(serverAddressError('192.168.1.20:8000'), startProblem);
      expect(serverAddressError('music.example.com'), startProblem);
      expect(serverAddressError('ftp://music.example.com'), startProblem);
      expect(serverAddressError('ws://localhost:8000'), startProblem);
    });

    test('an address without a host name is a problem', () {
      expect(
        serverAddressError('http://'),
        'The address has no host name. Example: http://192.168.1.20:8000',
      );
      expect(
        serverAddressError('http://:8000'),
        'The address has no host name. Example: http://192.168.1.20:8000',
      );
    });

    test('a path, a question mark or a # is a problem', () {
      const onlyHost =
          'Write only the host and the port, for example http://192.168.1.20:8000';
      expect(serverAddressError('http://localhost:8000/api'), onlyHost);
      expect(serverAddressError('http://localhost:8000?debug=1'), onlyHost);
      expect(serverAddressError('http://localhost:8000#top'), onlyHost);
    });

    test('a text that cannot be an address is a problem', () {
      const notValid = 'This is not a valid address.';
      // A space inside, and a port that is not a number.
      expect(serverAddressError('http://my host:8000'), notValid);
      expect(serverAddressError('http://exa mple.com'), notValid);
      expect(serverAddressError('http://localhost:abc'), notValid);
    });

    test('a port outside 1 to 65535 is a problem', () {
      const portProblem = 'The port must be a number from 1 to 65535.';
      expect(serverAddressError('http://localhost:99999999'), portProblem);
      expect(serverAddressError('http://localhost:65536'), portProblem);
      expect(serverAddressError('http://localhost:0'), portProblem);
      // The two ends are fine.
      expect(serverAddressError('http://localhost:1'), isNull);
      expect(serverAddressError('http://localhost:65535'), isNull);
    });

    test('an IPv6 address in [ ] is fine', () {
      expect(serverAddressError('http://[::1]:8000'), isNull);
    });
  });
}
