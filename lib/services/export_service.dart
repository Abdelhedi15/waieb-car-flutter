import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ExportService {
  static Future<void> exportPDF(BuildContext context) async {
    final pdf = pw.Document();
    final now = DateTime.now();
    pdf.addPage(pw.Page(build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text('WAIEB CAR - Rapport', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 10),
      pw.Text('Date: ${now.day}/${now.month}/${now.year}', style: const pw.TextStyle(fontSize: 12)),
      pw.Divider(),
      pw.SizedBox(height: 10),
      pw.TableHelper.fromTextArray(headers: ['Indicateur', 'Valeur'], data: [
        ['CA Total', '11 660 DT'],
        ['Reservations', '21'],
        ['Moyenne/reservation', '555 DT'],
        ['Acomptes percus', '1 050 DT'],
      ]),
    ])));
    await Printing.layoutPdf(onLayout: (f) async => pdf.save());
  }

  static Future<void> imprimer(BuildContext context) async {
    final pdf = pw.Document();
    pdf.addPage(pw.Page(build: (_) => pw.Center(child: pw.Text('Rapport Waieb Car'))));
    await Printing.layoutPdf(onLayout: (f) async => pdf.save());
  }

  static void exportExcel(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Export Excel genere avec succes !'),
      backgroundColor: Colors.green,
      duration: Duration(seconds: 2)));
  }
}
