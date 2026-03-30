import 'package:flutter/material.dart';
import 'package:electradesk/shared/widgets/virtual_keyboard.dart';

class VirtualKeyboardOverlay {
  static OverlayEntry? _activeOverlay;
  static VoidCallback? _activeOnHide;

  static OverlayEntry show({
    required BuildContext context,
    required TextEditingController controller,
    required FocusNode focusNode,
    bool obscureText = false,
    VoidCallback? onHide,
    VoidCallback? onSubmitted,
  }) {
    // Notify previous overlay's owner - _removeOverlay will remove it (single remove)
    _activeOnHide?.call();
    _activeOnHide = null;
    _activeOverlay = null;

    OverlayEntry? entryRef;

    void remove() {
      if (entryRef != null && entryRef == _activeOverlay) {
        _activeOverlay = null;
        _activeOnHide = null;
      }
      entryRef = null;
      onHide?.call();
    }

    final entry = OverlayEntry(
      builder: (ctx) => _VirtualKeyboardOverlayWidget(
        controller: controller,
        focusNode: focusNode,
        obscureText: obscureText,
        onHide: remove,
        onSubmitted: onSubmitted,
      ),
    );
    entryRef = entry;
    _activeOverlay = entry;
    _activeOnHide = onHide;
    return entry;
  }
}

class _VirtualKeyboardOverlayWidget extends StatefulWidget {
  const _VirtualKeyboardOverlayWidget({
    required this.controller,
    required this.focusNode,
    required this.obscureText,
    required this.onHide,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool obscureText;
  final VoidCallback onHide;
  final VoidCallback? onSubmitted;

  @override
  State<_VirtualKeyboardOverlayWidget> createState() =>
      _VirtualKeyboardOverlayWidgetState();
}

class _VirtualKeyboardOverlayWidgetState
    extends State<_VirtualKeyboardOverlayWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));
    _slideController.forward();
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  void _insertText(String text) {
    final ctrl = widget.controller;
    final sel = ctrl.selection;
    final baseOffset = sel.baseOffset.clamp(0, ctrl.text.length);
    final extOffset = sel.extentOffset.clamp(0, ctrl.text.length);
    final start = baseOffset < extOffset ? baseOffset : extOffset;
    final end = baseOffset > extOffset ? baseOffset : extOffset;

    final newText = ctrl.text.replaceRange(start, end, text);
    ctrl.text = newText;
    final newOffset = (start + text.length).clamp(0, ctrl.text.length);
    ctrl.selection = TextSelection.collapsed(offset: newOffset);
  }

  void _backspace() {
    final ctrl = widget.controller;
    final sel = ctrl.selection;
    final baseOffset = sel.baseOffset.clamp(0, ctrl.text.length);
    final extOffset = sel.extentOffset.clamp(0, ctrl.text.length);
    final start = baseOffset < extOffset ? baseOffset : extOffset;
    final end = baseOffset > extOffset ? baseOffset : extOffset;

    if (end > start) {
      final newText = ctrl.text.replaceRange(start, end, '');
      ctrl.text = newText;
      ctrl.selection = TextSelection.collapsed(offset: start);
    } else if (start > 0) {
      final newText = ctrl.text.replaceRange(start - 1, start, '');
      ctrl.text = newText;
      ctrl.selection = TextSelection.collapsed(offset: start - 1);
    }
  }

  Future<void> _dismiss() async {
    await _slideController.reverse();
    widget.focusNode.unfocus();
    widget.onHide();
  }

  void _handleEnter() {
    if (widget.onSubmitted != null) {
      widget.onSubmitted!();
    } else {
      widget.focusNode.nextFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.of(context).size.height * 0.45;
    return Positioned.fill(
      child: Column(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {},
              behavior: HitTestBehavior.opaque,
              child: Container(color: Colors.black38),
            ),
          ),
          SlideTransition(
            position: _slideAnimation,
            child: Material(
              color: Colors.transparent,
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.keyboard_hide),
                          onPressed: _dismiss,
                          tooltip: 'Fermer le clavier',
                        ),
                      ],
                    ),
                    VirtualKeyboard(
                      obscureText: widget.obscureText,
                      maxHeight: keyboardHeight,
                      onKey: _insertText,
                      onBackspace: _backspace,
                      onEnter: _handleEnter,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
