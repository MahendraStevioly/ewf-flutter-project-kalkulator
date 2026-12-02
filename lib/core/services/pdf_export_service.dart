import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../features/pivot_point/data/datasources/pivot_point_local_data_source.dart';
import '../../features/pivot_point/domain/entities/market_data.dart';
import '../database/database_helper.dart';

/// Service untuk mengekspor Data Historis (Gold, Hang Seng/HKK, Nikkei/JPK) ke PDF
/// dengan fitur preview & print terlebih dahulu.
class PdfExportService {
  PdfExportService._();

  static String _symbolLabel(String symbol) {
    switch (symbol) {
      case 'Gold':
        return 'Gold (LGD)';
      case 'Hang Seng':
        return 'Hang Seng (HKK)';
      case 'Nikkei':
        return 'Nikkei (JPK)';
      default:
        return symbol;
    }
  }

  /// Mengambil seluruh data historis untuk [symbol] dari SQLite (fallback ke [fallbackData]
  /// jika SQLite kosong) lalu membuka preview/print PDF.
  static Future<void> previewAndPrintMarketHistory({
    required String symbol,
    List<MarketData> fallbackData = const [],
  }) async {
    final localDataSource = PivotPointLocalDataSourceImpl(
      DatabaseHelper.instance,
    );
    List<MarketData> allData = await localDataSource.getMarketDataBySymbol(
      symbol,
      limit: 500,
      offset: 0,
    );

    if (allData.isEmpty) {
      allData = fallbackData;
    }

    final displayTitle = _symbolLabel(symbol);
    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final printedAt =
        '${now.day.toString().padLeft(2, '0')} ${months[now.month - 1]} ${now.year}, '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'DATA HISTORIS HARIAN',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#0F172A'),
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Instrumen: $displayTitle',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#F7941D'),
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'PT Equityworld Futures',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#334155'),
                      ),
                    ),
                    pw.Text(
                      'Dicetak: $printedAt WIB',
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        color: PdfColor.fromHex('#64748B'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 8),
            pw.Divider(color: PdfColor.fromHex('#CBD5E1'), thickness: 1),
            pw.SizedBox(height: 8),
          ],
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Sumber: Newsmaker • EWF Utility',
                style: pw.TextStyle(
                  fontSize: 8,
                  color: PdfColor.fromHex('#94A3B8'),
                ),
              ),
              pw.Text(
                'Halaman ${context.pageNumber} dari ${context.pagesCount}',
                style: pw.TextStyle(
                  fontSize: 8,
                  color: PdfColor.fromHex('#64748B'),
                ),
              ),
            ],
          ),
        ),
        build: (context) {
          if (allData.isEmpty) {
            return [
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 24),
                child: pw.Text(
                  'Belum ada data historis yang tersedia untuk instrumen ini.',
                  style: pw.TextStyle(
                    fontSize: 11,
                    color: PdfColor.fromHex('#64748B'),
                  ),
                ),
              ),
            ];
          }

          return [
            pw.TableHelper.fromTextArray(
              headers: const ['No', 'Tanggal', 'Open', 'High', 'Low', 'Close'],
              data: List<List<String>>.generate(allData.length, (i) {
                final item = allData[i];
                return [
                  '${i + 1}',
                  item.date,
                  item.open.toStringAsFixed(2),
                  item.high.toStringAsFixed(2),
                  item.low.toStringAsFixed(2),
                  item.close.toStringAsFixed(2),
                ];
              }),
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 9.5,
                color: PdfColors.white,
              ),
              headerDecoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#1E293B'),
              ),
              cellStyle: pw.TextStyle(
                fontSize: 9,
                color: PdfColor.fromHex('#0F172A'),
              ),
              oddRowDecoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#F8FAFC'),
              ),
              cellAlignment: pw.Alignment.centerRight,
              cellAlignments: {
                0: pw.Alignment.center,
                1: pw.Alignment.centerLeft,
              },
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 6,
              ),
              border: pw.TableBorder.all(
                color: PdfColor.fromHex('#E2E8F0'),
                width: 0.5,
              ),
            ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      name: 'Data_Historis_${symbol.replaceAll(' ', '_')}.pdf',
      onLayout: (PdfPageFormat format) async => doc.save(),
    );
  }
}
