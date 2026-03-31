import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/keyboard/keyboard_mode_provider.dart';
import 'package:electradesk/shared/widgets/virtual_keyboard_overlay.dart';

/// A TextField that shows the app's virtual keyboard when [useAppKeyboard] is true,
/// or the device keyboard when false.
class AppTextField extends ConsumerStatefulWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.decoration,
    this.keyboardType,
    this.obscureText = false,
    this.readOnly = false,
    this.enabled = true,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.inputFormatters,
    this.autofocus = false,
    this.textCapitalization = TextCapitalization.none,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.style,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final InputDecoration? decoration;
  final TextInputType? keyboardType;
  final bool obscureText;
  final bool readOnly;
  final bool enabled;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final void Function(String)? onSubmitted;
  final VoidCallback? onTap;
  final List<TextInputFormatter>? inputFormatters;
  final bool autofocus;
  final TextCapitalization textCapitalization;
  final bool autocorrect;
  final bool enableSuggestions;
  final TextStyle? style;

  @override
  ConsumerState<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends ConsumerState<AppTextField> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool _ownsController = false;
  bool _ownsFocusNode = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? (() {
      _ownsController = true;
      return TextEditingController();
    })();
    _focusNode = widget.focusNode ?? (() {
      _ownsFocusNode = true;
      return FocusNode();
    })();
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    if (_ownsFocusNode) _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final useAppKeyboard = ref.watch(keyboardModeProvider);

    if (useAppKeyboard) {
      return _VirtualKeyboardTextField(
        controller: _controller,
        focusNode: _focusNode,
        decoration: widget.decoration,
        obscureText: widget.obscureText,
        readOnly: widget.readOnly,
        enabled: widget.enabled,
        maxLines: widget.maxLines,
        minLines: widget.minLines,
        maxLength: widget.maxLength,
        validator: widget.validator,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        onTap: widget.onTap,
        inputFormatters: widget.inputFormatters,
        autofocus: widget.autofocus,
        autocorrect: widget.autocorrect,
        enableSuggestions: widget.enableSuggestions,
        style: widget.style,
      );
    }

    return TextFormField(
      controller: _controller,
      focusNode: _focusNode,
      decoration: widget.decoration,
      keyboardType: widget.keyboardType,
      obscureText: widget.obscureText,
      readOnly: widget.readOnly,
      enabled: widget.enabled,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      maxLength: widget.maxLength,
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      onTap: widget.onTap,
      inputFormatters: widget.inputFormatters,
      autofocus: widget.autofocus,
      textCapitalization: widget.textCapitalization,
      autocorrect: widget.autocorrect,
      enableSuggestions: widget.enableSuggestions,
      style: widget.style,
    );
  }
}

class _VirtualKeyboardTextField extends StatefulWidget {
  const _VirtualKeyboardTextField({
    required this.controller,
    required this.focusNode,
    this.decoration,
    this.obscureText = false,
    this.readOnly = false,
    this.enabled = true,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.inputFormatters,
    this.autofocus = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.style,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final InputDecoration? decoration;
  final bool obscureText;
  final bool readOnly;
  final bool enabled;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final void Function(String)? onSubmitted;
  final VoidCallback? onTap;
  final List<TextInputFormatter>? inputFormatters;
  final bool autofocus;
  final bool autocorrect;
  final bool enableSuggestions;
  final TextStyle? style;

  @override
  State<_VirtualKeyboardTextField> createState() =>
      _VirtualKeyboardTextFieldState();
}

class _VirtualKeyboardTextFieldState extends State<_VirtualKeyboardTextField> {
  OverlayEntry? _overlayEntry;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocusChange);
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.focusNode.requestFocus();
        if (widget.enabled && !widget.readOnly) {
          _showOverlay();
        }
      });
    }
  }

  void _onFocusChange() {
    if (widget.focusNode.hasFocus && widget.enabled && !widget.readOnly) {
      _showOverlay();
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusChange);
    _removeOverlay();
    super.dispose();
  }

  void _showOverlay() {
    if (_overlayEntry != null) return;
    _overlayEntry = VirtualKeyboardOverlay.show(
      context: context,
      controller: widget.controller,
      obscureText: widget.obscureText,
      focusNode: widget.focusNode,
      onHide: _removeOverlay,
      onSubmitted: widget.onSubmitted != null
          ? () => widget.onSubmitted!(widget.controller.text)
          : null,
    );
    Overlay.of(context).insert(_overlayEntry!);
  }

  void _removeOverlay() {
    final entry = _overlayEntry;
    _overlayEntry = null;
    entry?.remove();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        widget.onTap?.call();
        if (widget.enabled && !widget.readOnly) {
          widget.focusNode.requestFocus();
          _showOverlay();
        }
      },
      child: AbsorbPointer(
        absorbing: false,
        child: TextFormField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          decoration: widget.decoration,
          obscureText: widget.obscureText,
          readOnly: true,
          enabled: widget.enabled,
          maxLines: widget.maxLines,
          minLines: widget.minLines,
          maxLength: widget.maxLength,
          validator: widget.validator,
          onChanged: widget.onChanged,
          onTap: () {
            widget.onTap?.call();
            _showOverlay();
          },
          inputFormatters: widget.inputFormatters,
          autofocus: widget.autofocus,
          autocorrect: widget.autocorrect,
          enableSuggestions: widget.enableSuggestions,
          showCursor: true,
          style: widget.style,
        ),
      ),
    );
  }
}
