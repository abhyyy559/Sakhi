import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/sakhi_redesign.dart';
import '../../../core/theme/theme_aware.dart';
import '../data/backup_repository.dart';
import '../domain/backup_archive.dart';
import '../domain/backup_payload.dart';

/// Backup & restore card for Settings.
///
/// Everything is on-device: the archive is encrypted on this phone with the
/// user's passphrase and shared through the OS share sheet. Sakhi never sees
/// the file and never stores the passphrase.
class BackupSection extends ConsumerStatefulWidget {
  const BackupSection({super.key});

  @override
  ConsumerState<BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends ConsumerState<BackupSection> {
  bool _busy = false;

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<String?> _askPassphrase({required bool confirm}) {
    return showDialog<String>(
      context: context,
      builder: (context) => _PassphraseDialog(confirm: confirm),
    );
  }

  Future<void> _export() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final passphrase = await _askPassphrase(confirm: true);
      if (passphrase == null || !mounted) return;
      final payload = await ref.read(backupRepositoryProvider).exportPayload();
      final plaintext = Uint8List.fromList(
        utf8.encode(jsonEncode(payload.toJson())),
      );
      final sealed = await sealBackupBytes(plaintext, passphrase: passphrase);
      if (!mounted) return;
      final dir = await getTemporaryDirectory();
      final name =
          'sakhi-backup-${DateTime.now().microsecondsSinceEpoch}.sakhibak';
      final file = File('${dir.path}/$name');
      await file.writeAsBytes(sealed, flush: true);
      // Not deleted: share() resolves when the chooser opens, not when the
      // receiving app finishes reading the URI. Temp files are swept later.
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'Sakhi backup',
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      _toast("Couldn't create the backup. Please try again.");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final picked = await FilePicker.pickFiles(type: FileType.any);
      if (picked == null || !mounted) return;
      final pickedFile = picked.files.single;
      final bytes =
          pickedFile.bytes ??
          (pickedFile.path == null
              ? null
              : await File(pickedFile.path!).readAsBytes());
      if (bytes == null) {
        _toast("Couldn't read that file.");
        return;
      }
      if (!mounted) return;
      final passphrase = await _askPassphrase(confirm: false);
      if (passphrase == null || !mounted) return;
      final clear = await openBackupBytes(bytes, passphrase: passphrase);
      final decoded = jsonDecode(utf8.decode(clear));
      if (decoded is! Map<String, Object?>) {
        throw const BackupFormatException('This file is not a Sakhi backup.');
      }
      final payload = BackupPayload.fromJson(decoded);
      if (!mounted) return;
      if (payload.days.isEmpty && payload.cycles.isEmpty) {
        _toast('This backup has no entries to restore.');
        return;
      }
      final repo = ref.read(backupRepositoryProvider);
      final preview = await repo.preview(payload);
      if (!mounted) return;
      final mode = await showDialog<BackupImportMode>(
        context: context,
        builder: (context) => _ImportPreviewDialog(preview: preview),
      );
      if (mode == null || !mounted) return;
      final result = await repo.importPayload(payload, mode: mode);
      _toast(
        'Restored ${result.cycles} periods, ${result.days} daily logs and '
        '${result.symptoms} symptoms.',
      );
    } on BackupArchiveException catch (e) {
      _toast(e.message);
    } on BackupFormatException catch (e) {
      _toast(e.message);
    } catch (_) {
      _toast("Couldn't restore that backup.");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardOf(context),
        borderRadius: BorderRadius.circular(Redesign.radius),
        border: Border.all(color: Redesign.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: Icon(Icons.lock_outline_rounded, color: Redesign.rose),
              title: const Text('Export backup'),
              subtitle: const Text(
                'An encrypted file of your periods, logs and symptoms.',
              ),
              trailing: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.chevron_right_rounded),
              onTap: _busy ? null : _export,
            ),
            const Divider(height: 1, indent: 20, endIndent: 20),
            ListTile(
              leading: Icon(
                Icons.settings_backup_restore_rounded,
                color: Redesign.rose,
              ),
              title: const Text('Restore backup'),
              subtitle: const Text('From a .sakhibak file you exported.'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _busy ? null : _restore,
            ),
          ],
        ),
      ),
    );
  }
}

/// Passphrase entry. [confirm] adds a second field and a length check for
/// export; restore only asks for the existing passphrase.
class _PassphraseDialog extends StatefulWidget {
  const _PassphraseDialog({required this.confirm});

  final bool confirm;

  @override
  State<_PassphraseDialog> createState() => _PassphraseDialogState();
}

class _PassphraseDialogState extends State<_PassphraseDialog> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _first.text;
    if (widget.confirm) {
      if (value.length < minBackupPassphraseLength) {
        setState(
          () => _error = 'Use at least $minBackupPassphraseLength characters.',
        );
        return;
      }
      if (value != _second.text) {
        setState(() => _error = 'The two passphrases do not match.');
        return;
      }
    } else if (value.isEmpty) {
      setState(() => _error = 'Enter the passphrase you used.');
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: paperOf(context),
      scrollable: true,
      title: Text(
        widget.confirm ? 'Set a backup passphrase' : 'Enter the passphrase',
        style: TextStyle(color: inkOf(context)),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.confirm
                ? 'This passphrase encrypts the file. Sakhi cannot recover '
                      'it if you forget it.'
                : 'The passphrase you chose when you exported the backup.',
            style: TextStyle(fontSize: 13, color: mutedOf(context)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _first,
            obscureText: _obscure,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Passphrase',
              errorText: _error,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          if (widget.confirm) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _second,
              obscureText: _obscure,
              decoration: const InputDecoration(
                labelText: 'Confirm passphrase',
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Redesign.rose),
          onPressed: _submit,
          child: Text(widget.confirm ? 'Create backup' : 'Open backup'),
        ),
      ],
    );
  }
}

/// Dry-run summary shown before anything is written.
class _ImportPreviewDialog extends StatefulWidget {
  const _ImportPreviewDialog({required this.preview});

  final BackupPreview preview;

  @override
  State<_ImportPreviewDialog> createState() => _ImportPreviewDialogState();
}

class _ImportPreviewDialogState extends State<_ImportPreviewDialog> {
  BackupImportMode _mode = BackupImportMode.merge;

  @override
  Widget build(BuildContext context) {
    final p = widget.preview;
    final fmt = DateFormat('d MMM yyyy');
    final span = p.span.oldest == null
        ? ''
        : ' · ${fmt.format(p.span.oldest!)} – ${fmt.format(p.span.newest!)}';
    return AlertDialog(
      backgroundColor: paperOf(context),
      scrollable: true,
      title: Text(
        'Restore this backup?',
        style: TextStyle(color: inkOf(context)),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${p.incomingCycles} periods · ${p.incomingDays} daily logs · '
            '${p.incomingSymptoms} symptoms$span',
            style: TextStyle(color: inkOf(context)),
          ),
          if (p.alreadyCycles > 0 || p.alreadyDays > 0) ...[
            const SizedBox(height: 6),
            Text(
              '${p.alreadyCycles} periods and ${p.alreadyDays} logs are '
              'already on this phone.',
              style: TextStyle(fontSize: 13, color: mutedOf(context)),
            ),
          ],
          const SizedBox(height: 14),
          SegmentedButton<BackupImportMode>(
            segments: const [
              ButtonSegment(
                value: BackupImportMode.merge,
                label: Text('Merge'),
                icon: Icon(Icons.merge_rounded),
              ),
              ButtonSegment(
                value: BackupImportMode.replace,
                label: Text('Replace'),
                icon: Icon(Icons.swap_horiz_rounded),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          const SizedBox(height: 8),
          Text(
            _mode == BackupImportMode.merge
                ? 'Keeps what is on this phone and adds missing entries.'
                : 'Deletes all periods, daily logs and symptoms on this phone first. This '
                      'cannot be undone.',
            style: TextStyle(fontSize: 13, color: mutedOf(context)),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: _mode == BackupImportMode.replace
                ? Redesign.roseDark
                : Redesign.rose,
          ),
          onPressed: () => Navigator.of(context).pop(_mode),
          child: Text(
            _mode == BackupImportMode.replace ? 'Replace history' : 'Merge',
          ),
        ),
      ],
    );
  }
}
