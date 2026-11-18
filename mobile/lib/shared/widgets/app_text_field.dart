import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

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

  final TextEditingController? controller;

  final FocusNode? focusNode;

  final String? label;

  final String? hintText;

  final String? helperText;

  final String? errorText;

  final bool hasError;

  final bool isPassword;

  final String? actionLabel;

  final VoidCallback? onActionPressed;

  final bool autofocus;

  final bool enabled;

  final bool isLocked;

  final String? leadingIconAsset;

  final String? trailingIconAsset;

  final bool dense;

  final bool clearable;

  final int minLines;
  final int maxLines;

  final int? maxLength;

  final TextInputType? keyboardType;

  final TextInputAction? textInputAction;

  final bool autocorrect;

  final ValueChanged<String>? onChanged;

  final ValueChanged<String>? onSubmitted;

  final WidgetStatesController? statesController;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late FocusNode _focusNode;
  late WidgetStatesController _states;

  late bool _ownsFocusNode;
  late bool _ownsStates;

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
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.label != null) ...[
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

  Widget _buildBox({required bool focused, required bool hasError}) {
    final line = hasError
        ? AppColors.textError
        : (focused ? AppColors.actionPrimary : null);

    return TextFieldTapRegion(
      child: MouseRegion(
        cursor: SystemMouseCursors.text,
        child: GestureDetector(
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
                      strokeAlign: BorderSide.strokeAlignInside,
                    ),
            ),
            child: widget.maxLines == 1 ? _buildOneLine() : _buildTextArea(),
          ),
        ),
      ),
    );
  }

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
            const SizedBox(width: 14),
        ],
      ),
    );
  }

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

  Widget _buildTextField() {
    final isTextArea = widget.maxLines != 1;
    return Semantics(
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
        buildCounter: (
          context, {
          required currentLength,
          required isFocused,
          required maxLength,
        }) => null,
        autocorrect: widget.autocorrect && !widget.isPassword,
        enableSuggestions: widget.autocorrect && !widget.isPassword,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        style: AppText.body14,
        cursorColor: AppColors.actionPrimary,
        decoration: InputDecoration.collapsed(
          hintText: widget.hintText,
          hintStyle: AppText.body14.copyWith(color: AppColors.textSoft),
        ),
      ),
    );
  }

  Widget _buildAction() {
    final onPressed = widget.enabled ? widget.onActionPressed : null;

    return Semantics(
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

  Widget _buildEye() {
    return Semantics(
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
