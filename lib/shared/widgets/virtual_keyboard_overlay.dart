import 'package:flutter/material.dart';
import 'package:electradesk/shared/widgets/virtual_keyboard.dart';

class VirtualKeyboardOverlay {
  static OverlayEntry show({
    required BuildContext context,
    required TextEditingController controller,
    required FocusNode focusNode,
    bool obscureText = false,
    VoidCallback? onHide,
  }) {
    OverlayEntry? entryRef;

    void remove() {
      entryRef?.remove();
      onHide?.call();
    }

    final entry = OverlayEntry(
      builder: (ctx) => _VirtualKeyboardOverlayWidget(
        controller: controller,
        focusNode: focusNode,
        obscureText: obscureText,
        onHide: remove,
      ),
    );
    entryRef = entry;
    return entry;
  }
}

class _VirtualKeyboardOverlayWidget extends StatefulWidget {
  const _VirtualKeyboardOverlayWidget({
    required this.controller,
    required this.focusNode,
    required this.obscureText,
    required this.onHide,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool obscureText;
  final VoidCallback onHide;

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
    final baseOffset = sel.baseOffset;
    final extOffset = sel.extentOffset;
    final start = baseOffset < extOffset ? baseOffset : extOffset;
    final end = baseOffset > extOffset ? baseOffset : extOffset;

    final newText = ctrl.text.replaceRange(start, end, text);
    ctrl.text = newText;
    ctrl.selection = TextSelection.collapsed(offset: start + text.length);
  }

  void _backspace() {
    final ctrl = widget.controller;
    final sel = ctrl.selection;
    final baseOffset = sel.baseOffset;
    final extOffset = sel.extentOffset;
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

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: GestureDetector(
        onTap: _dismiss,
        behavior: HitTestBehavior.opaque,
        child: Container(
          color: Colors.black38,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () {},
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Material(
                    color: Colors.transparent,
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
                          maxHeight: MediaQuery.of(context).size.height * 0.4,
                          onKey: _insertText,
                          onBackspace: _backspace,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
