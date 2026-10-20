import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_client.dart';
import '../../core/api/connection_check.dart';
import '../../core/config/server_address.dart';
import '../../core/config/server_address_provider.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/secondary_button.dart';

/// The Settings page.
///
/// For now it has only the Server card (the other cards come in Phase 2).
/// Figma: "Music Room — Settings" (`17:49316`).
///
/// The top bar, the field, the buttons and the status pill are simple and
/// private here. The shared versions come later: buttons in 1.2, text field in
/// 1.3, top bar in 1.4.
///
/// `ConsumerStatefulWidget` is a `StatefulWidget` that can read providers (the
/// boxes of Riverpod) with `ref`.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  /// It holds the text of the field, and it lets us change that text.
  late final TextEditingController _controller;

  /// A problem to show under the field. `null` means: no problem.
  String? _error;

  /// A good news to show under the field. `null` means: nothing to say.
  String? _info;

  /// What we know about the connection to the address of the field.
  _Connection _connection = _Connection.untested;

  /// A number that goes up at every test (and when the user types). An answer
  /// that comes late, from an older test, is then ignored.
  int _checkNumber = 0;

  @override
  void initState() {
    super.initState();
    // The field starts with the address that the app uses now.
    _controller = TextEditingController(text: ref.read(serverAddressProvider));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// The user typed something, so the old messages and the old test result
  /// are not true anymore.
  void _clearMessages() {
    // A test that is still waiting for its answer is about the old address.
    _checkNumber++;
    if (_error != null ||
        _info != null ||
        _connection != _Connection.untested) {
      setState(() {
        _error = null;
        _info = null;
        _connection = _Connection.untested;
      });
    }
  }

  /// Asks the backend if it answers at the address of the field.
  ///
  /// The address in the field is tested even if it is not saved yet, so the
  /// user can test first and save after.
  Future<void> _testConnection() async {
    final text = _controller.text;

    final error = serverAddressError(text);
    if (error != null) {
      setState(() {
        _error = error;
        _info = null;
        _connection = _Connection.untested;
      });
      return;
    }

    final number = ++_checkNumber;
    setState(() {
      _error = null;
      _info = null;
      _connection = _Connection.checking;
    });

    final dio = ref.read(dioFactoryProvider)(cleanServerAddress(text));
    final result = await checkConnection(dio);
    dio.close(force: true);

    // The user may have left the page, or typed another address, while we
    // were waiting. Then this answer is not useful anymore.
    if (!mounted || number != _checkNumber) return;
    setState(() {
      _connection = result == ConnectionStatus.connected
          ? _Connection.connected
          : _Connection.unreachable;
    });
  }

  Future<void> _save() async {
    final text = _controller.text;

    final error = serverAddressError(text);
    if (error != null) {
      setState(() {
        _error = error;
        _info = null;
      });
      return;
    }

    final address = cleanServerAddress(text);
    await ref.read(serverAddressProvider.notifier).save(address);

    // The user may have left the page while the device was saving.
    if (!mounted) return;
    // Show the clean address (no space around it, no `/` at the end).
    _controller.text = address;
    setState(() {
      _error = null;
      _info = 'Saved.';
    });
  }

  Future<void> _useDefault() async {
    await ref.read(serverAddressProvider.notifier).useDefault();

    if (!mounted) return;
    _controller.text = ref.read(serverAddressProvider);
    // The address in the field changed, so an old test result is not true.
    _checkNumber++;
    setState(() {
      _error = null;
      _info = 'Back to the default address.';
      _connection = _Connection.untested;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // `SafeArea` keeps the page away from the notch and the home line.
      body: SafeArea(
        child: Column(
          children: [
            const _SettingsTopBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Server', style: AppText.title18),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: _controller,
                        label: 'Server address',
                        hintText: 'http://192.168.1.20:8000',
                        errorText: _error,
                        // The keyboard for web addresses, and no "helpful"
                        // spelling changes.
                        keyboardType: TextInputType.url,
                        autocorrect: false,
                        textInputAction: TextInputAction.done,
                        onChanged: (_) => _clearMessages(),
                        onSubmitted: (_) => _save(),
                      ),
                      // "Saved." is good news, not a problem, so it is not the
                      // `errorText` of the field. It sits under the field in the
                      // same place.
                      if (_error == null && _info != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _info!,
                          style: AppText.body12.copyWith(
                            color: AppColors.statusSuccess,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      // Figma: the "Connection" row, the button on the left
                      // and the pill on the right.
                      _ConnectionRow(
                        connection: _connection,
                        onTest: _testConnection,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SecondaryButton(
                            label: 'Use default',
                            onPressed: _useDefault,
                          ),
                          PrimaryButton(
                            label: 'Save',
                            size: AppButtonSize.small,
                            onPressed: _save,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Only change this for testing.',
                        style: AppText.body12.copyWith(
                          color: AppColors.textSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The top of the page: a back button, "MUSIC ROOM" and the title.
class _SettingsTopBar extends StatelessWidget {
  const _SettingsTopBar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            const _BackButton(),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'MUSIC ROOM',
                    style: AppText.label.copyWith(color: AppColors.textSoft),
                  ),
                  Text('Settings', style: AppText.title22),
                ],
              ),
            ),
            const SizedBox(width: 10),
            // Same width as the back button, so the title stays in the middle.
            // (Figma has the profile button here. It comes later.)
            const SizedBox(width: 44),
          ],
        ),
      ),
    );
  }
}

/// The square back button (44 x 44). It goes back to the Profile tab.
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    // `Tooltip` also gives the button its name for a screen reader.
    return Tooltip(
      message: 'Back',
      child: Material(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.go(AppRoutes.profile),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/chevron_left.svg',
                width: 18,
                height: 18,
                colorFilter: const ColorFilter.mode(
                  AppColors.textSoft,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the page knows about the connection to the address of the field.
enum _Connection {
  /// No test yet (or the address changed since the last test).
  untested,

  /// A test is running.
  checking,

  /// The backend answered.
  connected,

  /// Nothing answered.
  unreachable,
}

/// The "Test connection" button on the left and the status pill on the right.
///
/// Figma: the "Connection" row of the Server card (`17:49333`).
class _ConnectionRow extends StatelessWidget {
  const _ConnectionRow({required this.connection, required this.onTest});

  final _Connection connection;
  final VoidCallback onTest;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SecondaryButton(
          label: 'Test connection',
          // Off while a test is running, so a second tap does nothing.
          onPressed: connection == _Connection.checking ? null : onTest,
        ),
        _StatusPill(connection: connection),
      ],
    );
  }
}

/// A small round label that tells the result of the test.
///
/// Figma: the Pill component. "Connected" is its green variant, with a check
/// icon (`17:50920`). Figma has no pill for a problem, so "Can't reach the
/// server" uses the error colors of the design (`text/error` on
/// `surface/error`) with the "x" icon of the pill `17:50849`.
class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.connection});

  final _Connection connection;

  @override
  Widget build(BuildContext context) {
    switch (connection) {
      case _Connection.untested:
        // Nothing to say yet.
        return const SizedBox.shrink();
      case _Connection.checking:
        return _pill(
          background: AppColors.surfaceChip,
          color: AppColors.textSoft,
          text: 'Testing…',
          leading: const SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              color: AppColors.textSoft,
            ),
          ),
        );
      case _Connection.connected:
        return _pill(
          background: AppColors.surfaceSuccessTint,
          color: AppColors.statusSuccess,
          text: 'Connected',
          leading: _icon('assets/icons/check.svg', AppColors.statusSuccess),
        );
      case _Connection.unreachable:
        return _pill(
          background: AppColors.surfaceError,
          color: AppColors.textError,
          text: "Can't reach the server",
          leading: _icon('assets/icons/x.svg', AppColors.textError),
        );
    }
  }

  /// A 12 x 12 icon painted with [color].
  Widget _icon(String asset, Color color) {
    return SvgPicture.asset(
      asset,
      width: 12,
      height: 12,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }

  /// The pill: 10 pixels on each side, 4 above and below, 5 between the icon
  /// and the text, fully round (Figma). With a line of 18, it is 26 pixels high.
  Widget _pill({
    required Color background,
    required Color color,
    required String text,
    required Widget leading,
  }) {
    return Semantics(
      // A screen reader says the new result when it appears.
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              leading,
              const SizedBox(width: 5),
              Text(text, style: AppText.body12Medium.copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
