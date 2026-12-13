import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/sakhi_redesign.dart';
import 'package:sakhi/features/partner_mode/data/repositories/partner_repository.dart';
import 'package:sakhi/features/partner_mode/domain/pairing_crypto.dart';
import 'package:sakhi/features/partner_mode/domain/partner_summary.dart';
import 'package:sakhi/features/partner_mode/presentation/providers/partner_providers.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/mirror_preview.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/quick_exit_button.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/safety_notice.dart';
import 'package:sakhi/motion/motion.dart';

Color get _roseTint => SakhiColors.primaryTint;
Color get _progressIdle => Redesign.hairline;
const _mintInk = Color(0xFF4F7A63);

TextStyle _heading(double size) => TextStyle(
  fontFamily: 'Fraunces',
  fontFamilyFallback: ['serif'],
  fontSize: size,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.7,
  height: 1.15,
  color: Redesign.ink,
);

Widget _softCard(
  Widget child, {
  bool selected = false,
  EdgeInsetsGeometry? margin,
  EdgeInsetsGeometry? padding,
}) => Container(
  margin: margin ?? const EdgeInsets.only(bottom: 12),
  child: Material(
    color: selected ? _roseTint : SakhiColors.card,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Redesign.radius),
      side: BorderSide(
        color: selected ? Redesign.rose : Redesign.hairline,
        width: selected ? 1.5 : 1,
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: padding == null ? child : Padding(padding: padding, child: child),
  ),
);

Widget _pillButton(
  String label,
  VoidCallback? onPressed, {
  bool loading = false,
}) => ConstrainedBox(
  constraints: const BoxConstraints(minHeight: 54),
  child: FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: Redesign.rose,
      foregroundColor: Colors.white,
      disabledBackgroundColor: Redesign.rose.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      textStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
      elevation: 0,
    ),
    onPressed: onPressed,
    child: loading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
        : Text(label, textAlign: TextAlign.center),
  ),
);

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

  void _next(int displayedStep) {
    if (_creating || displayedStep != _step || _step >= _steps.length - 1) {
      return;
    }
    if (_step == 1 && _enabledFields.isEmpty) {
      setState(() => _error = 'Choose at least one detail to share.');
      return;
    }
    if (_step == 3 && _nameController.text.trim().isEmpty) {
      setState(() => _error = 'Enter the name they should see.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _step++;
    });
  }

  void _back(int displayedStep) {
    if (_creating || displayedStep != _step) return;
    if (_step == 0) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/partner');
      }
    } else {
      setState(() {
        _error = null;
        _step--;
      });
    }
  }

  Future<void> _generateCode() async {
    if (_creating || _step != _steps.length - 1) return;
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
      context.pushReplacement('/partner/pair', extra: id);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _creating = false;
        _error = e is StateError
            ? e.message
            : 'Could not start sharing. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayedStep = _step;
    final base = Theme.of(context);
    final theme = base.copyWith(
      radioTheme: base.radioTheme.copyWith(
        fillColor: WidgetStateProperty.all(Redesign.rose),
      ),
    );
    return Scaffold(
      backgroundColor: Redesign.paper,
      appBar: AppBar(
        title: Semantics(
          label: '${_steps[_step]}, step ${_step + 1} of ${_steps.length}',
          excludeSemantics: true,
          child: Text('${_step + 1} / ${_steps.length}', style: _heading(18)),
        ),
        backgroundColor: Colors.transparent,
        leading: IconButton(
          tooltip: _step == 0 ? 'Close' : 'Previous step',
          onPressed: _creating ? null : () => _back(displayedStep),
          icon: Icon(_step == 0 ? Icons.close : Icons.arrow_back_rounded),
        ),
        actions: const [QuickExitButton()],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _stepper(),
            Expanded(
              child: SingleChildScrollView(
                key: ValueKey(_step),
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: _stepBody(theme),
              ),
            ),
            _navBar(theme),
          ],
        ),
      ),
    );
  }

  Widget _stepper() {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Row(
        children: [
          for (var i = 0; i < _steps.length; i++) ...[
            Expanded(
              child: AnimatedContainer(
                duration: reduceMotion ? Duration.zero : SakhiMotion.standard,
                curve: SakhiMotion.signature,
                height: 5,
                decoration: BoxDecoration(
                  color: i <= _step ? Redesign.rose : _progressIdle,
                  borderRadius: BorderRadius.circular(3),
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
        Text('Your choice, fully', style: _heading(34)),
        const SizedBox(height: 12),
        Text(
          'Sharing lets one person you choose see parts of your cycle. '
          'Read this carefully — nothing is shared until you generate a '
          'pairing code at the end.',
          style: TextStyle(fontSize: 16, height: 1.5, color: Redesign.muted),
        ),
        const SizedBox(height: 16),
        const SafetyNotice(),
        const SizedBox(height: 16),
        _softCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'What can be shared — the complete list',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Redesign.ink,
                ),
              ),
              const SizedBox(height: 12),
              for (final field in PartnerFields.all)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        size: 18,
                        color: _mintInk,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${PartnerFieldInfo.all[field]!.title}: '
                          '${PartnerFieldInfo.all[field]!.sees}',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: Redesign.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Divider(height: 1, color: Redesign.hairline),
              const SizedBox(height: 12),
              Text(
                'What is NEVER shared: your logs, symptoms, moods, energy, '
                'pain, notes, or history. There is no setting that shares '
                'them.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  fontWeight: FontWeight.w700,
                  color: Redesign.ink,
                ),
              ),
            ],
          ),
          padding: const EdgeInsets.all(20),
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
          style: TextStyle(
            fontFamily: 'Fraunces',
            fontFamilyFallback: ['serif'],
            fontSize: 34,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.7,
            color: Redesign.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Pick a preset. You can change it later.',
          style: TextStyle(fontSize: 15, color: Redesign.muted),
        ),
        const SizedBox(height: 20),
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
    return _softCard(
      RadioListTile<PartnerScopePreset>(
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
      selected: _preset == preset,
    );
  }

  Widget _toggleTile(ThemeData theme, String field) {
    final info = PartnerFieldInfo.all[field]!;
    return _softCard(
      SwitchListTile(
        value: _customFields.contains(field),
        activeThumbColor: Redesign.rose,
        activeTrackColor: Redesign.rose.withValues(alpha: 0.45),
        inactiveThumbColor: Colors.white,
        inactiveTrackColor: Redesign.hairline,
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
        Text('For how long?', style: _heading(34)),
        const SizedBox(height: 8),
        Text(
          'Sharing ends automatically — it never renews itself. '
          'We will ask you (and only you) before anything continues.',
          style: TextStyle(fontSize: 15, color: Redesign.muted),
        ),
        const SizedBox(height: 20),
        RadioGroup<ShareExpiry>(
          groupValue: _expiry,
          onChanged: (v) => setState(() => _expiry = v!),
          child: Column(
            children: [
              for (final expiry in ShareExpiry.values)
                _softCard(
                  RadioListTile<ShareExpiry>(
                    value: expiry,
                    title: Text(
                      expiry.label,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  selected: _expiry == expiry,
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
        Text('What name should they see?', style: _heading(34)),
        const SizedBox(height: 8),
        Text(
          'Their screen will say "Shared by [this name]". Use whatever '
          'feels right — a first name is enough.',
          style: TextStyle(fontSize: 15, color: Redesign.muted),
        ),
        const SizedBox(height: 20),
        _softCard(
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'e.g. Asha',
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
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
        Text('Review before you share', style: _heading(34)),
        const SizedBox(height: 8),
        Text(
          'This preview is exactly what they will see. If anything here '
          'surprises you, go back and change it.',
          style: TextStyle(fontSize: 15, color: Redesign.muted),
        ),
        const SizedBox(height: 20),
        MirrorPreview(summary: summary),
        const SizedBox(height: 16),
        _softCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _reviewLine('Sharing with', 'whoever scans your code'),
              _reviewLine('Your name', _nameController.text.trim()),
              _reviewLine('Scope', _preset.label),
              _reviewLine('Ends', _expiry.label),
            ],
          ),
          padding: const EdgeInsets.all(20),
        ),
      ],
    );
  }

  Widget _reviewLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(fontSize: 14, color: Redesign.muted),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Redesign.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -- Navigation ------------------------------------------------------------

  Widget _navBar(ThemeData theme) {
    final displayedStep = _step;
    final isLast = _step == _steps.length - 1;
    return Container(
      decoration: BoxDecoration(
        color: Redesign.paper,
        border: Border(top: BorderSide(color: Redesign.hairline)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_error != null) ...[
            Text(
              _error!,
              style: TextStyle(fontSize: 14, color: theme.colorScheme.error),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            child: _pillButton(
              isLast ? 'Generate pairing code' : 'Continue',
              _creating
                  ? null
                  : isLast
                  ? _generateCode
                  : () => _next(displayedStep),
              loading: _creating,
            ),
          ),
        ],
      ),
    );
  }
}
