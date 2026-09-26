import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/features/partner_mode/data/repositories/partner_repository.dart';
import 'package:sakhi/features/partner_mode/domain/pairing_crypto.dart';
import 'package:sakhi/features/partner_mode/domain/partner_summary.dart';
import 'package:sakhi/features/partner_mode/presentation/providers/partner_providers.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/card_tile.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/mirror_preview.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/quick_exit_button.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/safety_notice.dart';

/// Owner setup flow: explicit consent BEFORE any pairing code exists.
///
/// Steps: consent -> scope -> expiry -> display name -> mirror preview ->
/// generate code. Nothing is shared, generated, or transmitted until the
/// final step — and even then only as an on-screen QR/code.
class PartnerSetupScreen extends ConsumerStatefulWidget {
  const PartnerSetupScreen({super.key});

  @override
  ConsumerState<PartnerSetupScreen> createState() => _PartnerSetupScreenState();
}

class _PartnerSetupScreenState extends ConsumerState<PartnerSetupScreen> {
  int _step = 0;
  PartnerScopePreset _preset = PartnerScopePreset.periodTiming;
  Set<String> _customFields = {};
  ShareExpiry _expiry = ShareExpiry.thirtyDays;
  final _nameController = TextEditingController();
  bool _creating = false;
  String? _error;

  static const _steps = [
    'Consent',
    'What to share',
    'For how long',
    'Your name',
    'Review',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Set<String> get _enabledFields {
    return _preset == PartnerScopePreset.custom
        ? _customFields.intersection(PartnerFields.all.toSet())
        : presetFields(_preset);
  }

  void _next() {
    setState(() {
      _error = null;
      _step++;
    });
  }

  void _back() {
    if (_step == 0) {
      context.pop();
    } else {
      setState(() {
        _error = null;
        _step--;
      });
    }
  }

  Future<void> _generateCode() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter the name they should see.');
      return;
    }
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final repo = ref.read(partnerRepositoryProvider);
      final now = DateTime.now();
      final id = await repo.createConnection(
        displayName: name,
        scopePreset: _preset,
        enabledFields: _enabledFields,
        expiresAt: _expiry.expiresAtFrom(now),
        partnerDeviceId: const Uuid().v4(),
        connectionCode: PairingCrypto.newManualCode(),
      );
      if (!mounted) return;
      context.pushReplacement('/partner/pair?connectionId=$id');
    } catch (e) {
      setState(() {
        _creating = false;
        _error = e is StateError ? e.message : 'Could not start sharing: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: SakhiColors.background,
      appBar: AppBar(
        title: const Text('Share with someone you trust'),
        backgroundColor: Colors.transparent,
        actions: const [QuickExitButton()],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _stepper(theme),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _stepBody(theme),
              ),
            ),
            _navBar(theme),
          ],
        ),
      ),
    );
  }

  Widget _stepper(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Row(
        children: [
          for (var i = 0; i < _steps.length; i++) ...[
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: i <= _step
                      ? theme.colorScheme.primary
                      : SakhiColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            if (i < _steps.length - 1) const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }

  Widget _stepBody(ThemeData theme) {
    switch (_step) {
      case 0:
        return _consentStep(theme);
      case 1:
        return _scopeStep(theme);
      case 2:
        return _expiryStep(theme);
      case 3:
        return _nameStep(theme);
      default:
        return _reviewStep(theme);
    }
  }

  // -- Step 1: explicit standalone consent ---------------------------------

  Widget _consentStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your choice, fully',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Sharing lets one person you choose see parts of your cycle. '
          'Read this carefully — nothing is shared until you generate a '
          'pairing code at the end.',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),
        const SafetyNotice(),
        const SizedBox(height: 16),
        Container(
          decoration: sakhiCardDecoration(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'What can be shared — the complete list',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              for (final field in PartnerFields.all)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '• ${PartnerFieldInfo.all[field]!.title}: '
                    '${PartnerFieldInfo.all[field]!.sees}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                'What is NEVER shared: your logs, symptoms, moods, energy, '
                'pain, notes, or history. There is no setting that shares '
                'them.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // -- Step 2: scope --------------------------------------------------------

  Widget _scopeStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Choose what they see',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Start narrow — you can change this later.',
          style: theme.textTheme.bodyMedium?.copyWith(color: SakhiColors.muted),
        ),
        const SizedBox(height: 16),
        RadioGroup<PartnerScopePreset>(
          groupValue: _preset,
          onChanged: (v) => setState(() {
            _preset = v!;
            if (_preset == PartnerScopePreset.custom && _customFields.isEmpty) {
              _customFields = {PartnerFields.nextPeriodEta};
            }
          }),
          child: Column(
            children: [
              for (final preset in PartnerScopePreset.values)
                _presetTile(theme, preset),
            ],
          ),
        ),
        if (_preset == PartnerScopePreset.custom) ...[
          const SizedBox(height: 8),
          for (final field in PartnerFields.all) _toggleTile(theme, field),
        ],
      ],
    );
  }

  Widget _presetTile(ThemeData theme, PartnerScopePreset preset) {
    final fields = preset == PartnerScopePreset.custom
        ? null
        : presetFields(preset);
    return CardTile(
      child: RadioListTile<PartnerScopePreset>(
        value: preset,
        title: Text(
          preset.label,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          preset == PartnerScopePreset.custom
              ? 'Pick individual items below.'
              : fields!.map((f) => PartnerFieldInfo.all[f]!.title).join(', '),
        ),
      ),
    );
  }

  Widget _toggleTile(ThemeData theme, String field) {
    final info = PartnerFieldInfo.all[field]!;
    return CardTile(
      child: SwitchListTile(
        value: _customFields.contains(field),
        onChanged: (v) => setState(() {
          if (v) {
            _customFields.add(field);
          } else {
            _customFields.remove(field);
          }
        }),
        title: Text(
          info.title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text('They will see: ${info.sees}'),
      ),
    );
  }

  // -- Step 3: expiry -------------------------------------------------------

  Widget _expiryStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'For how long?',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Sharing ends automatically — it never renews itself. '
          'We will ask you (and only you) before anything continues.',
          style: theme.textTheme.bodyMedium?.copyWith(color: SakhiColors.muted),
        ),
        const SizedBox(height: 16),
        RadioGroup<ShareExpiry>(
          groupValue: _expiry,
          onChanged: (v) => setState(() => _expiry = v!),
          child: Column(
            children: [
              for (final expiry in ShareExpiry.values)
                CardTile(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: RadioListTile<ShareExpiry>(
                    value: expiry,
                    title: Text(
                      expiry.label,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // -- Step 4: display name -------------------------------------------------

  Widget _nameStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'What name should they see?',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Their screen will say "Shared by [this name]". Use whatever '
          'feels right — a first name is enough.',
          style: theme.textTheme.bodyMedium?.copyWith(color: SakhiColors.muted),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: sakhiCardDecoration(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'e.g. Asha',
            ),
          ),
        ),
      ],
    );
  }

  // -- Step 5: mirror preview + generate ------------------------------------

  Widget _reviewStep(ThemeData theme) {
    final input = ref.watch(partnerSummaryInputProvider);
    final summary = buildPartnerSummary(
      input: input,
      enabledFields: _enabledFields,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Review before you share',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'This preview is exactly what they will see. If anything here '
          'surprises you, go back and change it.',
          style: theme.textTheme.bodyMedium?.copyWith(color: SakhiColors.muted),
        ),
        const SizedBox(height: 16),
        MirrorPreview(summary: summary),
        const SizedBox(height: 16),
        Container(
          decoration: sakhiCardDecoration(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _reviewLine(theme, 'Sharing with', 'whoever scans your code'),
              _reviewLine(theme, 'Your name', _nameController.text.trim()),
              _reviewLine(theme, 'Scope', _preset.label),
              _reviewLine(theme, 'Ends', _expiry.label),
            ],
          ),
        ),
      ],
    );
  }

  Widget _reviewLine(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SakhiColors.muted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -- Navigation ------------------------------------------------------------

  Widget _navBar(ThemeData theme) {
    final isLast = _step == _steps.length - 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_error != null) ...[
            Text(
              _error!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              if (_step > 0)
                TextButton(
                  onPressed: _creating ? null : _back,
                  child: const Text('Back'),
                ),
              const Spacer(),
              FilledButton(
                onPressed: _creating
                    ? null
                    : isLast
                    ? _generateCode
                    : _next,
                child: _creating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(isLast ? 'Generate pairing code' : 'Continue'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
