import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/class_model.dart';
import '../utils/report_utils.dart';

class ExportService {
  /// Exports class report to Excel file
  static Future<String?> exportToExcel({
    required ClassModel classModel,
    required List<StudentReportData> reports,
  }) async {
    var excel = Excel.createExcel();
    Sheet sheetObject = excel['Report'];
    excel.delete('Sheet1'); // Remove default sheet

    // Header Style
    CellStyle headerStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#1B2D45'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
    );

    // Add Title Rows
    sheetObject.appendRow([TextCellValue('SAAPMS - Academic Report')]);
    sheetObject.appendRow([TextCellValue('Subject:'), TextCellValue(classModel.subjectName), TextCellValue('Code:'), TextCellValue(classModel.subjectCode)]);
    sheetObject.appendRow([TextCellValue('Semester:'), TextCellValue(classModel.semesterName), TextCellValue('Dept:'), TextCellValue(classModel.departmentName)]);
    sheetObject.appendRow([TextCellValue('Teacher:'), TextCellValue(classModel.teacherName)]);
    sheetObject.appendRow([TextCellValue('')]); // Empty row

    // Table Header
    sheetObject.appendRow([
      TextCellValue('Roll Number'),
      TextCellValue('Student Name'),
      TextCellValue('Total Classes'),
      TextCellValue('Present'),
      TextCellValue('Attendance %'),
      TextCellValue('Performance Index (%)'),
    ]);

    for (int i = 0; i < 6; i++) {
     var cell = sheetObject.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 5));
     cell.cellStyle = headerStyle;
    }

    // Data Rows
    for (var r in reports) {
      sheetObject.appendRow([
        TextCellValue(r.rollNumber),
        TextCellValue(r.studentName),
        IntCellValue(r.totalClasses),
        IntCellValue(r.classesPresent),
        TextCellValue('${r.attendancePercentage.toStringAsFixed(1)}%'),
        TextCellValue('${r.averageMarks.toStringAsFixed(1)}%'),
      ]);
    }

    try {
      debugPrint('🚀 Starting Excel Export...');
      debugPrint('📊 Reports count: ${reports.length}');
      debugPrint('📍 Class: ${classModel.subjectCode}');
      
      final bytes = excel.encode();
      if (bytes != null) {
        final directory = await getApplicationDocumentsDirectory();
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final fileName = 'Report_${classModel.subjectCode}_$timestamp.xlsx';
        final file = File('${directory.path}/$fileName');
        
        debugPrint('💾 Saving to: ${file.path}');
        await file.writeAsBytes(bytes);
        debugPrint('✅ Excel Saved Successfully!');
        return file.path;
      } else {
        throw Exception('Failed to encode Excel file (bytes were null)');
      }
    } catch (e) {
      debugPrint('❌ Excel Export Error: $e');
      rethrow;
    }
  }

  /// Generates and shows PDF print/preview dialog
  static Future<void> exportToPDF({
    required ClassModel classModel,
    required List<StudentReportData> reports,
  }) async {
    if (reports.isEmpty) {
      throw Exception('Cannot export an empty report.');
    }

    try {
      final pdf = pw.Document();
      // Explicitly define fonts to avoid platform-level font finding issues on Windows
      final font = pw.Font.helvetica();
      final fontBold = pw.Font.helveticaBold();
      final baseStyle = pw.TextStyle(font: font);
      final boldStyle = pw.TextStyle(font: fontBold);

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (pw.Context context) => pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('SAAPMS Academic Report', 
                      style: boldStyle.copyWith(fontSize: 22, color: PdfColors.blue900)),
                    pw.Text('Generated on: ${DateTime.now().toString().substring(0, 16)}', 
                      style: baseStyle.copyWith(color: PdfColors.grey700, fontSize: 10)),
                  ],
                ),
                pw.Container(width: 40, height: 40, color: PdfColors.blueGrey100, child: pw.Center(child: pw.Text('LOGO', style: baseStyle.copyWith(fontSize: 8)))),
              ],
            ),
          ),
          footer: (pw.Context context) => pw.Footer(
            margin: const pw.EdgeInsets.only(top: 20),
            title: pw.Text(
              'SAAPMS Report - ${classModel.subjectCode ?? "N/A"} - Page ${context.pageNumber}',
              style: baseStyle.copyWith(color: PdfColors.grey500, fontSize: 9),
            ),
          ),
          build: (pw.Context context) {
            return [
              pw.SizedBox(height: 20),
              // Class Info
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(color: PdfColors.grey100, borderRadius: pw.BorderRadius.circular(8)),
                child: pw.Column(
                  children: [
                    _pdfRow('Subject:', '${classModel.subjectName ?? "N/A"} (${classModel.subjectCode ?? "N/A"})', boldStyle, baseStyle),
                    _pdfRow('Semester:', classModel.semesterName ?? "N/A", boldStyle, baseStyle),
                    _pdfRow('Teacher:', classModel.teacherName ?? "N/A", boldStyle, baseStyle),
                    if (classModel.section != null) _pdfRow('Section:', classModel.section ?? "N/A", boldStyle, baseStyle),
                  ]
                )
              ),
              pw.SizedBox(height: 30),

              // Table
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  // Header
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.blue900),
                    children: [
                      _cell('Roll No', style: boldStyle.copyWith(color: PdfColors.white)),
                      _cell('Name', style: boldStyle.copyWith(color: PdfColors.white)),
                      _cell('Attn %', style: boldStyle.copyWith(color: PdfColors.white)),
                      _cell('Marks %', style: boldStyle.copyWith(color: PdfColors.white)),
                    ],
                  ),
                  // Data
                  ...reports.map((r) => pw.TableRow(
                    children: [
                      _cell(r.rollNumber ?? 'N/A', style: baseStyle),
                      _cell(r.studentName ?? 'Unknown', style: baseStyle),
                      _cell('${(r.attendancePercentage ?? 0).toStringAsFixed(1)}%', style: baseStyle),
                      _cell('${(r.averageMarks ?? 0).toStringAsFixed(1)}%', style: baseStyle),
                    ],
                  )),
                ],
              ),
            ];
          },
        ),
      );

      debugPrint('🚀 Starting PDF Export Layout...');
      await Printing.layoutPdf(onLayout: (PdfPageFormat format) async {
        debugPrint('📄 Generating PDF bytes...');
        final data = await pdf.save();
        debugPrint('✅ PDF Bytes Generated (${data.length} bytes)');
        return data;
      });
    } catch (e) {
      debugPrint('❌ PDF Export Error: $e');
      rethrow;
    }
  }

  static pw.Widget _pdfRow(String label, String value, pw.TextStyle labelStyle, pw.TextStyle valueStyle) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        children: [
          pw.SizedBox(width: 80, child: pw.Text(label, style: labelStyle.copyWith(fontSize: 10))),
          pw.Expanded(child: pw.Text(value, style: valueStyle.copyWith(fontSize: 10))),
        ],
      ),
    );
  }

  static pw.Widget _cell(String text, {pw.TextStyle? style}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: style ?? const pw.TextStyle(fontSize: 10),
      ),
    );
  }
}
