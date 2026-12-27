import 'package:flutter/material.dart';

import 'design_tokens.dart';
import 'game_logic.dart';
import 'theme.dart';

class LetterTile extends StatelessWidget {
  final String letter;
  final LetterStatus status;
  final bool locked;
  final double size;
  final AppPalette palette;

  const LetterTile({
    super.key,
    required this.letter,
    required this.status,
    this.locked = false,
    required this.size,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final hasLetter = letter.isNotEmpty;
    Color bg = palette.correct;
    Color border = palette.correct;
    Color fg = palette.correctText;
    switch (status) {
      case LetterStatus.correct:
        bg = palette.correct;
        border = palette.correct;
        fg = palette.correctText;
        break;
      case LetterStatus.present:
        bg = palette.present;
        border = palette.present;
        fg = palette.presentText;
        break;
      case LetterStatus.absent:
        bg = palette.absent;
        border = palette.absent;
        fg = palette.absentText;
        break;
      case LetterStatus.unknown:
        bg = palette.tileEmpty;
        border = hasLetter ? palette.tileBorderFilled : palette.tileBorderEmpty;
        fg = palette.tileText;
        if (locked) {
          bg = palette.correct.withOpacity(0.14);
          border = palette.correct;
          fg = palette.title;
        }
        break;
    }
    final radius = BorderRadius.circular(AppRadii.md);
    final box = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: Border.all(
          color: border,
          width: hasLetter && status == LetterStatus.unknown ? 2 : 1.5,
        ),
        boxShadow: status == LetterStatus.unknown || locked ? AppShadows.tile : null,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasLetter)
            Center(
              child: Text(
                letter,
                style: TextStyle(
                  fontSize: size * 0.5,
                  fontWeight: FontWeight.w900,
                  color: fg,
                  height: 1.05,
                ),
              ),
            )
          else if (locked)
            Center(
              child: Icon(Icons.lock_rounded, size: size * 0.38, color: palette.correct),
            ),
          if (locked && hasLetter)
            Positioned(
              top: 3,
              left: 3,
              child: Icon(Icons.lock_rounded, size: size * 0.22, color: palette.correct),
            ),
        ],
      ),
    );
    if (status == LetterStatus.unknown) return box;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOut,
      builder: (context, t, _) {
        final scale = ((t - 0.5).abs() * 2).clamp(0.08, 1.0).toDouble();
        return Transform.scale(scaleY: scale, child: box);
      },
    );
  }
}

class KeyButton extends StatelessWidget {
  final AppPalette palette;
  final String? label;
  final IconData? icon;
  final LetterStatus status;
  final VoidCallback? onTap;
  final bool wide;
  final bool muted;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double height;

  const KeyButton({
    super.key,
    required this.palette,
    this.label,
    this.icon,
    this.status = LetterStatus.unknown,
    this.onTap,
    this.wide = false,
    this.muted = false,
    this.backgroundColor,
    this.foregroundColor,
    this.height = 48,
  });

  @override
  Widget build(BuildContext context) {
    Color bg = palette.keyBg;
    Color fg = palette.keyText;
    switch (status) {
      case LetterStatus.correct:
        bg = palette.correct;
        fg = palette.correctText;
        break;
      case LetterStatus.present:
        bg = palette.present;
        fg = palette.presentText;
        break;
      case LetterStatus.absent:
        bg = palette.keyAbsentBg;
        fg = palette.keyAbsentText;
        break;
      case LetterStatus.unknown:
        if (backgroundColor != null) {
          bg = backgroundColor!;
          fg = foregroundColor ?? palette.accentText;
        } else if (muted) {
          bg = palette.keyMutedBg;
          fg = palette.keyMutedText;
        } else if (wide) {
          bg = palette.accent;
          fg = palette.accentText;
        } else {
          bg = palette.keyBg;
          fg = palette.keyText;
        }
        break;
    }
    final radius = BorderRadius.circular(AppRadii.md);
    final showBorder = status == LetterStatus.unknown && backgroundColor == null;
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: status == LetterStatus.unknown ? AppShadows.key : null,
      ),
      child: Material(
        color: bg,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: showBorder ? Border.all(color: palette.cardBorder) : null,
            ),
            alignment: Alignment.center,
            child: icon != null
                ? Icon(icon, size: 20, color: fg)
                : Text(
                    label ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: wide ? 13.0 : 20,
                      fontWeight: FontWeight.w900,
                      color: fg,
                      height: 1.1,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
