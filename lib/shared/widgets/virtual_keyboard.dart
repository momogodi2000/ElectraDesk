import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A styled, responsive, animated virtual keyboard for text input.
/// Emits key events via [onKey] callback.
class VirtualKeyboard extends StatefulWidget {
  const VirtualKeyboard({
    super.key,
    required this.onKey,
    this.onBackspace,
    this.onEnter,
    this.obscureText = false,
    this.enableCapsLock = true,
    this.maxHeight,
  });

  final void Function(String key) onKey;
  final VoidCallback? onBackspace;
  final VoidCallback? onEnter;
  final bool obscureText;
  final bool enableCapsLock;
  final double? maxHeight;

  @override
  State<VirtualKeyboard> createState() => _VirtualKeyboardState();
}

class _VirtualKeyboardState extends State<VirtualKeyboard>
    with SingleTickerProviderStateMixin {
  static const _lettersLower = [
    ['q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p'],
    ['a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l'],
    ['z', 'x', 'c', 'v', 'b', 'n', 'm'],
  ];
  static const _lettersUpper = [
    ['Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P'],
    ['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L'],
    ['Z', 'X', 'C', 'V', 'B', 'N', 'M'],
  ];
  static const _numbers = [
    ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'],
    ['@', '#', '\$', '%', '&', '*', '(', ')', '-', '+'],
    ['.', ',', '?', '!', '\'', '"', ':', ';', '/', ' '],
  ];

  bool _shift = false;
  bool _showNumbers = false;
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  List<List<String>> get _currentLayout {
    if (_showNumbers) return _numbers;
    return _shift ? _lettersUpper : _lettersLower;
  }

  void _onKeyTap(String key) {
    HapticFeedback.lightImpact();
    widget.onKey(key);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final layout = _currentLayout;

    return Container(
      constraints: widget.maxHeight != null
          ? BoxConstraints(maxHeight: widget.maxHeight!)
          : null,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.98),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildRow(layout[0], theme),
              const SizedBox(height: 6),
              _buildRow(layout[1], theme),
              const SizedBox(height: 6),
              if (layout.length > 2) ...[
                _buildRow(layout[2], theme),
                const SizedBox(height: 6),
              ],
              _buildActionRow(theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(List<String> keys, ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: keys.map((key) => _KeyButton(
        label: key,
        onTap: () => _onKeyTap(key),
        theme: theme,
      )).toList(),
    );
  }

  Widget _buildActionRow(ThemeData theme) {
    return Row(
      children: [
        _SpecialKey(
          icon: Icons.keyboard,
          label: _showNumbers ? 'ABC' : '123',
          onTap: () {
            HapticFeedback.lightImpact();
            setState(() => _showNumbers = !_showNumbers);
          },
          theme: theme,
        ),
        const SizedBox(width: 6),
        if (widget.enableCapsLock && !_showNumbers)
          _SpecialKey(
            icon: Icons.arrow_upward,
            label: 'Maj',
            highlighted: _shift,
            onTap: () {
              HapticFeedback.lightImpact();
              setState(() => _shift = !_shift);
            },
            theme: theme,
          )
        else
          const SizedBox(width: 48),
        const SizedBox(width: 6),
        _KeyButton(
          label: ' ',
          onTap: () => _onKeyTap(' '),
          theme: theme,
          flex: 3,
        ),
        const SizedBox(width: 6),
        _SpecialKey(
          icon: Icons.keyboard_return,
          label: 'Entrée',
          onTap: () {
            HapticFeedback.lightImpact();
            widget.onEnter?.call();
          },
          theme: theme,
        ),
        const SizedBox(width: 6),
        _SpecialKey(
          icon: Icons.backspace_outlined,
          onTap: () {
            HapticFeedback.lightImpact();
            widget.onBackspace?.call();
          },
          theme: theme,
        ),
      ],
    );
  }
}

class _KeyButton extends StatefulWidget {
  const _KeyButton({
    required this.label,
    required this.onTap,
    required this.theme,
    this.flex = 1,
  });

  final String label;
  final VoidCallback onTap;
  final ThemeData theme;
  final int flex;

  @override
  State<_KeyButton> createState() => _KeyButtonState();
}

class _KeyButtonState extends State<_KeyButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
    );
    _scale = Tween<double>(begin: 1, end: 0.92).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = widget.theme.colorScheme;
    return Expanded(
      flex: widget.flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: GestureDetector(
          onTapDown: (_) => _controller.forward(),
          onTapUp: (_) => _controller.reverse(),
          onTapCancel: () => _controller.reverse(),
          onTap: widget.onTap,
          child: AnimatedBuilder(
            animation: _scale,
            builder: (context, child) => Transform.scale(
              scale: _scale.value,
              child: child,
            ),
            child: Container(
              height: 48,
              margin: const EdgeInsets.symmetric(vertical: 2),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.shadow.withValues(alpha: 0.12),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                widget.label,
                style: widget.theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpecialKey extends StatefulWidget {
  const _SpecialKey({
    required this.icon,
    required this.onTap,
    required this.theme,
    this.label,
    this.highlighted = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final ThemeData theme;
  final String? label;
  final bool highlighted;

  @override
  State<_SpecialKey> createState() => _SpecialKeyState();
}

class _SpecialKeyState extends State<_SpecialKey>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
    );
    _scale = Tween<double>(begin: 1, end: 0.92).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = widget.theme.colorScheme;
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) => _controller.reverse(),
      onTapCancel: () => _controller.reverse(),
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _scale,
        builder: (context, child) => Transform.scale(
          scale: _scale.value,
          child: child,
        ),
        child: Container(
          width: 48,
          height: 48,
          margin: const EdgeInsets.symmetric(vertical: 2),
          decoration: BoxDecoration(
            color: widget.highlighted
                ? colorScheme.primaryContainer
                : colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: colorScheme.shadow.withValues(alpha: 0.12),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: widget.label != null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      widget.icon,
                      size: 20,
                      color: widget.highlighted
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurface,
                    ),
                    Text(
                      widget.label!,
                      style: TextStyle(
                        fontSize: 10,
                        color: widget.highlighted
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurface,
                      ),
                    ),
                  ],
                )
              : Icon(
                  widget.icon,
                  size: 22,
                  color: colorScheme.onSurface,
                ),
        ),
      ),
    );
  }
}
