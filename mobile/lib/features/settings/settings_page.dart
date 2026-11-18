import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_client.dart';
import '../../core/api/connection_check.dart';
import '../../core/config/server_address.dart';
import '../../core/config/server_address_provider.dart';
import '../../data/auth_controller.dart';
import '../../data/google_sign_in_service.dart';
import '../../data/linked_accounts.dart';
import '../../data/log_out.dart';
import '../../data/my_profile_controller.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/google_web_button.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/responsive_layout.dart';
import '../../shared/widgets/secondary_button.dart';
import '../../shared/widgets/status_pill.dart';
import '../profile/my_profile_button.dart';
import 'change_password_sheet.dart';
import 'device_card.dart';
import 'linked_accounts_card.dart';
import 'security_card.dart';
import 'subscription_card.dart';

/// The Settings page.
///
/// The cards, from the top: Server (made in 0.8), Linked accounts, Security,
/// This device, and the button *Log out* (made in 2.1). *This device* shows what
/// the app sends with every call, and *Log out* really logs out (made in 2.2);
/// *Change password* opens the sheet of 2.3, and *Link* links the Google account of the user
/// (subject V.1, 2026-11-18: see [LinkedAccountsController]). Figma:
/// "Music Room — Settings" (`17:49316`).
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

  /// `true` while *Log out* works (the button shows a spinner).
  bool _loggingOut = false;

  /// `true` while the link of Google works (the button *Link* shows a spinner).
  bool _linking = false;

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

  /// The card *This device*: the three things that the app sends with every
  /// call (see `ClientInfo`), written as the backend gets them.
  Widget _buildDeviceCard() {
    final sent = ref.watch(clientInfoProvider).headers;
    return ThisDeviceCard(
      platform: sent['X-Client-Platform']!,
      device: sent['X-Device-Model']!,
      appVersion: sent['X-App-Version']!,
    );
  }

  /// The row *Change password*: opens the sheet, and says so when the password
  /// was changed.
  Future<void> _openChangePassword() async {
    // Taken now: after the wait this page may be gone.
    final messenger = ScaffoldMessenger.of(context);
    final changed = await showChangePasswordSheet(context);
    if (changed == true) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Password updated.')),
      );
    }
  }

  /// What *Link* does: links the Google account of the user (the window of Google on a phone; on the web
  /// the button that Google draws gives the [token] by itself), then says how it went.
  Future<void> _linkGoogle({String? token}) async {
    if (_linking) return;
    // Taken now: after the wait this page may be gone.
    final messenger = ScaffoldMessenger.of(context);
    final links = ref.read(linkedAccountsProvider.notifier);
    setState(() => _linking = true);

    final result = await links.linkGoogle(
      token: token,
      myEmail: ref.read(myProfileProvider).value?.email,
    );

    if (mounted) setState(() => _linking = false);
    final message = result.message;
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  /// The card *Linked accounts*: the state of Google, from the backend (`linked_accounts` of
  /// `auth/me/`), and the button that links it. A user who is not signed in (Settings is open before the
  /// log in) has nothing to link: the button is pale and the backend is not asked.
  Widget _buildLinkedAccountsCard() {
    final signedIn = ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    final accounts = ref.watch(linkedAccountsProvider);
    final linked = accounts.value ?? LinkedAccounts.none;
    // Pale while the backend has not said yet (a *Link* that turns into *Linked* a moment later would
    // be a lie).
    final canLink = signedIn && accounts.hasValue && !_linking;
    final google = ref.watch(googleSignInServiceProvider);
    final smallLink = Align(
      alignment: Alignment.centerLeft,
      child: PrimaryButton(
        label: 'Link',
        size: AppButtonSize.small,
        isLoading: _linking,
        onPressed: canLink ? _linkGoogle : null,
      ),
    );
    return LinkedAccountsCard(
      googleLinked: linked.google,
      email: linked.googleEmail,
      linking: _linking,
      onLinkGoogle: canLink ? _linkGoogle : null,
      // On the web only the button that Google draws can start the sign-in of Google: it gives the
      // token by itself.
      webLinkButton: canLink && google != null && google.needsRenderedButton
          ? GoogleWebButton(
              web: GoogleWebSignIn(
                ready: google.ready,
                tokens: google.tokens,
                onToken: (token) => _linkGoogle(token: token),
              ),
              fallback: smallLink,
              continueWith: true,
            )
          : null,
    );
  }

  /// What *Log out* does: cancel the login on the backend, forget the Google
  /// account, clear the login of the phone, and go to Welcome.
  Future<void> _logOut() async {
    if (_loggingOut) return;
    // Taken now: after the wait this page may be gone.
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() => _loggingOut = true);

    final result = await ref.read(logOutProvider).run();

    // Settings is open to everybody (a user who is not signed in can set the
    // address of the server), so the router does not move a signed-out user away
    // from it: we go to Welcome ourselves.
    router.go(AppRoutes.welcome);
    if (result == LogOutResult.onlyHere) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Logged out on this phone only: the server could not be told.',
          ),
        ),
      );
    }
  }

  /// The Server card: the address of the backend, the test, and the buttons.
  Widget _buildServerCard() {
    return AppCard(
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
              style: AppText.body12.copyWith(color: AppColors.statusSuccess),
            ),
          ],
          const SizedBox(height: 16),
          // Figma: the "Connection" row, the button on the left
          // and the pill on the right.
          _ConnectionRow(connection: _connection, onTest: _testConnection),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SecondaryButton(label: 'Use default', onPressed: _useDefault),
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
            style: AppText.body12.copyWith(color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // `SafeArea` keeps the page away from the notch and the home line.
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final size = WindowSize.forWidth(width);
            if (!size.isCompact) return _wide(context, width, size);
            return Column(
              children: [
                _topBar(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildServerCard(),
                        const SizedBox(height: 16),
                        ..._otherCards(),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// The widest content of a big window: two columns of form side by side.
  static const double _twoColumnsMaxWidth =
      2 * AppLayout.formMaxWidth + AppLayout.columnGap;

  /// The page on a wide window (bonus VI.1), [width] wide.
  ///
  /// A tablet keeps the column of the phone, as wide as a form in the middle (the
  /// Server card is a form). From [WindowSize.expanded] the Server card is on the
  /// left and the other cards (with *Log out*) on the right, each column at most a
  /// form wide. A phone held sideways (a short window) keeps one column.
  Widget _wide(BuildContext context, double width, WindowSize size) {
    final short = AppLayout.isShort(MediaQuery.sizeOf(context).height);
    final maxWidth = size.atLeast(WindowSize.expanded) && !short
        ? _twoColumnsMaxWidth
        : AppLayout.formMaxWidth;
    final side = AppLayout.sideInset(width, maxWidth: maxWidth);
    return Column(
      children: [
        _topBar(contentMaxWidth: maxWidth),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(side, 20, side, 32),
            // One under the other (the order of the phone) when the content is a
            // form wide; side by side when it holds two. Each column is a group for
            // the Tab key: it goes through the Server card first.
            child: TwoPane(
              breakpoint: AppLayout.readingMaxWidth,
              start: FocusTraversalGroup(child: _buildServerCard()),
              end: FocusTraversalGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _otherCards(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Figma: the Top bar. Both the back arrow and the profile button lead to the
  /// Profile tab. When Settings was put over a page (the page *Can't reach the
  /// server*, 6.5), the arrow goes back to it. On a wide window [contentMaxWidth]
  /// puts the buttons at the edges of the content.
  Widget _topBar({double? contentMaxWidth}) {
    return AppTopBar(
      title: 'Settings',
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.profile),
      trailing: MyProfileButton(onPressed: () => context.go(AppRoutes.profile)),
      contentMaxWidth: contentMaxWidth,
    );
  }

  /// The cards under the Server card, 16 apart, and *Log out*.
  List<Widget> _otherCards() {
    return [
      // Google linked or not, and the button that links it (subject V.1).
      _buildLinkedAccountsCard(),
      const SizedBox(height: 16),
      SecurityCard(onChangePassword: _openChangePassword),
      const SizedBox(height: 16),
      // The offer of the user, Free or Premium (bonus VI.3). It draws nothing (not even the space
      // under it) until the backend has said which offer the user is on.
      const SubscriptionCard(),
      _buildDeviceCard(),
      const SizedBox(height: 16),
      SecondaryButton(
        kind: SecondaryButtonKind.danger,
        label: 'Log out',
        iconAsset: 'assets/icons/log_out.svg',
        isLoading: _loggingOut,
        onPressed: _loggingOut ? null : _logOut,
      ),
    ];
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
/// Figma: the "Connection" row of the Server card (`17:49333`). On a narrow phone
/// (320) the button and the long pill *Can't reach the server* do not fit side by
/// side: the pill then goes under the button, 8 lower (a `Wrap`), instead of going
/// out of the card.
class _ConnectionRow extends StatelessWidget {
  const _ConnectionRow({required this.connection, required this.onTest});

  final _Connection connection;
  final VoidCallback onTest;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 8,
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
/// `surface/error`) with the "x" icon of the pill `17:50849`. The look of the
/// pill itself is in `StatusPill`.
class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.connection});

  final _Connection connection;

  @override
  Widget build(BuildContext context) {
    // `liveRegion`: a screen reader says the new result when it appears.
    switch (connection) {
      case _Connection.untested:
        // Nothing to say yet.
        return const SizedBox.shrink();
      case _Connection.checking:
        return const StatusPill(
          background: AppColors.surfaceChip,
          color: AppColors.textSoft,
          text: 'Testing…',
          leading: SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              color: AppColors.textSoft,
            ),
          ),
          liveRegion: true,
        );
      case _Connection.connected:
        return StatusPill.success(text: 'Connected', liveRegion: true);
      case _Connection.unreachable:
        return const StatusPill(
          background: AppColors.surfaceError,
          color: AppColors.textError,
          text: "Can't reach the server",
          leading: StatusPillIcon('assets/icons/x.svg', AppColors.textError),
          liveRegion: true,
        );
    }
  }
}
