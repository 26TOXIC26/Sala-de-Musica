import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/labeled_divider.dart';
import '../../shared/widgets/mini_player.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/secondary_button.dart';
import '../../shared/widgets/social_button.dart';
import '../../shared/widgets/status_pill.dart';
import '../settings/linked_accounts_card.dart';
import 'location_demo.dart';
import 'now_playing_demo.dart';
import 'track_search_demo.dart';

/// Writes a color as text: `#5FA8B3`, or `#5FA8B3 at 10%` when it is see-through.
String describeColor(Color color) {
  // `toARGB32()` packs the color in one number: alpha, red, green, blue.
  // `& 0xFFFFFF` keeps only red, green and blue.
  final rgb = color.toARGB32() & 0xFFFFFF;
  final hex = rgb.toRadixString(16).toUpperCase().padLeft(6, '0');
  final percent = (color.a * 100).round();
  return percent == 100 ? '#$hex' : '#$hex at $percent%';
}

/// Writes a text style as text, with the same numbers as Figma:
/// `Plus Jakarta Sans SemiBold · 22 px · line 28 · tracking -0.5`.
String describeTextStyle(TextStyle style) {
  // Flutter counts weights in hundreds: 400 is Regular, 600 is SemiBold.
  const weightNames = {400: 'Regular', 500: 'Medium', 600: 'SemiBold'};
  final weightNumber = style.fontWeight?.value;
  final weight = weightNames[weightNumber] ?? '$weightNumber';
  final italic = style.fontStyle == FontStyle.italic ? ' Italic' : '';

  // Flutter keeps the line height as "times the font size". Figma uses pixels,
  // so we multiply: 28 / 22 * 22 = 28.
  final height = style.height;
  final line = height == null ? 'auto' : _number(height * style.fontSize!);

  final tracking = style.letterSpacing ?? 0;

  return [
    '${style.fontFamily} $weight$italic',
    '${_number(style.fontSize!)} px',
    'line $line',
    // No tracking (0) is the normal case, so we do not write it.
    if (tracking != 0) 'tracking ${_number(tracking)}',
  ].join(' · ');
}

/// Writes a number without the noise of the computer: 28.000000000000004
/// becomes `28`, and 0.6 stays `0.6`.
String _number(double value) {
  final rounded = value.roundToDouble();
  return (value - rounded).abs() < 0.001 ? '${rounded.toInt()}' : '$value';
}

/// A page for us (the developers), not for the users.
///
/// It lists every text style and every color of the design with its Figma name
/// and its value, and shows every button in all its states, so we can check the
/// app against Figma. It does not exist in
/// the release app (see `createRouter`). Its address is `AppRoutes.styleGuide`.
class StyleGuidePage extends StatelessWidget {
  const StyleGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // The arrow goes back to the app (the Home tab).
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to the app',
          onPressed: () => context.go(AppRoutes.home),
        ),
        title: const Text('Style guide'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ..._buildTextStyles(AppText.all),
            ..._buildColors(AppColors.all),
            ..._buildButtons(),
            ..._buildTextFields(),
            ..._buildTopBarAndBanners(),
            ..._buildSettingsParts(),
            ..._buildMiniPlayer(),
            ..._buildLocation(),
            ..._buildSheets(context),
          ],
        ),
      ),
    );
  }

  /// The card of the mini player in its looks (it needs no player: the numbers
  /// are written here).
  List<Widget> _buildMiniPlayer() {
    return [
      const SizedBox(height: 32),
      Text('Mini player', style: AppText.title22),
      const SizedBox(height: 8),
      Text(
        'The card above the tab bar (Figma 1:1058). The real bar is on the '
        '4 tabs while a preview is loaded.',
        style: AppText.body12.copyWith(color: AppColors.textSoft),
      ),
      _TitledSample(
        title: 'MiniPlayer · playing, 42% played (the Figma numbers)',
        child: MiniPlayer(
          title: 'Sunset Flight',
          artist: 'Arlo Parks & Ezra',
          progress: 0.42,
          isPlaying: true,
          onPlayPause: () {},
        ),
      ),
      _TitledSample(
        title: 'MiniPlayer · paused at the start',
        child: MiniPlayer(
          title: 'Sunset Flight',
          artist: 'Arlo Parks & Ezra',
          onPlayPause: () {},
        ),
      ),
      _TitledSample(
        title: 'MiniPlayer · the preview is being fetched',
        child: MiniPlayer(
          title: 'Sunset Flight',
          artist: 'Arlo Parks & Ezra',
          isPreparing: true,
          onPlayPause: () {},
        ),
      ),
      _TitledSample(
        title: 'MiniPlayer · a long title and a long artist',
        child: MiniPlayer(
          title: 'Harder, Better, Faster, Stronger (Alive 2007 Remastered)',
          artist: 'Daft Punk, Pharrell Williams and a very long list of names',
          progress: 0.9,
          isPlaying: true,
          onPlayPause: () {},
        ),
      ),
    ];
  }

  /// The helper of the location (mini phase 4.3): it reads the position, after the
  /// system or the browser asked the user.
  List<Widget> _buildLocation() {
    return [
      const SizedBox(height: 32),
      Text('Location', style: AppText.title22),
      const SizedBox(height: 8),
      Text(
        'The button asks for the position (the browser or the phone asks you to '
        'allow it) and shows it, with the distance to the Eiffel Tower.',
        style: AppText.body12.copyWith(color: AppColors.textSoft),
      ),
      const SizedBox(height: 12),
      const LocationDemo(),
    ];
  }

  /// The sheets that need a page behind them to be seen: one button each, with
  /// sample data and no backend.
  List<Widget> _buildSheets(BuildContext context) {
    return [
      const SizedBox(height: 32),
      Text('Sheets', style: AppText.title22),
      const SizedBox(height: 8),
      Text(
        'Track search (Figma 17:49452): the live search (the backend must run). '
        'Add only pretends: no event or playlist exists yet.',
        style: AppText.body12.copyWith(color: AppColors.textSoft),
      ),
      const SizedBox(height: 12),
      SecondaryButton(
        label: 'Track search sheet',
        onPressed: () => showTrackSearchDemo(context),
      ),
      const SizedBox(height: 16),
      Text(
        'Now Playing (Figma 1:1906): the whole page with the Figma numbers. '
        'The play button flips and the progress line can be moved; the other buttons do '
        'nothing.',
        style: AppText.body12.copyWith(color: AppColors.textSoft),
      ),
      const SizedBox(height: 12),
      SecondaryButton(
        label: 'Now Playing page',
        onPressed: () => showNowPlayingDemo(context),
      ),
    ];
  }

  /// The title, a short help, and one block for each text style.
  List<Widget> _buildTextStyles(List<FigmaTextStyle> styles) {
    return [
      Text('Text styles', style: AppText.title22),
      const SizedBox(height: 8),
      Text(
        '${styles.length} styles, copied from the Figma text styles. In Dart, '
        'the Figma style `Title/22/SemiBold` is written `AppText.title22`.',
        style: AppText.body14,
      ),
      const SizedBox(height: 8),
      Text(
        'Figma has more styles, but the others only change the line height. '
        'plan.md (part 4.3) says which one is which.',
        style: AppText.body12.copyWith(color: AppColors.textSoft),
      ),
      const SizedBox(height: 8),
      for (final entry in styles) _TextStyleRow(entry),
      const SizedBox(height: 32),
    ];
  }

  /// The title, a short help, and one row for each color.
  List<Widget> _buildColors(List<FigmaColor> colors) {
    return [
      Text('Colors', style: AppText.title22),
      const SizedBox(height: 8),
      Text(
        '${colors.length} colors, copied from the Figma variables '
        '"Music Room — Colors". In Dart, the Figma name `surface/card` '
        'is written `AppColors.surfaceCard`.',
        style: AppText.body14,
      ),
      const SizedBox(height: 8),
      Text(
        'Figma also has helper variables named like '
        '`action/primary/opacity-30` (the same color with 30% opacity). '
        'We do not copy them. In Dart we write '
        '`AppColors.actionPrimary.withValues(alpha: 0.3)`.',
        style: AppText.body12.copyWith(color: AppColors.textSoft),
      ),
      ..._buildRows(colors),
    ];
  }

  /// The title, a short help, and every button in all its states.
  List<Widget> _buildButtons() {
    return [
      const SizedBox(height: 32),
      Text('Buttons', style: AppText.title22),
      const SizedBox(height: 8),
      Text(
        'The buttons of the design (Figma: Primary button, Secondary button '
        'and Social button) and the line "OR CONNECT WITH". Figma draws only '
        'the normal look. The other 3 states are our choice: pressed is a veil '
        'of the text color, disabled is 40%, loading is a spinner.',
        style: AppText.body14,
      ),
      const _GroupTitle('PRIMARY BUTTON'),
      _ButtonStates(
        title: 'PrimaryButton · large',
        builder: (sample) => PrimaryButton(
          label: 'Create account',
          onPressed: sample.onPressed,
          isLoading: sample.isLoading,
          statesController: sample.statesController,
        ),
      ),
      _ButtonStates(
        title: 'PrimaryButton · small',
        builder: (sample) => PrimaryButton(
          label: 'Accept',
          size: AppButtonSize.small,
          onPressed: sample.onPressed,
          isLoading: sample.isLoading,
          statesController: sample.statesController,
        ),
      ),
      _TitledSample(
        title: 'PrimaryButton · large, with an icon',
        child: PrimaryButton(
          label: 'Invite a friend',
          iconAsset: 'assets/icons/user_round_plus.svg',
          onPressed: () {},
        ),
      ),
      const _GroupTitle('SECONDARY BUTTON'),
      _ButtonStates(
        title: 'SecondaryButton · chip',
        builder: (sample) => SecondaryButton(
          label: 'Reject',
          onPressed: sample.onPressed,
          isLoading: sample.isLoading,
          statesController: sample.statesController,
        ),
      ),
      _TitledSample(
        title: 'SecondaryButton · outline',
        child: SecondaryButton(
          kind: SecondaryButtonKind.outline,
          label: 'Follow',
          onPressed: () {},
        ),
      ),
      _ButtonStates(
        title: 'SecondaryButton · danger, with an icon',
        builder: (sample) => SecondaryButton(
          kind: SecondaryButtonKind.danger,
          label: 'Log out',
          iconAsset: 'assets/icons/log_out.svg',
          onPressed: sample.onPressed,
          isLoading: sample.isLoading,
          statesController: sample.statesController,
        ),
      ),
      _TitledSample(
        title: 'SecondaryButton · card',
        child: SecondaryButton(
          kind: SecondaryButtonKind.card,
          label: 'Change server address',
          onPressed: () {},
        ),
      ),
      const _GroupTitle('SOCIAL BUTTON'),
      _ButtonStates(
        title: 'SocialButton · Google (169 pixels wide in Figma)',
        builder: (sample) => SizedBox(
          width: 169,
          child: SocialButton(
            provider: SocialProvider.google,
            onPressed: sample.onPressed,
            isLoading: sample.isLoading,
            statesController: sample.statesController,
          ),
        ),
      ),
      const _GroupTitle('DIVIDER'),
      const _TitledSample(
        title: 'LabeledDivider',
        child: LabeledDivider(label: 'OR CONNECT WITH'),
      ),
    ];
  }

  /// The title, a short help, the pills and the card of the linked accounts.
  List<Widget> _buildSettingsParts() {
    return [
      const SizedBox(height: 32),
      Text('Settings', style: AppText.title22),
      const SizedBox(height: 8),
      Text(
        'The pill and the Linked accounts card of the Settings page (Figma: '
        'Pill, Linked accounts). The card has two looks: Google linked (the '
        'pill and the email) and Google not linked (the button Link).',
        style: AppText.body14,
      ),
      const _GroupTitle('PILL'),
      _TitledSample(
        title: 'StatusPill.success',
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            StatusPill.success(text: 'Connected'),
            StatusPill.success(text: 'Linked'),
            StatusPill.success(text: 'Email verified'),
          ],
        ),
      ),
      const _GroupTitle('LINKED ACCOUNTS'),
      const _TitledSample(
        title: 'LinkedAccountsCard · Google linked',
        child: LinkedAccountsCard(googleLinked: true, email: 'maya@studio.cc'),
      ),
      _TitledSample(
        title: 'LinkedAccountsCard · Google not linked',
        child: LinkedAccountsCard(onLinkGoogle: () {}),
      ),
    ];
  }

  /// The title, a short help, and the text field in all its states.
  List<Widget> _buildTextFields() {
    return [
      const SizedBox(height: 32),
      Text('Text fields', style: AppText.title22),
      const SizedBox(height: 8),
      Text(
        'The Text field of the design (Figma: Text field). Tap a field to see '
        'its real cyan line. The eye of a password field shows and hides the '
        'text. Figma draws no message for an error and no disabled look: the '
        'message and the 40% are our choice.',
        style: AppText.body14,
      ),
      const _TextFieldSamples(),
    ];
  }

  /// The title, a short help, the top bar and the banners.
  List<Widget> _buildTopBarAndBanners() {
    return [
      const SizedBox(height: 32),
      Text('Top bar and banners', style: AppText.title22),
      const SizedBox(height: 8),
      Text(
        'The Top bar and the Banner of the design (Figma: Top bar, Banner). '
        'The bar is 390 pixels wide here, like on a phone. A title that is too '
        'long ends with "…".',
        style: AppText.body14,
      ),
      const _GroupTitle('TOP BAR'),
      _TitledSample(
        title: 'AppTopBar · back button, title, profile button',
        child: _PhoneWidth(
          child: AppTopBar(
            title: 'Create account',
            onBack: () {},
            trailing: TopBarProfileButton(onPressed: () {}),
          ),
        ),
      ),
      _TitledSample(
        title: 'AppTopBar · back button only',
        child: _PhoneWidth(
          child: AppTopBar(title: 'Change password', onBack: () {}),
        ),
      ),
      _TitledSample(
        title: 'AppTopBar · a title that is too long',
        child: _PhoneWidth(
          child: AppTopBar(
            title: 'A page with a very very long title',
            onBack: () {},
            trailing: TopBarProfileButton(onPressed: () {}),
          ),
        ),
      ),
      const _GroupTitle('BANNER'),
      const _TitledSample(
        title: 'AppBanner · error',
        child: AppBanner(
          kind: AppBannerKind.error,
          message: 'Wrong email or password.',
        ),
      ),
      _TitledSample(
        title: 'AppBanner · warning, with a link',
        child: AppBanner(
          kind: AppBannerKind.warning,
          message: 'Your email is not verified yet. Check your inbox.',
          linkLabel: 'Verify now',
          onLinkPressed: () {},
        ),
      ),
      const _TitledSample(
        title: 'AppBanner · success',
        child: AppBanner(
          kind: AppBannerKind.success,
          message: 'If this email exists, a reset code was sent.',
        ),
      ),
      const _TitledSample(
        title: 'AppBanner · info',
        child: AppBanner(
          kind: AppBannerKind.info,
          message: 'Only invited friends can join this room.',
        ),
      ),
      const _TitledSample(
        title: 'AppBanner · a long message goes on more lines',
        child: AppBanner(
          kind: AppBannerKind.error,
          message:
              "We could not reach the server. Check your connection and the "
              "server address, then try again in a moment.",
        ),
      ),
    ];
  }

  /// One row per color. A small title starts each group.
  List<Widget> _buildRows(List<FigmaColor> colors) {
    final rows = <Widget>[];
    String? lastGroup;

    for (final entry in colors) {
      // The first part of a Figma name is its group: `surface/card` is in `surface`.
      final group = entry.name.split('/').first;
      if (group != lastGroup) {
        rows.add(_GroupTitle(group.toUpperCase()));
        lastGroup = group;
      }
      rows.add(_ColorRow(entry));
    }
    return rows;
  }
}

/// One text style: an example written in the style, its name in Dart, its
/// numbers, and its name in Figma.
class _TextStyleRow extends StatelessWidget {
  const _TextStyleRow(this.entry);

  final FigmaTextStyle entry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A thin line between two styles.
          Divider(height: 1, color: AppColors.surfaceRaised),
          const SizedBox(height: 14),
          // The example, written in the style. This is what we compare to Figma.
          Text(entry.example, style: entry.style),
          const SizedBox(height: 6),
          Text(
            'AppText.${entry.dartName}',
            style: AppText.body12SemiBold.copyWith(
              color: AppColors.actionPrimary,
            ),
          ),
          // The numbers are read from the style itself, so they cannot lie.
          Text(
            describeTextStyle(entry.style),
            style: AppText.body12.copyWith(color: AppColors.textSoft),
          ),
          Text(
            'Figma: ${entry.figmaName}',
            style: AppText.body12.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

/// One color: a square with the color, its Figma name, and its value.
class _ColorRow extends StatelessWidget {
  const _ColorRow(this.entry);

  final FigmaColor entry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          // The square. A thin line around it makes the dark colors visible.
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: entry.color,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.textMuted.withValues(alpha: 0.5),
              ),
            ),
          ),
          const SizedBox(width: 16),
          // `Expanded` gives the text all the space that is left in the row.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.name, style: AppText.body14),
                Text(
                  describeColor(entry.color),
                  style: AppText.body12.copyWith(color: AppColors.textSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows [child] 390 pixels wide, like a phone, and 64 pixels high (the height
/// of the top bar), even though the column of this page is 40 pixels narrower:
/// the page gives its 20 pixels of padding back on each side.
class _PhoneWidth extends StatelessWidget {
  const _PhoneWidth({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: OverflowBox(minWidth: 390, maxWidth: 390, child: child),
    );
  }
}

/// A small title that starts a group (`SURFACE`, `PRIMARY BUTTON`...).
class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 4),
      child: Text(
        text,
        style: AppText.label.copyWith(color: AppColors.actionPrimary),
      ),
    );
  }
}

/// What a button needs to show one state. [_ButtonStates] makes 4 of them.
class _Sample {
  const _Sample({
    required this.onPressed,
    this.isLoading = false,
    this.statesController,
  });

  final VoidCallback? onPressed;
  final bool isLoading;
  final WidgetStatesController? statesController;
}

/// One widget with a small title above it.
class _TitledSample extends StatelessWidget {
  const _TitledSample({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppText.body12.copyWith(color: AppColors.textSoft),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

/// One button in its 4 states: normal, pressed, disabled and loading.
///
/// [builder] makes the button for one state. The *pressed* look needs a finger,
/// so we give the button a `WidgetStatesController` that already says
/// "pressed".
class _ButtonStates extends StatefulWidget {
  const _ButtonStates({required this.title, required this.builder});

  final String title;
  final Widget Function(_Sample sample) builder;

  @override
  State<_ButtonStates> createState() => _ButtonStatesState();
}

class _ButtonStatesState extends State<_ButtonStates> {
  final _pressed = WidgetStatesController({WidgetState.pressed});

  @override
  void dispose() {
    _pressed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final samples = {
      'normal': _Sample(onPressed: () {}),
      'pressed': _Sample(onPressed: () {}, statesController: _pressed),
      'disabled': const _Sample(onPressed: null),
      'loading': _Sample(onPressed: () {}, isLoading: true),
    };

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: AppText.body12SemiBold.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          for (final entry in samples.entries) ...[
            const SizedBox(height: 8),
            Text(
              entry.key,
              style: AppText.body12.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 4),
            widget.builder(entry.value),
          ],
        ],
      ),
    );
  }
}

/// The text field in all its states. It needs a place to keep the texts (the
/// controllers) and the state "focused" for the sample that shows the cyan
/// line without a cursor.
class _TextFieldSamples extends StatefulWidget {
  const _TextFieldSamples();

  @override
  State<_TextFieldSamples> createState() => _TextFieldSamplesState();
}

class _TextFieldSamplesState extends State<_TextFieldSamples> {
  /// The texts of the samples: 4 emails, then 2 passwords.
  late final List<TextEditingController> _controllers;

  /// Says "focused" without a cursor, to show the cyan line.
  final _focusedLook = WidgetStatesController({WidgetState.focused});

  @override
  void initState() {
    super.initState();
    _controllers = [
      for (final text in [
        'maya@studio.cc',
        'maya@studio.cc',
        'maya@studio.cc',
        'maya@studio.cc',
        'secret1234',
        'secret1234',
      ])
        TextEditingController(text: text),
    ];
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    _focusedLook.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _GroupTitle('TEXT FIELD'),
        const _TitledSample(
          title: 'AppTextField · label and hint',
          child: AppTextField(label: 'Display name', hintText: 'Your name'),
        ),
        _TitledSample(
          title: 'AppTextField · with a text',
          child: AppTextField(label: 'Email', controller: _controllers[0]),
        ),
        _TitledSample(
          title: 'AppTextField · focused (the cyan line)',
          child: AppTextField(
            label: 'Email',
            controller: _controllers[1],
            statesController: _focusedLook,
          ),
        ),
        _TitledSample(
          title: 'AppTextField · error',
          child: AppTextField(
            label: 'Email',
            controller: _controllers[2],
            errorText: 'Enter a valid email address.',
          ),
        ),
        const _TitledSample(
          title: 'AppTextField · password, with a hint and a helper',
          child: AppTextField(
            label: 'Password',
            hintText: 'Create a password',
            helperText: 'At least 8 characters',
            isPassword: true,
          ),
        ),
        _TitledSample(
          title: 'AppTextField · password with a text (tap the eye)',
          child: AppTextField(
            label: 'Password',
            controller: _controllers[4],
            isPassword: true,
          ),
        ),
        _TitledSample(
          title: 'AppTextField · password with an error',
          child: AppTextField(
            label: 'Confirm new password',
            controller: _controllers[5],
            isPassword: true,
            errorText: 'The passwords are not the same.',
          ),
        ),
        _TitledSample(
          title: 'AppTextField · a small action (Paste)',
          child: AppTextField(
            label: 'Code from the email',
            hintText: 'Enter your code',
            actionLabel: 'Paste',
            // The sample does nothing: the style guide only shows the look.
            onActionPressed: () {},
          ),
        ),
        _TitledSample(
          title: 'AppTextField · disabled',
          child: AppTextField(
            label: 'Email',
            controller: _controllers[3],
            enabled: false,
          ),
        ),
      ],
    );
  }
}
