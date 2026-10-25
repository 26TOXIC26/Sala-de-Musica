import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// A box to type in: a label above it, a message below it, and on the right
/// either an eye (for a password) or a small text action (like *Paste*).
///
/// Figma: the component "Text field" (the single-line variants).
///
/// ```dart
/// AppTextField(
///   label: 'Email',
///   hintText: 'maya@studio.cc',
///   keyboardType: TextInputType.emailAddress,
///   errorText: emailProblem, // null when there is no problem
///   onChanged: (text) { ... },
/// )
/// AppTextField(label: 'Password', isPassword: true, helperText: 'At least 8 characters')
/// AppTextField(
///   label: 'Verification code',
///   actionLabel: 'Paste',
///   onActionPressed: _paste,
/// )
/// ```
///
/// What you see, from the top:
///
/// - the [label] (small, above the box),
/// - the box: 48 pixels high, round corners, the text 16 pixels from the left.
///   A 1.5 pixel line appears inside the edge: cyan when the box has the focus,
///   in the error color when there is an [errorText],
/// - a message below: the [errorText] (error color), or else the [helperText].
///
/// A search box can have a small **x** on the right ([clearable]): it shows while
/// there is some text, and a tap on it empties the box.
///
/// Figma has no *disabled* look. Ours: `enabled: false` makes the whole field
/// 40% (like the buttons).
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hintText,
    this.helperText,
    this.errorText,
    this.hasError = false,
    this.isPassword = false,
    this.actionLabel,
    this.onActionPressed,
    this.autofocus = false,
    this.enabled = true,
    this.isLocked = false,
    this.leadingIconAsset,
    this.trailingIconAsset,
    this.dense = false,
    this.clearable = false,
    this.minLines = 1,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
    this.textInputAction,
    this.autocorrect = true,
    this.onChanged,
    this.onSubmitted,
    this.statesController,
  }) : assert(
         actionLabel == null || onActionPressed != null,
         'An action needs onActionPressed.',
       ),
       assert(
         !clearable || controller != null,
         'A clearable field needs a controller: the x empties it.',
       );

  /// Holds the text. Give one when you need to read or change the text from
  /// the code. Without one, the field keeps its own text.
  final TextEditingController? controller;

  /// Tells if the field has the focus (the cursor is in it). Give one to move
  /// the focus from the code.
  final FocusNode? focusNode;

  /// The small text above the box (for example `Email`). Also what a screen
  /// reader says for the field.
  final String? label;

  /// The grey text inside the box while it is empty.
  final String? hintText;

  /// A quiet message below the box (for example `At least 8 characters`).
  final String? helperText;

  /// The problem, below the box. `null` means no problem. When it is not
  /// `null` the box also gets a line in the error color, and this text
  /// replaces the [helperText].
  final String? errorText;

  /// `true`: the box has the error line even when there is no message under
  /// it. (The page of Figma for a wrong password draws only the line on the 2
  /// fields: the banner above says what is wrong.) An [errorText] makes the line
  /// too, so this is only for a field that has a problem but no message.
  final bool hasError;

  /// A password: the text is hidden, and an eye on the right shows or hides it.
  final bool isPassword;

  /// A small cyan action inside the box, on the right (for example `Paste`).
  /// It needs [onActionPressed]. A password field shows its eye and not this.
  final String? actionLabel;

  /// What happens when the user taps the action.
  final VoidCallback? onActionPressed;

  /// `true`: the cursor is in the field as soon as the page opens (so the
  /// cyan focus line shows at once).
  final bool autofocus;

  /// `false`: the field is pale (40%) and cannot be used.
  final bool enabled;

  /// `true`: the text shows but cannot be changed (the email of the Edit profile
  /// page), and a small lock sits on the right. Unlike [enabled] `false` the
  /// field looks normal: it is a fact, not a field that is off.
  final bool isLocked;

  /// An SVG file of `assets/icons` shown inside the box, before the text: the
  /// magnifier of a search box (Figma: the variant *Search friends*, 18 pixels, 16
  /// from the edge, 10 before the text). Only a field of one line has it.
  final String? leadingIconAsset;

  /// An SVG file of `assets/icons` shown inside the box, on the right, after the
  /// text: the small pencil of the title of *Create Room* (Figma: 13.5 pixels, 14
  /// from the edge, 15 from the top, 12.5 from the text, so the text ends 40 from the
  /// edge). It only decorates: it does not take taps. Only a field of one line has
  /// it, and an eye, an action, a lock or an x (which are things to tap) win over
  /// it.
  final String? trailingIconAsset;

  /// `true`: the denser look of the form of *Create Room*. The [label] has a line of
  /// 16 (not 18), a tracking of 0.24 and 2 pixels more on the left; a text area has
  /// 14 pixels around its text (not 16, 12, 14, 12) and no minimum height (it is as
  /// high as its [minLines] lines of text, and grows up to [maxLines]).
  final bool dense;

  /// `true`: a small x (Figma: 16 pixels, 16 from the edge) shows on the right
  /// while the box has some text. A tap on it empties the box, calls [onChanged]
  /// with an empty text, and keeps the cursor in the box. It needs a [controller].
  final bool clearable;

  /// The number of lines that a **text area** shows at least, and at most (it
  /// grows with the text up to [maxLines], then scrolls). With the default 1 and
  /// 1 the field is the usual one line of 48 pixels. With more, the box is at
  /// least 94 pixels high and the text starts at its top (Figma: the variant
  /// *Public bio*).
  final int minLines;
  final int maxLines;

  /// The most characters that the user can type. `null` means: no limit. The
  /// field shows no counter itself: a page that wants one writes it.
  final int? maxLength;

  /// The kind of keyboard (email, web address, number...).
  final TextInputType? keyboardType;

  /// The key at the bottom right of the keyboard (next, done, search...).
  final TextInputAction? textInputAction;

  /// `false` turns off the spelling help (right for an email, an address, a
  /// code). A password never has it.
  final bool autocorrect;

  /// Called at each change of the text.
  final ValueChanged<String>? onChanged;

  /// Called when the user ends the text with the keyboard (the *done* key or
  /// Enter).
  final ValueChanged<String>? onSubmitted;

  /// Flutter's own list of the states of a widget (focused, disabled...). Only
  /// the style guide gives one, to show the *focused* look without a cursor.
  final WidgetStatesController? statesController;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late FocusNode _focusNode;
  late WidgetStatesController _states;

  /// We made them ourselves, so we must throw them away ourselves.
  late bool _ownsFocusNode;
  late bool _ownsStates;

  /// A password: is the text hidden right now? It starts hidden.
  bool _hidden = true;

  @override
  void initState() {
    super.initState();
    _ownsFocusNode = widget.focusNode == null;
    _focusNode = widget.focusNode ?? FocusNode();
    _ownsStates = widget.statesController == null;
    _states = widget.statesController ?? WidgetStatesController();

    _focusNode.addListener(_onFocusChanged);
    _states.update(WidgetState.disabled, !widget.enabled);
    widget.controller?.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.controller != oldWidget.controller) {
      oldWidget.controller?.removeListener(_onTextChanged);
      widget.controller?.addListener(_onTextChanged);
    }
    if (widget.focusNode != oldWidget.focusNode) {
      _focusNode.removeListener(_onFocusChanged);
      if (_ownsFocusNode) _focusNode.dispose();
      _ownsFocusNode = widget.focusNode == null;
      _focusNode = widget.focusNode ?? FocusNode();
      _focusNode.addListener(_onFocusChanged);
    }
    if (widget.statesController != oldWidget.statesController) {
      if (_ownsStates) _states.dispose();
      _ownsStates = widget.statesController == null;
      _states = widget.statesController ?? WidgetStatesController();
    }
    _states.update(WidgetState.disabled, !widget.enabled);
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChanged);
    if (_ownsFocusNode) _focusNode.dispose();
    if (_ownsStates) _states.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    _states.update(WidgetState.focused, _focusNode.hasFocus);
  }

  /// The x shows and hides with the text: only a clearable field has to redraw.
  void _onTextChanged() {
    if (widget.clearable) setState(() {});
  }

  void _clear() {
    widget.controller!.clear();
    widget.onChanged?.call('');
    _focusNode.requestFocus();
  }

  void _toggleHidden() {
    setState(() => _hidden = !_hidden);
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.hasError || widget.errorText != null;
    final message = widget.errorText ?? widget.helperText;

    return Opacity(
      opacity: widget.enabled ? 1 : 0.4,
      child: Column(
        // Only as high as the label, the box and the message need.
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.label != null) ...[
            // Figma: Body/12/Medium — 18, in the soft text color. The dense look
            // (Create Room): a line of 16, a tracking of 0.24, 2 pixels in.
            Padding(
              padding: EdgeInsets.only(left: widget.dense ? 2 : 0),
              child: Text(
                widget.label!,
                style: AppText.body12Medium.copyWith(
                  color: AppColors.textSoft,
                  height: widget.dense ? 16 / 12 : null,
                  letterSpacing: widget.dense ? 0.24 : null,
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
          // The box is redrawn when the focus changes.
          ValueListenableBuilder<Set<WidgetState>>(
            valueListenable: _states,
            builder: (context, states, child) {
              return _buildBox(
                focused: states.contains(WidgetState.focused),
                hasError: hasError,
              );
            },
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            // Figma: Body/12/Regular — 18.
            Text(
              message,
              style: AppText.body12.copyWith(
                color: hasError ? AppColors.textError : AppColors.textSoft,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// The box: fill, round corners, the line, and the text (with the eye).
  Widget _buildBox({required bool focused, required bool hasError}) {
    // The line: the error color wins over the cyan of the focus.
    final line = hasError
        ? AppColors.textError
        : (focused ? AppColors.actionPrimary : null);

    return TextFieldTapRegion(
      // The whole box counts as "inside the field": a tap on the eye or on the
      // empty space around the text does not take the focus away.
      child: MouseRegion(
        cursor: SystemMouseCursors.text,
        child: GestureDetector(
          // A tap anywhere on the box (not only on the text) puts the cursor in.
          // A screen reader does not need to know about this tap: it has the
          // text field itself.
          excludeFromSemantics: true,
          behavior: HitTestBehavior.translucent,
          onTap: widget.enabled ? _focusNode.requestFocus : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfaceTextField,
              borderRadius: BorderRadius.circular(12),
              border: line == null
                  ? null
                  : Border.all(
                      color: line,
                      width: 1.5,
                      // Inside the edge: the line does not move the text.
                      strokeAlign: BorderSide.strokeAlignInside,
                    ),
            ),
            child: widget.maxLines == 1 ? _buildOneLine() : _buildTextArea(),
          ),
        ),
      ),
    );
  }

  /// The usual box: one line, 48 pixels high, with the text, and then the eye,
  /// the action, the lock, or only the space.
  Widget _buildOneLine() {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          const SizedBox(width: 16),
          if (widget.leadingIconAsset != null) ...[
            SvgPicture.asset(
              widget.leadingIconAsset!,
              width: 18,
              height: 18,
              colorFilter: const ColorFilter.mode(
                AppColors.textSoft,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(child: _buildTextField()),
          if (widget.isPassword)
            _buildEye()
          else if (widget.actionLabel != null)
            _buildAction()
          else if (widget.isLocked)
            // Figma: 8 pixels from the text, a lock of 16, 14 to the edge.
            Padding(
              padding: const EdgeInsets.only(left: 8, right: 14),
              child: SvgPicture.asset(
                'assets/icons/lock_keyhole_16.svg',
                colorFilter: const ColorFilter.mode(
                  AppColors.textSoft,
                  BlendMode.srcIn,
                ),
              ),
            )
          else if (widget.clearable && widget.controller!.text.isNotEmpty)
            _buildClear()
          else if (widget.trailingIconAsset != null)
            // Figma: 12.5 pixels from the text, an icon of 13.5, 14 to the edge, 15
            // from the top of the box (so a little over the middle, not in it).
            Padding(
              padding: const EdgeInsets.only(left: 12.5, right: 14),
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.only(top: 15),
                  child: ExcludeSemantics(
                    child: SvgPicture.asset(
                      widget.trailingIconAsset!,
                      width: 13.5,
                      height: 13.5,
                      colorFilter: const ColorFilter.mode(
                        AppColors.textSoft,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
              ),
            )
          else
            // Figma: 14 pixels on the right of the text.
            const SizedBox(width: 14),
        ],
      ),
    );
  }

  /// The box of a text area (Figma: the variant *Public bio*): at least 94
  /// pixels high, 12 above and under the text, 16 on the left and 14 on the
  /// right. The text starts at the top and the box grows with it.
  Widget _buildTextArea() {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: widget.dense ? 0 : 94),
      child: Padding(
        padding: widget.dense
            ? const EdgeInsets.all(14)
            : const EdgeInsets.fromLTRB(16, 12, 14, 12),
        child: _buildTextField(),
      ),
    );
  }

  /// The text itself, in the box.
  Widget _buildTextField() {
    final isTextArea = widget.maxLines != 1;
    return Semantics(
      // What a screen reader says for the field.
      label: widget.label,
      child: TextField(
        controller: widget.controller,
        focusNode: _focusNode,
        autofocus: widget.autofocus,
        enabled: widget.enabled,
        readOnly: widget.isLocked,
        obscureText: widget.isPassword && _hidden,
        keyboardType: isTextArea
            ? TextInputType.multiline
            : widget.keyboardType,
        textInputAction: isTextArea
            ? TextInputAction.newline
            : widget.textInputAction,
        minLines: isTextArea ? widget.minLines : 1,
        maxLines: widget.maxLines,
        maxLength: widget.maxLength,
        // The default counter (3 / 300) would show under the text: a page that
        // wants a counter writes its own.
        buildCounter: (
          context, {
          required currentLength,
          required isFocused,
          required maxLength,
        }) => null,
        // A password never gets spelling help.
        autocorrect: widget.autocorrect && !widget.isPassword,
        enableSuggestions: widget.autocorrect && !widget.isPassword,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        // Figma: Body/14/Regular — 22. The typed text is the main text color,
        // the hint is the soft one.
        style: AppText.body14,
        cursorColor: AppColors.actionPrimary,
        // "Collapsed": no padding and no line of its own. The box above makes
        // the look, so the numbers are Figma's.
        decoration: InputDecoration.collapsed(
          hintText: widget.hintText,
          hintStyle: AppText.body14.copyWith(color: AppColors.textSoft),
        ),
      ),
    );
  }

  /// The small action of the box (for example *Paste*): 8 pixels from the text,
  /// the label (Body/12/Medium in cyan), and 14 pixels to the edge. All of it
  /// is the button, 48 pixels high, so it is easy to tap.
  Widget _buildAction() {
    final onPressed = widget.enabled ? widget.onActionPressed : null;

    return Semantics(
      // Its own button for a screen reader, like the eye.
      container: true,
      button: true,
      enabled: widget.enabled,
      label: widget.actionLabel,
      onTap: onPressed,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: onPressed == null
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
        child: GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: SizedBox(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.only(left: 8, right: 14),
              child: Center(
                child: Text(
                  widget.actionLabel!,
                  // Figma: Body/12/Medium with an "Auto" line (15 for a text
                  // of 12).
                  style: AppText.body12Medium.copyWith(
                    color: AppColors.accentCyan,
                    height: 15 / 12,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The x of a clearable field: 8 pixels from the text, the icon of 16 pixels,
  /// and 16 pixels to the edge. All of it is the button (40 x 48 pixels).
  Widget _buildClear() {
    final onPressed = widget.enabled ? _clear : null;
    return Semantics(
      container: true,
      button: true,
      enabled: widget.enabled,
      label: 'Clear',
      onTap: onPressed,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: SizedBox(
            width: 40,
            height: 48,
            child: Padding(
              padding: const EdgeInsets.only(left: 8, right: 16),
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/x_16.svg',
                  colorFilter: const ColorFilter.mode(
                    AppColors.textSoft,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The eye of a password field: 8 pixels from the text, the icon of 18 pixels,
  /// and 14 pixels to the edge. All of it is the button (40 x 48 pixels), so it
  /// is easy to tap.
  Widget _buildEye() {
    return Semantics(
      // Its own button for a screen reader, with its own name and action.
      container: true,
      button: true,
      enabled: widget.enabled,
      label: _hidden ? 'Show password' : 'Hide password',
      onTap: widget.enabled ? _toggleHidden : null,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? _toggleHidden : null,
          child: SizedBox(
            width: 40,
            height: 48,
            child: Padding(
              padding: const EdgeInsets.only(left: 8, right: 14),
              child: Center(
                child: SvgPicture.asset(
                  // The open eye says "show"; the crossed eye says "hide".
                  _hidden ? 'assets/icons/eye.svg' : 'assets/icons/eye_off.svg',
                  colorFilter: const ColorFilter.mode(
                    AppColors.textSoft,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
