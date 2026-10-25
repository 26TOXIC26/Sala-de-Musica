import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/events/room_time_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The two dialogs that ask for a day and an hour (mini phase 4.10): the calendar, then
// the clock. They are the ones of Flutter; the test drives them with their buttons.

/// A page with a button that asks, and keeps the answer.
class _Harness extends StatefulWidget {
  const _Harness({required this.initial, required this.firstDay});

  final DateTime initial;
  final DateTime firstDay;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  DateTime? answer;
  bool asked = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () async {
            final picked = await pickRoomTime(
              context,
              initial: widget.initial,
              firstDay: widget.firstDay,
            );
            setState(() {
              asked = true;
              answer = picked;
            });
          },
          child: const Text('Ask'),
        ),
      ),
    );
  }
}

Future<_HarnessState> _open(
  WidgetTester tester, {
  required DateTime initial,
  required DateTime firstDay,
}) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: _Harness(initial: initial, firstDay: firstDay),
    ),
  );
  return tester.state<_HarnessState>(find.byType(_Harness));
}

void main() {
  final firstDay = DateTime(2026, 10, 25, 20, 30);

  testWidgets('the calendar opens first, then the clock; the answer is the day '
      'of the calendar and the hour of the clock', (tester) async {
    final state = await _open(
      tester,
      initial: DateTime(2026, 10, 25, 21, 15),
      firstDay: firstDay,
    );

    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    expect(find.byType(TimePickerDialog), findsNothing);

    await tester.tap(find.text('28'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsNothing);
    expect(find.byType(TimePickerDialog), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(state.answer, DateTime(2026, 10, 28, 21, 15));
  });

  testWidgets('the calendar starts on the day of initial', (tester) async {
    final state = await _open(
      tester,
      initial: DateTime(2026, 10, 27, 9, 0),
      firstDay: firstDay,
    );

    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(state.answer, DateTime(2026, 10, 27, 9, 0));
  });

  testWidgets('the clock starts at the hour of initial', (tester) async {
    final state = await _open(
      tester,
      initial: DateTime(2026, 10, 26, 7, 45),
      firstDay: firstDay,
    );

    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final time = tester.widget<TimePickerDialog>(find.byType(TimePickerDialog));
    expect(time.initialTime, const TimeOfDay(hour: 7, minute: 45));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(state.answer, DateTime(2026, 10, 26, 7, 45));
  });

  testWidgets(
    'a day before the first day is not offered: the calendar opens on '
    'the first day',
    (tester) async {
      final state = await _open(
        tester,
        initial: DateTime(2026, 10, 20, 9, 0),
        firstDay: firstDay,
      );

      await tester.tap(find.text('Ask'));
      await tester.pumpAndSettle();
      final calendar = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(calendar.initialDate, DateTime(2026, 10, 25));
      expect(calendar.firstDate, DateTime(2026, 10, 25));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(state.answer, DateTime(2026, 10, 25, 9, 0));
    },
  );

  testWidgets('the calendar goes one year after the first day', (tester) async {
    await _open(tester, initial: DateTime(2026, 10, 26, 9), firstDay: firstDay);

    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();

    final calendar = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    expect(calendar.lastDate, DateTime(2027, 10, 25));
  });

  testWidgets('Cancel on the calendar gives nothing and the clock does not '
      'open', (tester) async {
    final state = await _open(
      tester,
      initial: DateTime(2026, 10, 26, 9),
      firstDay: firstDay,
    );

    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byType(TimePickerDialog), findsNothing);
    expect(state.asked, isTrue);
    expect(state.answer, isNull);
  });

  testWidgets('Cancel on the clock gives nothing', (tester) async {
    final state = await _open(
      tester,
      initial: DateTime(2026, 10, 26, 9),
      firstDay: firstDay,
    );

    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(state.asked, isTrue);
    expect(state.answer, isNull);
  });
}
