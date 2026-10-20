import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../core/validation/field_rules.dart';
import '../../data/auth_repository.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/labeled_divider.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/social_button.dart';

/// The Register page: a new user makes an account.
///
/// Figma: "Music Room — Register" (`17:48555`).
///
/// The look came in mini phase 1.5, the checks on the phone in 1.6, and the
/// call to the backend in 1.7:
///
/// - A field shows its message after the user *leaves* it (and then keeps it
///   up to date while the user types). So the page does not shout at someone who
///   is still writing their first letter.
/// - The big button is pale, and does nothing, until the 3 values are fine.
/// - A tap on the big button sends the form (`POST auth/register/`). While the
///   backend works, the button shows a spinner and the fields are pale. If all
///   is well, the page opens the Verify email page. If not, the problem shows
///   under the field that the backend names, or in a banner under the title
///   when it names none (no network, a crash of the server...).
///
/// `ConsumerStatefulWidget` is a `StatefulWidget` that can read providers (the
/// boxes of Riverpod) with `ref`.
class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  // The 3 fields, each with its rule (the rules are in `field_rules.dart`).
  final _name = _FormInput(displayNameError);
  final _email = _FormInput(emailError);
  final _password = _FormInput(passwordError);

  /// Moves the page up and down. We need it to go back to the top when a
  /// problem shows (see `_showProblem`).
  final _scroll = ScrollController();

  /// `true` while we wait for the answer of the backend.
  bool _isLoading = false;

  /// A problem that belongs to no field (no network, a crash of the server...),
  /// shown in a banner. `null` means: nothing to say.
  String? _problem;

  List<_FormInput> get _inputs => [_name, _email, _password];

  /// Can the user press the big button? Only when the 3 values are fine.
  bool get _isValid => _inputs.every((input) => input.isValid);

  @override
  void initState() {
    super.initState();
    for (final input in _inputs) {
      input.focusNode.addListener(() => _onFocusChanged(input));
    }
  }

  @override
  void dispose() {
    for (final input in _inputs) {
      input.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  void _onFocusChanged(_FormInput input) {
    // The user left the field. From now on it shows its message (if it has one).
    // `mounted` is false when the page is closing: then there is nothing to draw.
    if (mounted && !input.focusNode.hasFocus && !input.left) {
      setState(() => input.left = true);
    }
  }

  /// The text of [input] changed. The old message of the backend is not true
  /// any more, and a message (or the big button) may change, so draw the page
  /// again.
  void _onChanged(_FormInput input) {
    setState(() => input.serverError = null);
  }

  /// The user pressed *done* (or Enter) in the password field. It is the same
  /// as the big button, but only when the 3 values are fine.
  void _onPasswordSubmitted(String text) {
    if (_isValid) _createAccount();
  }

  /// What the big button does: sends the form to the backend.
  Future<void> _createAccount() async {
    // A second tap (or the keyboard) while we wait must not send it twice.
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      // A new try: forget the problems of the last one.
      _problem = null;
      for (final input in _inputs) {
        input.serverError = null;
      }
    });

    final String savedEmail;
    try {
      savedEmail = await ref
          .read(authRepositoryProvider)
          .register(
            // The repository cuts the spaces and writes the email in lower
            // case.
            email: _email.controller.text,
            password: _password.controller.text,
            displayName: _name.controller.text,
          );
    } catch (error) {
      // The user may have left the page while we waited.
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _showProblem(ApiException.from(error));
      });
      return;
    }

    if (!mounted) return;
    // The account is made, and the backend sent the email. `go` replaces this
    // page, so a "back" does not come to a filled form. The page stays in the
    // "loading" look until it is gone.
    context.go(AppRoutes.verifyEmailFor(savedEmail));
  }

  /// Shows what went wrong: under the field that the backend names (for
  /// example *This email is already used*), or in a banner when the problem
  /// belongs to no field.
  void _showProblem(ApiException problem) {
    final fields = {
      'display_name': _name,
      'email': _email,
      'password': _password,
    };

    for (final entry in problem.fieldErrors.entries) {
      final input = fields[entry.key];
      if (input != null) {
        input.serverError = _capitalized(entry.value);
      } else {
        // `non_field_errors`, or a field that this page does not have.
        _problem ??= _capitalized(entry.value);
      }
    }
    // The backend named no field at all (no network, a crash...).
    if (problem.fieldErrors.isEmpty) {
      _problem = _capitalized(problem.message);
    }

    // The problems show in the top part of the page, and the user may have
    // scrolled down to press the big button. So go back to the top, once the
    // page is drawn with the problems.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // `SafeArea` keeps the page away from the notch and the home line.
      body: SafeArea(
        child: Column(
          children: [
            // Figma: the Top bar, with the back arrow and no profile button (a
            // person who has no account has no profile).
            AppTopBar(
              title: 'Create account',
              // The Welcome page does not exist yet (mini phase 1.17). Until
              // then the arrow goes to the Home tab.
              onBack: () => context.go(AppRoutes.home),
            ),
            // The page scrolls on a short screen, or when the keyboard is open.
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Introduction(),
                    // Figma (the Log in page): a banner sits under the title,
                    // 24 pixels from the title and from the fields.
                    if (_problem != null) ...[
                      const SizedBox(height: 24),
                      AppBanner(kind: AppBannerKind.error, message: _problem!),
                    ],
                    const SizedBox(height: 24),
                    // Figma: the "Account details" group, 16 pixels between
                    // the fields. While we wait for the backend, the fields
                    // are pale and cannot be changed (`enabled: false`).
                    AppTextField(
                      controller: _name.controller,
                      focusNode: _name.focusNode,
                      enabled: !_isLoading,
                      label: 'Display name',
                      hintText: 'Your name',
                      errorText: _name.message,
                      keyboardType: TextInputType.name,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => _onChanged(_name),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _email.controller,
                      focusNode: _email.focusNode,
                      enabled: !_isLoading,
                      label: 'Email',
                      hintText: 'you@example.com',
                      errorText: _email.message,
                      keyboardType: TextInputType.emailAddress,
                      // No spelling help for an email address.
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => _onChanged(_email),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _password.controller,
                      focusNode: _password.focusNode,
                      enabled: !_isLoading,
                      label: 'Password',
                      hintText: 'Create a password',
                      // The message takes the place of this helper, so the
                      // page does not move.
                      helperText: 'At least 8 characters',
                      errorText: _password.message,
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                      onChanged: (_) => _onChanged(_password),
                      onSubmitted: _onPasswordSubmitted,
                    ),
                    const SizedBox(height: 24),
                    // `onPressed: null` gives the pale look (Figma draws only
                    // the active button, so the pale one is ours, like for all
                    // the buttons). `isLoading` shows a spinner and ignores
                    // taps while we wait for the backend.
                    PrimaryButton(
                      label: 'Create account',
                      isLoading: _isLoading,
                      onPressed: _isValid ? _createAccount : null,
                    ),
                    const SizedBox(height: 24),
                    const _SocialSignIn(),
                    const SizedBox(height: 24),
                    const _LogInLine(),
                    const SizedBox(height: 24),
                    const _TermsLine(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One field of the form: its text, its focus, and its rule.
///
/// We make the controller and the focus node here (and not inside the field),
/// because the page needs them: the page reads the text to check it, and the
/// page hears when the user leaves the field.
class _FormInput {
  _FormInput(this.rule);

  /// The rule of this field: gets the text, returns the problem as a sentence,
  /// or `null` when the text is fine.
  final String? Function(String text) rule;

  /// Holds the text of the field.
  final controller = TextEditingController();

  /// Tells if the cursor is in the field.
  final focusNode = FocusNode();

  /// `true` after the user has been in the field and left it. Before that, the
  /// field shows no message.
  bool left = false;

  /// A problem that the backend found in this field (for example *This email
  /// is already used*). It stays until the user changes the text, or sends the
  /// form again.
  String? serverError;

  /// Is the text fine now? (Only our own rule: what the backend says is
  /// another thing.)
  bool get isValid => rule(controller.text) == null;

  /// The message to show under the field, or `null` for no message. The word
  /// of the backend comes first.
  String? get message => serverError ?? (left ? rule(controller.text) : null);

  void dispose() {
    controller.dispose();
    focusNode.dispose();
  }
}

/// The title and the short text under it.
///
/// Figma: the "Introduction" frame, 10 pixels between the two texts.
class _Introduction extends StatelessWidget {
  const _Introduction();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Figma: Title/28/SemiBold, and the word "room" in the italic style
        // and the cyan color.
        Text.rich(
          TextSpan(
            style: AppText.title28,
            children: [
              const TextSpan(text: 'Join the '),
              TextSpan(
                text: 'room',
                style: AppText.title28Italic.copyWith(
                  color: AppColors.actionPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Figma: Body/14/Regular — 22, soft color.
        Text(
          'Create an account to vote on tracks and build playlists with '
          'friends.',
          style: AppText.body14.copyWith(color: AppColors.textSoft),
        ),
      ],
    );
  }
}

/// The line "OR CONNECT WITH" and the Google and Facebook buttons.
///
/// Figma: the "Social sign in" frame: 20 pixels between the line and the
/// buttons, 12 pixels between the two buttons. The buttons do nothing yet
/// (mini phase 1.18).
class _SocialSignIn extends StatelessWidget {
  const _SocialSignIn();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const LabeledDivider(label: 'OR CONNECT WITH'),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: SocialButton(
                provider: SocialProvider.google,
                onPressed: () {},
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SocialButton(
                provider: SocialProvider.facebook,
                onPressed: () {},
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// "Already have an account? Log in", in the middle.
///
/// Figma: Body/12/Regular — 18 in the soft color, and "Log in" in the Medium
/// weight and the cyan color. The Log in page does not exist yet, so for now
/// it is only text. (It becomes a link when that page is built.)
class _LogInLine extends StatelessWidget {
  const _LogInLine();

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      textAlign: TextAlign.center,
      TextSpan(
        style: AppText.body12.copyWith(color: AppColors.textSoft),
        children: [
          const TextSpan(text: 'Already have an account? '),
          TextSpan(
            text: 'Log in',
            style: AppText.body12Medium.copyWith(color: AppColors.accentCyan),
          ),
        ],
      ),
    );
  }
}

/// "By continuing, you agree to our Terms and Privacy.", in the middle.
///
/// Figma: Body/12/Regular — 18. The words "Terms" and "Privacy." are in the
/// main text color. The plan has no Terms page, so they are not links.
class _TermsLine extends StatelessWidget {
  const _TermsLine();

  @override
  Widget build(BuildContext context) {
    final soft = AppText.body12.copyWith(color: AppColors.textSoft);
    final strong = AppText.body12.copyWith(color: AppColors.textPrimary);

    return Text.rich(
      textAlign: TextAlign.center,
      TextSpan(
        style: soft,
        children: [
          const TextSpan(text: 'By continuing, you agree to our '),
          TextSpan(text: 'Terms', style: strong),
          const TextSpan(text: ' and '),
          TextSpan(text: 'Privacy.', style: strong),
        ],
      ),
    );
  }
}

/// The same text, with a capital letter at the start. The backend writes some
/// messages in lower case ("user with this email already exists.").
String _capitalized(String text) {
  if (text.isEmpty) return text;
  return text[0].toUpperCase() + text.substring(1);
}
