import 'dart:io';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../models/models.dart';

class ExportService {
  static Future<void> exportToExcel(
    List<TransactionModel> transactions,
    Map<String, AccountModel> accountsMap,
    Map<String, CategoryModel> categoriesMap,
  ) async {
    final excel = Excel.createExcel();
    final sheet = excel['كشف الحساب'];
    excel.delete('Sheet1');

    sheet.appendRow([
      TextCellValue('التاريخ'),
      TextCellValue('الحساب'),
      TextCellValue('التصنيف'),
      TextCellValue('النوع'),
      TextCellValue('المبلغ'),
      TextCellValue('البيان'),
    ]);

    final df = DateFormat('yyyy-MM-dd HH:mm');
    for (final tx in transactions) {
      sheet.appendRow([
        TextCellValue(df.format(DateTime.fromMillisecondsSinceEpoch(tx.transactionDate))),
        TextCellValue(accountsMap[tx.accountId]?.name ?? '-'),
        TextCellValue(categoriesMap[tx.categoryId]?.title ?? '-'),
        TextCellValue(tx.type == 'IN' ? 'دخل / له' : 'مصروف / عليه'),
        DoubleCellValue(tx.amount),
        TextCellValue(tx.note),
      ]);
    }

    final bytes = excel.encode();
    if (bytes == null) return;

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/statement_${DateTime.now().millisecondsSinceEpoch}.xlsx');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([XFile(file.path)], text: 'كشف حساب Excel');
  }

  static Future<void> exportToPdf(
    List<TransactionModel> transactions,
    Map<String, AccountModel> accountsMap,
  ) async {
    final pdf = pw.Document();
    final df = DateFormat('yyyy-MM-dd');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(level: 0, text: 'Account Statement - AlMuhasib AlSagheer'),
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Account', 'Type', 'Amount', 'Note'],
            data: transactions.map((tx) {
              return [
                df.format(DateTime.fromMillisecondsSinceEpoch(tx.transactionDate)),
                accountsMap[tx.accountId]?.name ?? '-',
                tx.type,
                tx.amount.toStringAsFixed(2),
                tx.note,
              ];
            }).toList(),
          ),
        ],
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/statement_${DateTime.now().millisecondsSinceEpoch}.pdf');
    await file.writeAsBytes(await pdf.save());
    await Share.shareXFiles([XFile(file.path)], text: 'كشف حساب PDF');
  }
}
