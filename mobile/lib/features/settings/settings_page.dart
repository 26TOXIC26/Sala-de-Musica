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

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  late final TextEditingController _controller;

  String? _error;

  String? _info;

  _Connection _connection = _Connection.untested;

  int _checkNumber = 0;

  bool _loggingOut = false;

  bool _linking = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(serverAddressProvider));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clearMessages() {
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

    if (!mounted) return;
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
    _checkNumber++;
    setState(() {
      _error = null;
      _info = 'Back to the default address.';
      _connection = _Connection.untested;
    });
  }

  Widget _buildDeviceCard() {
    final sent = ref.watch(clientInfoProvider).headers;
    return ThisDeviceCard(
      platform: sent['X-Client-Platform']!,
      device: sent['X-Device-Model']!,
      appVersion: sent['X-App-Version']!,
    );
  }

  Future<void> _openChangePassword() async {
    final messenger = ScaffoldMessenger.of(context);
    final changed = await showChangePasswordSheet(context);
    if (changed == true) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Password updated.')),
      );
    }
  }

  Future<void> _linkGoogle({String? token}) async {
    if (_linking) return;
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

  Widget _buildLinkedAccountsCard() {
    final signedIn = ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    final accounts = ref.watch(linkedAccountsProvider);
    final linked = accounts.value ?? LinkedAccounts.none;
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

  Future<void> _logOut() async {
    if (_loggingOut) return;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() => _loggingOut = true);

    final result = await ref.read(logOutProvider).run();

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
            keyboardType: TextInputType.url,
            autocorrect: false,
            textInputAction: TextInputAction.done,
            onChanged: (_) => _clearMessages(),
            onSubmitted: (_) => _save(),
          ),
          if (_error == null && _info != null) ...[
            const SizedBox(height: 6),
            Text(
              _info!,
              style: AppText.body12.copyWith(color: AppColors.statusSuccess),
            ),
          ],
          const SizedBox(height: 16),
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

  static const double _twoColumnsMaxWidth =
      2 * AppLayout.formMaxWidth + AppLayout.columnGap;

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

  Widget _topBar({double? contentMaxWidth}) {
    return AppTopBar(
      title: 'Settings',
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.profile),
      trailing: MyProfileButton(onPressed: () => context.go(AppRoutes.profile)),
      contentMaxWidth: contentMaxWidth,
    );
  }

  List<Widget> _otherCards() {
    return [
      _buildLinkedAccountsCard(),
      const SizedBox(height: 16),
      SecurityCard(onChangePassword: _openChangePassword),
      const SizedBox(height: 16),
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

enum _Connection { untested, checking, connected, unreachable }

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
          onPressed: connection == _Connection.checking ? null : onTest,
        ),
        _StatusPill(connection: connection),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.connection});

  final _Connection connection;

  @override
  Widget build(BuildContext context) {
    switch (connection) {
      case _Connection.untested:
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
