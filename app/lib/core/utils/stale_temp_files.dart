import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Deletes stale doctor-report PDFs left behind in the temp directory.
///
/// The share sheet hands the PDF to the target app via a FileProvider URI
/// and `share()` resolves when the chooser is *launched* — not when the
/// receiving app finishes reading the file. The report therefore must NOT
/// be deleted right after `share()` completes: that races the receiver and
/// can deliver a missing or corrupt attachment.
///
/// Instead, leftovers are swept here at the next app launch. The PDF
/// contains intimate health data, so it must never linger in the temp dir
/// indefinitely — this sweep is the mechanism that guarantees that.
Future<void> sweepStaleDoctorReportPdfs() async {
  try {
    final dir = await getTemporaryDirectory();
    await for (final entity in dir.list()) {
      final name = entity.path.split(Platform.pathSeparator).last;
      if (entity is File &&
          name.startsWith('sakhi-cycle-summary-') &&
          name.endsWith('.pdf')) {
        try {
          await entity.delete();
        } catch (_) {
          // Best effort per file — one stubborn file must not stop the sweep.
        }
      }
    }
  } catch (_) {
    // Best effort — temp-dir cleanup must never break app startup.
  }
}
