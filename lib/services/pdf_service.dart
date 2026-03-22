import 'dart:io';
import 'package:flutter/material.dart' show Rect;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/medical_report.dart';

class PdfService {
  /// Request storage permission for Android
  Future<bool> _requestStoragePermission() async {
    // print('🔐 Requesting storage permission...');
    if (Platform.isAndroid) {
      // For Android 13+ (API 33+), we don't need WRITE_EXTERNAL_STORAGE to write to generic public directories if using correct APIs
      // But for backward compatibility we check these
      if (await Permission.storage.isGranted) {
        // print('✅ Storage permission already granted');
        return true;
      }

      // Android 13+ mostly denies 'storage' permission request, but it's fine for public directories usually?
      // actually manage_external_storage is needed for full access but Google Play dislikes it.
      // We will try to proceed even if denied, as new Android versions handle scoped storage differently.
      
      // print('📝 Requesting storage permission...');
      final status = await Permission.storage.request();
      // print('📝 Permission status: $status');
      
      // On Android 13+, this might return permanentlyDenied but we can still write to app-specific dirs or use mediastore (not implemented here purely).
      // We will rely on returning false here only if it's strictly older android needing it.
      // But to be safe for now, we return result but logic in saveToDownloads will try fallback.
      return status.isGranted;
    }
    // print('✅ iOS - no permission needed');
    return true; 
  }

  /// Generate PDF and save to Internal Documents (safe for sharing)
  Future<File> generateMedicalReportPdf(MedicalReport report) async {
    // print('🚀 Starting PDF generation...');
    // print('📄 Creating PDF document...');
    final pdf = pw.Document();

    // print('📝 Adding pages to PDF...');
    // Add pages
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          _buildHeader(report),
          pw.SizedBox(height: 12),
          _buildSummary(report),
          pw.SizedBox(height: 12),
          _buildMedicationsList(report),
          pw.SizedBox(height: 12),
          _buildIncidentsList(report),
          pw.SizedBox(height: 12),
          _buildFooter(report),
        ],
      ),
    );

    // print('📁 determining internal save location...');
    // Always save to Application Documents Directory first (Internal)
    final directory = await getApplicationDocumentsDirectory();
    final fileName = 'Laporan_Kesehatan_${report.patient.name.replaceAll(' ', '_')}_${report.period.month}_${report.period.year}.pdf';
    final file = File('${directory.path}/$fileName');
    
    // print('💾 Saving PDF to internal storage...');
    await file.writeAsBytes(await pdf.save());
    // print('✅ PDF generated successfully: ${file.path}');
    return file;
  }

  /// Save existing PDF file to Downloads folder (Android)
  Future<String> saveToDownloads(File sourceFile) async {
    if (Platform.isIOS) {
      // On iOS, files in Documents directory are already accessible via Files app if Info.plist has LSSupportsOpeningDocumentsInPlace / UIFileSharingEnabled
      return 'Disimpan di Documents'; 
    }

    // Android Logic
    try {
      // Try to get permission first, though on Android 10+ scoped storage might not need it for Downloads
      await _requestStoragePermission();

      String? downloadPath;
      
      // Method 1: standard Download directory
      try {
        final directory = Directory('/storage/emulated/0/Download');
        if (await directory.exists()) {
          downloadPath = directory.path;
        }
      } catch (e) {
        // print('⚠️ Could not access /storage/emulated/0/Download: $e');
      }

      // Method 2: fallback to getExternalStorageDirectory (Android/data/pkg/files)
      if (downloadPath == null) {
        final externalDir = await getExternalStorageDirectory();
        if (externalDir != null) {
          downloadPath = externalDir.path;
        }
      }

      if (downloadPath == null) {
        throw Exception('Could not find a valid public directory to save file');
      }

      final fileName = sourceFile.path.split('/').last;
      final newFile = File('$downloadPath/$fileName');
      
      // print('💾 Copying to: ${newFile.path}');
      await sourceFile.copy(newFile.path);
      return newFile.path;
      
    } catch (e) {
      // print('❌ Error saving to downloads: $e');
      rethrow;
    }
  }

  pw.Widget _buildHeader(MedicalReport report) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Header with brand color
        pw.Container(
          padding: const pw.EdgeInsets.all(14),
          decoration: pw.BoxDecoration(
            gradient: pw.LinearGradient(
              colors: [
                PdfColor.fromHex('#7E0B48'), // Deep Magenta
                PdfColor.fromHex('#4A0629'), // Dark Accent
              ],
            ),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'LAPORAN KESEHATAN',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    report.patient.name,
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  if (report.caregiver != null) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Caregiver: ${report.caregiver!.name}',
                      style: pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.white.shade(0.8),
                      ),
                    ),
                  ],
                ],
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: pw.BoxDecoration(
                  color: PdfColors.white,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  '${report.period.month} ${report.period.year}',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColor.fromHex('#7E0B48'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _buildSummary(MedicalReport report) {
    final summary = report.summary;
    final adherenceColor = _getAdherenceColor(summary.adherenceRate);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'RINGKASAN',
          style: pw.TextStyle(
            fontSize: 13,
            fontWeight: pw.FontWeight.bold,
            color: PdfColor.fromHex('#4A0629'), // Dark Accent
          ),
        ),
        pw.SizedBox(height: 8),
        
        pw.Row(
          children: [
            // Main adherence card
            pw.Expanded(
              flex: 2,
              child: pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: adherenceColor,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Tingkat Kepatuhan',
                      style: pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.white.shade(0.8),
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '${summary.adherenceRate}%',
                      style: pw.TextStyle(
                        fontSize: 36,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      _getAdherenceMessage(summary.adherenceRate),
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            pw.SizedBox(width: 10),
            
            // Stats grid
            pw.Expanded(
              flex: 3,
              child: pw.Column(
                children: [
                  pw.Row(
                    children: [
                      pw.Expanded(child: _buildStatCard('Total Jadwal', '${summary.totalSchedules}', PdfColors.blue)),
                      pw.SizedBox(width: 8),
                      pw.Expanded(child: _buildStatCard('Selesai', '${summary.completedSchedules}', PdfColors.green)),
                    ],
                  ),
                  pw.SizedBox(height: 8),
                  pw.Row(
                    children: [
                      pw.Expanded(child: _buildStatCard('Terlewat', '${summary.skippedSchedules}', PdfColors.orange)),
                      pw.SizedBox(width: 8),
                      pw.Expanded(child: _buildStatCard('Obat Aktif', '${summary.activeMedications}', PdfColor.fromHex('#7E0B48'))),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildStatCard(String label, String value, PdfColor color) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: PdfColors.grey300, width: 1),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
              color: color,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 9,
              color: PdfColors.grey700,
            ),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );
  }

  pw.Widget _buildMedicationsList(MedicalReport report) {
    if (report.medications.isEmpty) {
      return pw.SizedBox.shrink();
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'DAFTAR OBAT',
          style: pw.TextStyle(
            fontSize: 13,
            fontWeight: pw.FontWeight.bold,
            color: PdfColor.fromHex('#4A0629'), // Dark Accent
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          columnWidths: {
            0: const pw.FlexColumnWidth(2.5),
            1: const pw.FlexColumnWidth(1.3),
            2: const pw.FlexColumnWidth(1.5),
            3: const pw.FlexColumnWidth(1.8),
          },
          children: [
            // Header
            pw.TableRow(
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#7E0B48'), // Deep Magenta
              ),
              children: [
                _buildTableCell('Nama Obat', isHeader: true),
                _buildTableCell('Dosis', isHeader: true),
                _buildTableCell('Frekuensi', isHeader: true),
                _buildTableCell('Jadwal', isHeader: true),
              ],
            ),
            // Data rows
            ...report.medications.asMap().entries.map((entry) {
              final index = entry.key;
              final med = entry.value;
              final isEven = index % 2 == 0;
              
              return pw.TableRow(
                decoration: pw.BoxDecoration(
                  color: isEven ? PdfColors.white : PdfColors.grey100,
                ),
                children: [
                  _buildTableCell(med.name),
                  _buildTableCell(med.dosage),
                  _buildTableCell(med.frequency),
                  _buildTableCell(med.schedules),
                ],
              );
            }),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildTableCell(String text, {bool isHeader = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: isHeader ? 10 : 9,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: isHeader ? PdfColors.white : PdfColors.black,
        ),
      ),
    );
  }

  pw.Widget _buildIncidentsList(MedicalReport report) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'CATATAN INSIDEN',
          style: pw.TextStyle(
            fontSize: 13,
            fontWeight: pw.FontWeight.bold,
            color: PdfColor.fromHex('#4A0629'), // Dark Accent
          ),
        ),
        pw.SizedBox(height: 8),
        if (report.incidents.isEmpty)
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.green50,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: PdfColors.green700, width: 1),
            ),
            child: pw.Row(
              children: [
                pw.Text(
                  '✓ ',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.green700,
                  ),
                ),
                pw.SizedBox(width: 6),
                pw.Text(
                  'Tidak ada insiden tercatat bulan ini',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.green900,
                  ),
                ),
              ],
            ),
          )
        else
          ...report.incidents.map((incident) => pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 6),
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColors.orange50,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: PdfColors.orange700, width: 1),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  flex: 2,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        incident.medicationName,
                        style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.orange900,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Jadwal: ${incident.scheduledTime}',
                        style: const pw.TextStyle(
                          fontSize: 9,
                          color: PdfColors.orange800,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  flex: 3,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        DateFormat('dd MMM yyyy, HH:mm').format(incident.date),
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.orange800,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        incident.note,
                        style: const pw.TextStyle(
                          fontSize: 9,
                          color: PdfColors.orange900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )),
      ],
    );
  }

  pw.Widget _buildFooter(MedicalReport report) {
    return pw.Column(
      children: [
        pw.Divider(thickness: 1.5, color: PdfColor.fromHex('#7E0B48').shade(0.3)),
        pw.SizedBox(height: 12),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Dicetak: ${DateFormat('dd MMMM yyyy, HH:mm').format(DateTime.now())}',
              style: const pw.TextStyle(
                fontSize: 9,
                color: PdfColors.grey600,
              ),
            ),
            pw.Text(
              'PulangSehat - Aplikasi Manajemen Obat',
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#7E0B48'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  PdfColor _getAdherenceColor(int rate) {
    if (rate >= 80) return PdfColors.green;
    if (rate >= 60) return PdfColors.orange;
    return PdfColors.red;
  }

  String _getAdherenceMessage(int rate) {
    if (rate >= 90) return 'Sangat Baik';
    if (rate >= 80) return 'Baik';
    if (rate >= 60) return 'Cukup';
    return 'Perlu Perhatian';
  }

  Future<ShareResult> sharePdf(File pdfFile, {Rect? sharePositionOrigin}) async {
    // print('📤 Starting share with position: $sharePositionOrigin');
    try {
      // print('📤 Attempting share with position origin...');
      final result = await Share.shareXFiles(
        [XFile(pdfFile.path)],
        subject: 'Laporan Kesehatan',
        text: 'Berikut adalah laporan kesehatan bulanan',
        sharePositionOrigin: sharePositionOrigin,
      );
      // print('✅ Share completed with result: ${result.status}');
      return result;
    } catch (e) {
      // print('⚠️  Share with position failed: $e');
      // print('📤 Retrying share without position...');
      // Fallback without sharePositionOrigin if it fails
      final result = await Share.shareXFiles(
        [XFile(pdfFile.path)],
        subject: 'Laporan Kesehatan',
        text: 'Berikut adalah laporan kesehatan bulanan',
      );
      // print('✅ Share completed (fallback) with result: ${result.status}');
      return result;
    }
  }
}
