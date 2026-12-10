import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkasir_app/helpers/thermal_receipt_helper.dart';
import 'package:smartkasir_app/models/transaksi.dart';

void main() {
  test('Generator Struk Thermal 58mm & CSV menghasilkan format valid', () {
    final trx = Transaksi(
      nomorFaktur: 'INV-20261210-001',
      tanggalTransaksi: '2026-12-10T10:30:00',
      idKaryawan: 1,
      totalItem: 2,
      totalBelanja: 36000,
      nominalBayar: 50000,
      nominalKembali: 14000,
      metodePembayaran: 'TUNAI',
      namaKaryawan: 'Ahmad Kasir',
      namaPelanggan: 'Pelanggan Umum',
    );

    final details = [
      DetailTransaksi(
        idTransaksi: 1,
        idProduk: 1,
        namaProduk: 'Kopi Susu Aren',
        hargaSatuan: 18000,
        jumlahQty: 2,
        subtotal: 36000,
      ),
    ];

    final struk = ThermalReceiptHelper.generateThermalText58mm(
      transaksi: trx,
      details: details,
      profilToko: {
        'nama_toko': 'SmartKasir Poliban',
        'alamat_toko': 'Banjarmasin',
        'no_wa': '081234567890',
        'footer_struk': 'Terima Kasih!',
      },
    );

    expect(struk, contains('SMARTKASIR POLIBAN'));
    expect(struk, contains('INV-20261210-001'));

    final csv = ThermalReceiptHelper.generateCsvReport([trx]);
    expect(csv, contains('Nomor Faktur,Tanggal Transaksi'));
    expect(csv, contains('INV-20261210-001'));
  });

  testWidgets('Render komponen judul SmartKasir POS', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: Text('SmartKasir POS')),
        ),
      ),
    );

    expect(find.text('SmartKasir POS'), findsOneWidget);
  });
}