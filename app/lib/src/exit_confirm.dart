import 'dart:async';

import 'package:flutter/material.dart';

import 'l10n.dart';

/// ديالوج تأكيد الخروج أثناء وجود سؤال شغال.
Future<bool> showExitConfirmDialog(BuildContext context, AppStrings strings) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(strings.exitConfirmTitle, textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(
            strings.exitConfirmStay,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(ctx).colorScheme.error,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text(
            strings.exitConfirmLeave,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// حارس زرار الرجوع: لما يكون [enabled] يفتح ديالوج التأكيد بدل الخروج.
class ExitGuard extends StatefulWidget {
  final bool enabled;
  final AppStrings strings;
  final Widget child;
  final VoidCallback? onConfirmedExit;

  const ExitGuard({
    super.key,
    required this.enabled,
    required this.strings,
    required this.child,
    this.onConfirmedExit,
  });

  @override
  State<ExitGuard> createState() => ExitGuardState();
}

class ExitGuardState extends State<ExitGuard> {
  bool _confirmed = false;

  /// يُستدعى من زر الرجوع في الهيدر أو من زر الرجوع في الأندرويد.
  Future<void> requestExit() async {
    if (!widget.enabled || _confirmed) {
      if (mounted) Navigator.of(context).maybePop();
      return;
    }
    final leave = await showExitConfirmDialog(context, widget.strings);
    if (!leave || !mounted) return;
    setState(() => _confirmed = true);
    if (widget.onConfirmedExit != null) {
      widget.onConfirmedExit!();
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final canPop = !widget.enabled || _confirmed;
    return PopScope<Object?>(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        unawaited(requestExit());
      },
      child: widget.child,
    );
  }
}
