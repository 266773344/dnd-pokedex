import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../data/repositories/campaign_repository.dart';
import '../../data/models/trainer_icon.dart';
import '../../l10n/gen/app_localizations.dart';
import 'qr_scan_screen.dart';

enum _Mode { join, create, recover }

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  var _icon = TrainerIcon.pokeball;
  final _code = TextEditingController();
  final _campaignName = TextEditingController();
  var _mode = _Mode.join;
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _campaignName.dispose();
    super.dispose();
  }

  /// Fills in the join code from the DM's QR code, and joins right away
  /// when the name is already there.
  Future<void> _scan() async {
    final code = await Navigator.of(context)
        .push<String>(MaterialPageRoute(builder: (_) => const QrScanScreen()));
    if (code == null || !mounted) return;
    setState(() => _code.text = code);
    if (_name.text.trim().isNotEmpty) await _submit();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    final repo = ref.read(campaignRepositoryProvider);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      switch (_mode) {
        case _Mode.join:
          final cid = await repo.join(
            joinCode: _code.text,
            displayName: _name.text,
            icon: _icon,
          );
          await ref.read(currentCampaignIdProvider.notifier).set(cid);
        case _Mode.create:
          final creds = await repo.create(
            name: _campaignName.text,
            displayName: _name.text,
          );
          if (mounted) {
            await showRecoveryCodeDialog(context, creds.recoveryCode);
          }
          await ref
              .read(currentCampaignIdProvider.notifier)
              .set(creds.campaignId);
        case _Mode.recover:
          final creds = await repo.recover(
            recoveryCode: _code.text,
            displayName: _name.text,
          );
          if (mounted) {
            await showRecoveryCodeDialog(context, creds.recoveryCode);
          }
          await ref
              .read(currentCampaignIdProvider.notifier)
              .set(creds.campaignId);
      }
    } on CampaignException catch (e) {
      setState(
        () => _error = e.code == 'invalid-join-code'
            ? l.errorJoinCode
            : l.errorRecoveryCode,
      );
    } on FirebaseException catch (e) {
      setState(
        () => _error =
            e.code == 'unavailable' || e.code == 'network-request-failed'
            ? l.errorOffline
            : l.errorGeneric(e.message ?? e.code),
      );
    } catch (e) {
      setState(() => _error = l.errorGeneric('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.catching_pokemon,
                      size: 72,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l.welcomeTitle,
                      style: text.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(l.welcomeText, textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    SegmentedButton<_Mode>(
                      segments: [
                        ButtonSegment(
                          value: _Mode.join,
                          icon: const Icon(Icons.group_add_outlined),
                          label: Text(l.modeJoin),
                        ),
                        ButtonSegment(
                          value: _Mode.create,
                          icon: const Icon(Icons.shield_outlined),
                          label: Text(l.modeCreate),
                        ),
                      ],
                      selected: {_mode == _Mode.recover ? _Mode.create : _mode},
                      onSelectionChanged: (s) => setState(() {
                        _mode = s.first;
                        _error = null;
                      }),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      maxLength: 40,
                      decoration: InputDecoration(
                        labelText: _mode == _Mode.join
                            ? l.yourCharacterName
                            : l.yourDmName,
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? l.required : null,
                    ),
                    const SizedBox(height: 8),
                    if (_mode == _Mode.join) ...[
                      Text(
                        l.pickTrainerIcon,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final t in TrainerIcon.values)
                            IconButton(
                              tooltip: t.name,
                              isSelected: _icon == t,
                              style: IconButton.styleFrom(
                                backgroundColor: _icon == t
                                    ? Theme.of(context).colorScheme.primary
                                    : null,
                                foregroundColor: _icon == t
                                    ? Theme.of(context).colorScheme.onPrimary
                                    : null,
                              ),
                              onPressed: () => setState(() => _icon = t),
                              icon: Icon(t.icon),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_mode == _Mode.create)
                      TextFormField(
                        key: const ValueKey('campaignName'),
                        controller: _campaignName,
                        maxLength: 60,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: l.campaignName,
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? l.required : null,
                      )
                    else
                      TextFormField(
                        key: ValueKey(_mode),
                        controller: _code,
                        autocorrect: false,
                        textCapitalization: _mode == _Mode.join
                            ? TextCapitalization.characters
                            : TextCapitalization.none,
                        decoration: InputDecoration(
                          labelText: _mode == _Mode.join
                              ? l.joinCode
                              : l.recoveryCode,
                          helperText: _mode == _Mode.join
                              ? l.joinCodeHelp
                              : l.recoveryCodeHelp,
                          border: const OutlineInputBorder(),
                          suffixIcon: _mode == _Mode.join
                              ? IconButton(
                                  tooltip: l.scanJoinQr,
                                  icon: const Icon(Icons.qr_code_scanner),
                                  onPressed: _scan,
                                )
                              : null,
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? l.required : null,
                      ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(switch (_mode) {
                              _Mode.join => l.joinAction,
                              _Mode.create => l.createAction,
                              _Mode.recover => l.recoverAction,
                            }),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              _mode = _mode == _Mode.recover
                                  ? _Mode.create
                                  : _Mode.recover;
                              _error = null;
                            }),
                      child: Text(
                        _mode == _Mode.recover ? l.backToCreate : l.recoverLink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows the DM's recovery code once, with a copy button.
Future<void> showRecoveryCodeDialog(BuildContext context, String code) {
  final l = AppLocalizations.of(context);
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.key),
      title: Text(l.recoveryDialogTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.recoveryDialogText),
          const SizedBox(height: 12),
          SelectableText(
            code,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
          ),
        ],
      ),
      actions: [
        TextButton.icon(
          icon: const Icon(Icons.copy),
          label: Text(l.copy),
          onPressed: () => Clipboard.setData(ClipboardData(text: code)),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.recoveryDialogDone),
        ),
      ],
    ),
  );
}
