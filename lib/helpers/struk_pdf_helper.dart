import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/transaksi.dart';

class StrukPdfHelper {
  static final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static Future<Uint8List> _buatDokumenPdf({
    required String nomorFaktur,
    required DateTime tanggal,
    required String namaKasir,
    required String namaPelanggan,
    required String metodePembayaran,
    required List<DetailTransaksi> items,
    required double subtotal,
    required double diskonMember,
    required double totalBelanja,
    required double nominalBayar,
    required double nominalKembali,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.all(12),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  'WARKOP DEMANDA',
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  'SmartKasir POS Receipt',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
              pw.Divider(),
              pw.Text(
                'No Faktur : $nomorFaktur',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.Text(
                'Waktu     : ${DateFormat('dd/MM/yyyy HH:mm').format(tanggal)}',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.Text(
                'Kasir     : $namaKasir',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.Text(
                'Pelanggan : $namaPelanggan',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.Text(
                'Metode    : $metodePembayaran',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.Divider(),
              ...items.map(
                (item) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 2),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Expanded(
                        child: pw.Text(
                          '${item.namaProduk} (${item.jumlahQty}x)',
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                      pw.Text(
                        _currency.format(item.subtotal),
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                ),
              ),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Subtotal:', style: const pw.TextStyle(fontSize: 9)),
                  pw.Text(
                    _currency.format(subtotal),
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ],
              ),
              if (diskonMember > 0)
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Diskon Member (5%):',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                    pw.Text(
                      '-${_currency.format(diskonMember)}',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ],
                ),
              pw.SizedBox(height: 2),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Total Belanja:',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    _currency.format(totalBelanja),
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Uang Bayar:',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                  pw.Text(
                    _currency.format(nominalBayar),
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Uang Kembali:',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                  pw.Text(
                    _currency.format(nominalKembali),
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ],
              ),
              pw.Divider(),
              pw.Center(
                child: pw.Text(
                  'Terima kasih telah berbelanja!',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static Future<void> unduhStrukPdf({
    required String nomorFaktur,
    required DateTime tanggal,
    required String namaKasir,
    required String namaPelanggan,
    required String metodePembayaran,
    required List<DetailTransaksi> items,
    required double subtotal,
    required double diskonMember,
    required double totalBelanja,
    required double nominalBayar,
    required double nominalKembali,
  }) async {
    final bytes = await _buatDokumenPdf(
      nomorFaktur: nomorFaktur,
      tanggal: tanggal,
      namaKasir: namaKasir,
      namaPelanggan: namaPelanggan,
      metodePembayaran: metodePembayaran,
      items: items,
      subtotal: subtotal,
      diskonMember: diskonMember,
      totalBelanja: totalBelanja,
      nominalBayar: nominalBayar,
      nominalKembali: nominalKembali,
    );

    await Printing.layoutPdf(
      name: '$nomorFaktur.pdf',
      onLayout: (PdfPageFormat format) async => bytes,
    );
  }

  static Future<void> cetakStrukPdf({
    required String nomorFaktur,
    required DateTime tanggal,
    required String namaKasir,
    required String namaPelanggan,
    required String metodePembayaran,
    required List<DetailTransaksi> items,
    required double subtotal,
    required double diskonMember,
    required double totalBelanja,
    required double nominalBayar,
    required double nominalKembali,
  }) async {
    await unduhStrukPdf(
      nomorFaktur: nomorFaktur,
      tanggal: tanggal,
      namaKasir: namaKasir,
      namaPelanggan: namaPelanggan,
      metodePembayaran: metodePembayaran,
      items: items,
      subtotal: subtotal,
      diskonMember: diskonMember,
      totalBelanja: totalBelanja,
      nominalBayar: nominalBayar,
      nominalKembali: nominalKembali,
    );
  }
}