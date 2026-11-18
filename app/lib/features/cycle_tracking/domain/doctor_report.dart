import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_stats.dart';

/// One-tap doctor-visit summary, generated fully on-device as a PDF.
///
/// This is the feature competitors paywall (Flo gates doctor-report PDFs
/// behind Premium). It makes zero network calls: the PDF is built from local
/// logs and handed to the OS share sheet.
///
/// The report is strictly a summary of the user's own logs — it never
/// diagnoses. The only interpretive line is a "consider discussing with your
/// doctor" flag for high cycle-length variation.

/// Input for the doctor report.
class DoctorReportData {
  DoctorReportData({
    required this.generatedAt,
    required this.stats,
    required this.history,
    required this.symptomCounts,
  });

  final DateTime generatedAt;
  final CycleStats stats;

  /// Newest first, up to 12 rows.
  final List<CycleHistoryRow> history;

  /// Symptom label → times logged, pre-sorted by frequency.
  final Map<String, int> symptomCounts;
}

/// Label for the "Period days" column of the cycle-history table.
///
/// An ongoing latest period shows how far in it is ("ongoing (3 days so
/// far)") instead of a bare count that reads as a finished period. [now] is
/// the report's generation time so the label stays deterministic in tests.
/// ASCII only — the PDF font has no en/em-dash glyphs.
String _periodDaysLabel(CycleHistoryRow row, DateTime now) {
  if (row.periodDays != null) return '${row.periodDays} days';
  if (!row.isLatest) return '-';
  final days = daysBetween(dateOnly(row.startDate), dateOnly(now)) + 1;
  return 'ongoing ($days ${days == 1 ? 'day' : 'days'} so far)';
}

/// Builds the PDF bytes for [data].
Future<List<int>> buildDoctorReportPdf(DoctorReportData data) async {
  final doc = pw.Document();
  final dateFmt = DateFormat('d MMM yyyy');

  // Sakhi brand accents, mirrored from SakhiColors (0xFFBE185D primary).
  final accent = PdfColor.fromHex('#BE185D');
  final ink = PdfColor.fromHex('#0F172A');
  final muted = PdfColor.fromHex('#475569');
  final softBg = PdfColor.fromHex('#FDF7F4');
  final border = PdfColor.fromHex('#F7E3EB');

  pw.Widget statCell(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 16,
            fontWeight: pw.FontWeight.bold,
            color: ink,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(label, style: pw.TextStyle(fontSize: 10, color: muted)),
      ],
    );
  }

  final stats = data.stats;
  // FIGO-aligned: variation > 9 days across the last 6 cycles counts as
  // irregular (CycleStats computes shortest/longest over that window).
  // The threshold now lives in cycle_math, so this advisory flag always
  // fires together with the flag engine's "highly variable" rule.
  // The observed numbers are appended so the doctor sees exactly what the
  // app measured. ASCII only — the PDF font has no en/em-dash glyphs.
  final showFlag = isHighVariation(stats.variation);

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (context) => [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Sakhi - cycle summary',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                    color: ink,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Generated ${dateFmt.format(data.generatedAt)} · on this device',
                  style: pw.TextStyle(fontSize: 11, color: muted),
                ),
              ],
            ),
            pw.Container(
              width: 44,
              height: 44,
              decoration: pw.BoxDecoration(
                color: accent,
                borderRadius: pw.BorderRadius.circular(22),
              ),
              alignment: pw.Alignment.center,
              child: pw.Text(
                'S',
                style: pw.TextStyle(
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 16),
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: softBg,
            border: pw.Border.all(color: border),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Text(
            'A summary of your personal logs, for discussion with your doctor. '
            'Generated entirely on your phone - nothing was uploaded or shared. '
            'This is not medical advice.',
            style: pw.TextStyle(fontSize: 10, color: muted, height: 1.4),
          ),
        ),
        pw.SizedBox(height: 20),
        pw.Text(
          'Key stats',
          style: pw.TextStyle(
            fontSize: 15,
            fontWeight: pw.FontWeight.bold,
            color: ink,
          ),
        ),
        pw.SizedBox(height: 10),
        // Empty state: a bare row of '-' cells with 'Not enough data' reads
        // broken. Say it plainly instead. ASCII only — the PDF font has no
        // en/em-dash glyphs.
        if (stats.avgCycle == null &&
            stats.avgPeriod == null &&
            stats.shortest == null)
          pw.Text(
            'Not enough data yet - log 2-3 cycles to see your stats.',
            style: pw.TextStyle(fontSize: 12, color: muted, height: 1.4),
          )
        else
          pw.Row(
            children: [
              pw.Expanded(
                child: statCell(
                  'Avg cycle',
                  stats.avgCycle == null ? '-' : '${stats.avgCycle} days',
                ),
              ),
              pw.Expanded(
                child: statCell(
                  'Avg period',
                  stats.avgPeriod == null
                      ? '-'
                      : '${stats.avgPeriod!.toStringAsFixed(1)} days',
                ),
              ),
              pw.Expanded(
                child: statCell(
                  'Range',
                  (stats.shortest == null || stats.longest == null)
                      ? '-'
                      : '${stats.shortest}-${stats.longest} days',
                ),
              ),
              pw.Expanded(child: statCell('Regularity', stats.regularityLabel)),
            ],
          ),
        if (showFlag) ...[
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: accent),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('* ', style: pw.TextStyle(fontSize: 12, color: accent)),
                pw.Expanded(
                  child: pw.Text(
                    'Your cycle length varies by more than 9 days '
                    '(observed range ${stats.shortest}-${stats.longest} days '
                    'across the last 6 cycles). Consider discussing '
                    'this with your doctor.',
                    style: pw.TextStyle(fontSize: 11, color: ink, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
        pw.SizedBox(height: 20),
        pw.Text(
          'Cycle history',
          style: pw.TextStyle(
            fontSize: 15,
            fontWeight: pw.FontWeight.bold,
            color: ink,
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Table(
          border: pw.TableBorder(
            horizontalInside: pw.BorderSide(color: border, width: 0.5),
          ),
          columnWidths: {
            0: const pw.FlexColumnWidth(2),
            1: const pw.FlexColumnWidth(2),
            2: const pw.FlexColumnWidth(2),
          },
          children: [
            pw.TableRow(
              children: [
                for (final h in const [
                  'Period start',
                  'Cycle length',
                  'Period days',
                ])
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 6),
                    child: pw.Text(
                      h,
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: muted,
                      ),
                    ),
                  ),
              ],
            ),
            for (final row in data.history)
              pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 6),
                    child: pw.Text(
                      dateFmt.format(row.startDate),
                      style: pw.TextStyle(fontSize: 11, color: ink),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 6),
                    child: pw.Text(
                      row.cycleLengthDays == null
                          ? '-'
                          : '${row.cycleLengthDays} days',
                      style: pw.TextStyle(fontSize: 11, color: ink),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 6),
                    child: pw.Text(
                      _periodDaysLabel(row, data.generatedAt),
                      style: pw.TextStyle(fontSize: 11, color: ink),
                    ),
                  ),
                ],
              ),
          ],
        ),
        if (data.symptomCounts.isNotEmpty) ...[
          pw.SizedBox(height: 20),
          pw.Text(
            'Most-logged symptoms',
            style: pw.TextStyle(
              fontSize: 15,
              fontWeight: pw.FontWeight.bold,
              color: ink,
            ),
          ),
          pw.SizedBox(height: 10),
          for (final entry in data.symptomCounts.entries.take(8))
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 3),
              child: pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Text(
                      entry.key,
                      style: pw.TextStyle(fontSize: 11, color: ink),
                    ),
                  ),
                  pw.Text(
                    '×${entry.value}',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ),
        ],
        pw.SizedBox(height: 28),
        pw.Divider(color: border),
        pw.SizedBox(height: 8),
        pw.Text(
          'Generated on-device by Sakhi · ${dateFmt.format(data.generatedAt)} · '
          'Not medical advice.',
          style: pw.TextStyle(fontSize: 9, color: muted),
        ),
      ],
    ),
  );

  return doc.save();
}
