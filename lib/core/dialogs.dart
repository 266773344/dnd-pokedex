import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';

/// Asks for text (one line unless [multiline]); null when cancelled. Empty input also counts
/// as cancelled unless [allowEmpty].
Future<String?> promptText(
  BuildContext context, {
  required String label,
  String initial = '',
  int? maxLength = 40,
  bool allowEmpty = false,
  bool digitsOnly = false,
  bool multiline = false,
}) => showDialog<String>(
  context: context,
  builder: (context) => _PromptDialog(
    label: label,
    initial: initial,
    maxLength: maxLength,
    allowEmpty: allowEmpty,
    digitsOnly: digitsOnly,
    multiline: multiline,
  ),
);

class _PromptDialog extends StatefulWidget {
  const _PromptDialog({
    required this.label,
    required this.initial,
    required this.maxLength,
    required this.allowEmpty,
    required this.digitsOnly,
    required this.multiline,
  });

  final String label;
  final String initial;
  final int? maxLength;
  final bool allowEmpty;
  final bool digitsOnly;
  final bool multiline;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final v = _controller.text.trim();
    Navigator.pop(context, v.isEmpty && !widget.allowEmpty ? null : v);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: widget.maxLength,
        minLines: 1,
        maxLines: widget.multiline ? 6 : 1,
        keyboardType: widget.digitsOnly
            ? TextInputType.number
            : widget.multiline
            ? TextInputType.multiline
            : null,
        inputFormatters: [
          if (widget.digitsOnly) FilteringTextInputFormatter.digitsOnly,
        ],
        textCapitalization: widget.multiline
            ? TextCapitalization.sentences
            : TextCapitalization.words,
        decoration: InputDecoration(labelText: widget.label),
        onSubmitted: widget.multiline ? null : (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l.save)),
      ],
    );
  }
}

Future<bool> confirmAction(
  BuildContext context,
  String message, {
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// Runs a write and shows a snackbar if it fails. Returns whether it worked.
Future<bool> runSaving(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).saveFailed('$e'))),
      );
    }
    return false;
  }
}
