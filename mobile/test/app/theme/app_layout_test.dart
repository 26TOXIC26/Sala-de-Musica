import 'package:app/app/theme/app_layout.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// The window sizes of the app (bonus VI.1): the window size classes of Material 3.

void main() {
  group('WindowSize.forWidth', () {
    test('a phone is compact, up to 599 pixels', () {
      for (final width in <double>[0, 320, 360, 390, 430, 599, 599.9]) {
        expect(
          WindowSize.forWidth(width),
          WindowSize.compact,
          reason: '$width',
        );
      }
    });

    test('600 to 839 is medium', () {
      for (final width in <double>[600, 700, 768, 839.9]) {
        expect(WindowSize.forWidth(width), WindowSize.medium, reason: '$width');
      }
    });

    test('840 to 1199 is expanded', () {
      for (final width in <double>[840, 1024, 1199.9]) {
        expect(
          WindowSize.forWidth(width),
          WindowSize.expanded,
          reason: '$width',
        );
      }
    });

    test('1200 and more is large', () {
      for (final width in <double>[1200, 1440, 1920, 3840]) {
        expect(WindowSize.forWidth(width), WindowSize.large, reason: '$width');
      }
    });
  });

  test('isCompact and atLeast', () {
    expect(WindowSize.compact.isCompact, isTrue);
    expect(WindowSize.medium.isCompact, isFalse);
    expect(WindowSize.expanded.atLeast(WindowSize.medium), isTrue);
    expect(WindowSize.expanded.atLeast(WindowSize.expanded), isTrue);
    expect(WindowSize.medium.atLeast(WindowSize.expanded), isFalse);
    expect(WindowSize.large.atLeast(WindowSize.compact), isTrue);
  });

  testWidgets('WindowSize.of reads the size of the window', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    late WindowSize size;

    await tester.pumpWidget(
      Builder(
        builder: (context) {
          size = WindowSize.of(context);
          return const SizedBox.shrink();
        },
      ),
    );

    expect(size, WindowSize.expanded);
  });

  test(
    'the side padding of a page: 20 on a phone (Figma), more when wider',
    () {
      expect(AppLayout.pagePadding(WindowSize.compact), 20);
      expect(AppLayout.pagePadding(WindowSize.medium), 32);
      expect(AppLayout.pagePadding(WindowSize.expanded), 40);
      expect(AppLayout.pagePadding(WindowSize.large), 48);
    },
  );

  test('the widths of the content grow from the form to the grid', () {
    expect(AppLayout.formMaxWidth, lessThan(AppLayout.readingMaxWidth));
    expect(AppLayout.readingMaxWidth, lessThan(AppLayout.wideMaxWidth));
    // A form is still wider than a phone: on a phone nothing is cut.
    expect(AppLayout.formMaxWidth, greaterThan(430));
  });

  group(
    'sideInset: the side room of a page whose content has a maximum width',
    () {
      test('a phone: always the 20 of Figma', () {
        for (final width in <double>[320, 360, 390, 430]) {
          expect(
            AppLayout.sideInset(width, maxWidth: AppLayout.readingMaxWidth),
            20,
            reason: '$width',
          );
        }
      });

      test('a page narrower than its content plus the padding: the padding of '
          'its size', () {
        expect(AppLayout.sideInset(700, maxWidth: 760), 32);
        expect(AppLayout.sideInset(900, maxWidth: 1240), 40);
        expect(AppLayout.sideInset(1300, maxWidth: 1240), 48);
      });

      test(
        'a wider page: the content in the middle, exactly maxWidth wide',
        () {
          expect(AppLayout.sideInset(1440, maxWidth: 760), (1440 - 760) / 2);
          expect(AppLayout.sideInset(1920, maxWidth: 1240), (1920 - 1240) / 2);
          // The content between the two insets is the maximum width.
          const width = 1600.0;
          final inset = AppLayout.sideInset(width, maxWidth: 1000);
          expect(width - 2 * inset, 1000);
        },
      );

      test('pageInsets puts it on the left and on the right only', () {
        expect(
          AppLayout.pageInsets(1440, maxWidth: 760),
          const EdgeInsets.symmetric(horizontal: 340),
        );
        expect(
          AppLayout.pageInsets(390, maxWidth: 760),
          const EdgeInsets.symmetric(horizontal: 20),
        );
      });
    },
  );

  test('a window under 480 high is short (a phone held sideways)', () {
    expect(AppLayout.isShort(360), isTrue);
    expect(AppLayout.isShort(430), isTrue);
    expect(AppLayout.isShort(479.9), isTrue);
    expect(AppLayout.isShort(480), isFalse);
    expect(AppLayout.isShort(844), isFalse);
  });

  test('the account column fits the 400 pixels of the Google button, and is '
      'never narrower than a phone', () {
    expect(AppLayout.accountMaxWidth, 400);
    // A phone of 440 has 400 between its two paddings of 20: nothing changes.
    expect(AppLayout.sideInset(440, maxWidth: AppLayout.accountMaxWidth), 20);
  });
}
