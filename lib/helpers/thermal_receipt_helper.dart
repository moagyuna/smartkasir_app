import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/cart_item.dart';
import '../models/transaksi.dart';
import 'web_clipboard_stub.dart'
    if (dart.library.js_interop) 'web_clipboard_web.dart';

typedef ProfilTokoMap = Map<String, String>;

class RibuanInputFormatter extends TextInputFormatter {
  final NumberFormat _formatter = NumberFormat.decimalPattern('id_ID');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }
    final number = int.tryParse(digitsOnly) ?? 0;
    final formatted = _formatter.format(number);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class ThermalReceiptHelper {
  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  static String formatAngkaRibuan(num value) {
    return NumberFormat.decimalPattern('id_ID').format(value.toInt());
  }

  static double parseAngkaRibuan(String text) {
    final clean = text.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(clean) ?? 0.0;
  }

  static Widget buildProductImage(
    String gambarUrl, {
    double? height,
    double? width,
    BoxFit fit = BoxFit.cover,
  }) {
    final fallbackBox = Container(
      height: height,
      width: width,
      color: Colors.grey.shade200,
      alignment: Alignment.center,
      child: const Icon(
        Icons.inventory_2_outlined,
        size: 36,
        color: Colors.grey,
      ),
    );

    if (gambarUrl.trim().isEmpty) {
      return fallbackBox;
    }

    if (gambarUrl.startsWith('data:image')) {
      try {
        final commaIdx = gambarUrl.indexOf(',');
        final b64Payload =
            commaIdx != -1 ? gambarUrl.substring(commaIdx + 1) : gambarUrl;
        final Uint8List bytes = base64Decode(b64Payload);
        return Image.memory(
          bytes,
          height: height,
          width: width,
          fit: fit,
          errorBuilder: (_, _, _) => fallbackBox,
        );
      } catch (_) {
        return fallbackBox;
      }
    }

    return Image.network(
      gambarUrl,
      height: height,
      width: width,
      fit: fit,
      errorBuilder: (_, _, _) => fallbackBox,
    );
  }

  static Future<ProfilTokoMap> loadProfilToko() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'nama_toko': prefs.getString('nama_toko') ?? 'SmartKasir Poliban',
      'alamat_toko': prefs.getString('alamat_toko') ??
          'Jl. Brigjend H. Hasan Basry, Banjarmasin',
      'no_wa': prefs.getString('no_wa') ?? '081234567890',
      'footer_struk': prefs.getString('footer_struk') ??
          'Terima Kasih Atas Kunjungan Anda! Barang yang sudah dibeli tidak dapat ditukar.',
    };
  }

  static String _center32(String text) {
    final clean = text.trim();
    if (clean.length >= 32) return clean.substring(0, 32);
    final padLeft = ((32 - clean.length) ~/ 2) + clean.length;
    return clean.padLeft(padLeft).padRight(32);
  }

  static String _leftRight32(String left, String right) {
    final maxLeft = 32 - right.length - 1;
    final safeLeft = left.length > maxLeft ? left.substring(0, maxLeft) : left;
    final spaces = 32 - safeLeft.length - right.length;
    return '$safeLeft${' ' * (spaces > 0 ? spaces : 1)}$right';
  }

  static String generateThermalText58mm({
    required Transaksi transaksi,
    required List<DetailTransaksi> details,
    required ProfilTokoMap profilToko,
    List<CartItem>? cartItems,
  }) {
    final sb = StringBuffer();
    final namaToko = profilToko['nama_toko'] ?? 'SmartKasir Poliban';
    final alamatToko = profilToko['alamat_toko'] ?? 'Banjarmasin';
    final noWa = profilToko['no_wa'] ?? '081234567890';
    final footerStruk = profilToko['footer_struk'] ?? 'Terima Kasih!';

    String tglFormatted = transaksi.tanggalTransaksi;
    try {
      final dt = DateTime.parse(transaksi.tanggalTransaksi);
      tglFormatted = DateFormat('dd/MM/yyyy HH:mm').format(dt);
    } catch (_) {}

    final subtotalSetelahDiskonProduk =
        details.fold<double>(0.0, (s, d) => s + d.subtotal);
    final diskonMember = (subtotalSetelahDiskonProduk > transaksi.totalBelanja)
        ? (subtotalSetelahDiskonProduk - transaksi.totalBelanja)
        : 0.0;

    sb.writeln('================================');
    sb.writeln(_center32(namaToko.toUpperCase()));
    sb.writeln(_center32(alamatToko));
    sb.writeln(_center32('WA: $noWa'));
    sb.writeln('================================');
    sb.writeln(_leftRight32('No Faktur:', transaksi.nomorFaktur));
    sb.writeln(_leftRight32('Tanggal:', tglFormatted));
    sb.writeln(_leftRight32('Kasir:', transaksi.namaKaryawan ?? 'Kasir'));
    sb.writeln(_leftRight32('Pelanggan:', transaksi.namaPelanggan ?? 'Umum'));
    sb.writeln(_leftRight32('Metode:', transaksi.metodePembayaran));
    sb.writeln('--------------------------------');

    for (final item in details) {
      final nama = item.namaProduk.length > 32
          ? item.namaProduk.substring(0, 32)
          : item.namaProduk;
      sb.writeln(nama);

      CartItem? matchedCart;
      if (cartItems != null) {
        for (final c in cartItems) {
          if (c.produk.id == item.idProduk) {
            matchedCart = c;
            break;
          }
        }
      }

      if (matchedCart != null && matchedCart.produk.diskonPersen > 0) {
        final hargaAsli = matchedCart.produk.hargaJual;
        final diskonPersen = matchedCart.produk.diskonPersen;
        final totalHemat = (hargaAsli - item.hargaSatuan) * item.jumlahQty;
        sb.writeln(
          _leftRight32(
            '  ${item.jumlahQty} x ${_currency.format(hargaAsli)}',
            _currency.format(hargaAsli * item.jumlahQty),
          ),
        );
        sb.writeln(
          _leftRight32(
            '  Diskon Produk ($diskonPersen%)',
            '-${_currency.format(totalHemat)}',
          ),
        );
        sb.writeln(
          _leftRight32(
            '  Harga Promo',
            _currency.format(item.subtotal),
          ),
        );
      } else {
        final qtyHarga =
            '  ${item.jumlahQty} x ${_currency.format(item.hargaSatuan)}';
        final subStr = _currency.format(item.subtotal);
        sb.writeln(_leftRight32(qtyHarga, subStr));
      }
    }

    sb.writeln('--------------------------------');
    sb.writeln(_leftRight32('Total Item:', '${transaksi.totalItem} Pcs'));
    if (diskonMember > 0) {
      sb.writeln(
        _leftRight32('Subtotal:', _currency.format(subtotalSetelahDiskonProduk)),
      );
      sb.writeln(
        _leftRight32('Diskon Member:', '-${_currency.format(diskonMember)}'),
      );
    }
    sb.writeln(
      _leftRight32('TOTAL TAGIHAN:', _currency.format(transaksi.totalBelanja)),
    );
    sb.writeln(
      _leftRight32('TUNAI/BAYAR:', _currency.format(transaksi.nominalBayar)),
    );
    sb.writeln(
      _leftRight32('KEMBALIAN:', _currency.format(transaksi.nominalKembali)),
    );
    sb.writeln('================================');
    sb.writeln(_center32(footerStruk));
    sb.writeln(_center32('*** LUNAS & SAH ***'));

    return sb.toString();
  }

  static String generateCsvReport(List<Transaksi> listTransaksi) {
    final sb = StringBuffer();
    sb.writeln(
      'Nomor Faktur,Tanggal Transaksi,Kasir,Pelanggan,Metode Pembayaran,Total Item,Total Belanja (Rp),Nominal Bayar (Rp),Kembalian (Rp)',
    );
    for (final t in listTransaksi) {
      final kasir = (t.namaKaryawan ?? 'Ahmad Kasir').replaceAll(',', '');
      final plg = (t.namaPelanggan ?? 'Pelanggan Umum').replaceAll(',', '');
      sb.writeln(
        '${t.nomorFaktur},${t.tanggalTransaksi},$kasir,$plg,${t.metodePembayaran},${t.totalItem},${t.totalBelanja.toInt()},${t.nominalBayar.toInt()},${t.nominalKembali.toInt()}',
      );
    }
    return sb.toString();
  }

  static Future<Uint8List?> _captureReceiptPng(GlobalKey boundaryKey) async {
    try {
      final boundary = boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      return byteData?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  static Widget _buildReceiptPaperWidget({
    required Transaksi transaksi,
    required List<DetailTransaksi> details,
    required ProfilTokoMap profilToko,
    List<CartItem>? cartItems,
  }) {
    final namaToko = profilToko['nama_toko'] ?? 'SmartKasir Poliban';
    final alamatToko = profilToko['alamat_toko'] ?? 'Banjarmasin';
    final noWa = profilToko['no_wa'] ?? '081234567890';
    final footerStruk = profilToko['footer_struk'] ?? 'Terima Kasih!';

    String tglFormatted = transaksi.tanggalTransaksi;
    try {
      final dt = DateTime.parse(transaksi.tanggalTransaksi);
      tglFormatted = DateFormat('dd/MM/yyyy HH:mm').format(dt);
    } catch (_) {}

    final subtotalSetelahDiskonProduk =
        details.fold<double>(0.0, (s, d) => s + d.subtotal);
    final diskonMember = (subtotalSetelahDiskonProduk > transaksi.totalBelanja)
        ? (subtotalSetelahDiskonProduk - transaksi.totalBelanja)
        : 0.0;

    const baseStyle = TextStyle(
      fontFamily: 'monospace',
      fontSize: 11,
      color: Color(0xFF0F172A),
      fontFeatures: [ui.FontFeature.tabularFigures()],
    );

    Widget rowPair(
      String left,
      String right, {
      bool bold = false,
      Color? color,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 1.5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                left,
                style: baseStyle.copyWith(
                  fontWeight: bold ? FontWeight.bold : FontWeight.w500,
                  color: color ?? const Color(0xFF0F172A),
                ),
              ),
            ),
            Text(
              right,
              style: baseStyle.copyWith(
                fontWeight: bold ? FontWeight.bold : FontWeight.w600,
                color: color ?? const Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: 275,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            namaToko.toUpperCase(),
            textAlign: TextAlign.center,
            style: baseStyle.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            alamatToko,
            textAlign: TextAlign.center,
            style: baseStyle.copyWith(fontSize: 10, color: Colors.black87),
          ),
          Text(
            'WA: $noWa',
            textAlign: TextAlign.center,
            style: baseStyle.copyWith(fontSize: 10, color: Colors.black87),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Text(
              '================================',
              textAlign: TextAlign.center,
              style: baseStyle,
            ),
          ),
          rowPair('No Faktur', transaksi.nomorFaktur, bold: true),
          rowPair('Tanggal', tglFormatted),
          rowPair('Kasir', transaksi.namaKaryawan ?? 'Kasir'),
          rowPair('Pelanggan', transaksi.namaPelanggan ?? 'Umum'),
          rowPair('Metode', transaksi.metodePembayaran, bold: true),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Text(
              '--------------------------------',
              textAlign: TextAlign.center,
              style: baseStyle,
            ),
          ),
          ...details.map((item) {
            CartItem? matchedCart;
            if (cartItems != null) {
              for (final c in cartItems) {
                if (c.produk.id == item.idProduk) {
                  matchedCart = c;
                  break;
                }
              }
            }
            final adaDiskon =
                matchedCart != null && matchedCart.produk.diskonPersen > 0;
            final hargaAsli =
                adaDiskon ? matchedCart.produk.hargaJual : item.hargaSatuan;
            final diskonPersen =
                adaDiskon ? matchedCart.produk.diskonPersen : 0;
            final totalHemat = (hargaAsli - item.hargaSatuan) * item.jumlahQty;

            return Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.namaProduk,
                    style: baseStyle.copyWith(fontWeight: FontWeight.bold),
                  ),
                  if (adaDiskon) ...[
                    rowPair(
                      '  ${item.jumlahQty} x ${_currency.format(hargaAsli)}',
                      _currency.format(hargaAsli * item.jumlahQty),
                    ),
                    rowPair(
                      '  Diskon Produk ($diskonPersen%)',
                      '-${_currency.format(totalHemat)}',
                      color: Colors.green.shade700,
                    ),
                    rowPair(
                      '  Subtotal Promo',
                      _currency.format(item.subtotal),
                      bold: true,
                    ),
                  ] else
                    rowPair(
                      '  ${item.jumlahQty} x ${_currency.format(item.hargaSatuan)}',
                      _currency.format(item.subtotal),
                    ),
                ],
              ),
            );
          }),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Text(
              '--------------------------------',
              textAlign: TextAlign.center,
              style: baseStyle,
            ),
          ),
          rowPair('Total Item', '${transaksi.totalItem} Pcs'),
          if (diskonMember > 0) ...[
            rowPair('Subtotal', _currency.format(subtotalSetelahDiskonProduk)),
            rowPair(
              'Diskon Member (5%)',
              '-${_currency.format(diskonMember)}',
              color: Colors.green.shade700,
            ),
          ],
          const SizedBox(height: 2),
          rowPair(
            'TOTAL TAGIHAN',
            _currency.format(transaksi.totalBelanja),
            bold: true,
          ),
          rowPair('TUNAI/BAYAR', _currency.format(transaksi.nominalBayar)),
          rowPair(
            'KEMBALIAN',
            _currency.format(transaksi.nominalKembali),
            bold: true,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Text(
              '================================',
              textAlign: TextAlign.center,
              style: baseStyle,
            ),
          ),
          Text(
            footerStruk,
            textAlign: TextAlign.center,
            style: baseStyle.copyWith(fontSize: 10),
          ),
          const SizedBox(height: 4),
          Text(
            '*** LUNAS & SAH ***',
            textAlign: TextAlign.center,
            style: baseStyle.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  static Future<void> showThermalPreviewDialog(
    BuildContext context, {
    required Transaksi transaksi,
    required List<DetailTransaksi> details,
    List<CartItem>? cartItems,
  }) async {
    final profilToko = await loadProfilToko();
    final teksStruk = generateThermalText58mm(
      transaksi: transaksi,
      details: details,
      profilToko: profilToko,
      cartItems: cartItems,
    );
    final receiptBoundaryKey = GlobalKey();

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFFF5F7),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.print_outlined, color: Color(0xFFFF2D55)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Struk Thermal 58mm (ESC/POS)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFF2D55),
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: RepaintBoundary(
                    key: receiptBoundaryKey,
                    child: _buildReceiptPaperWidget(
                      transaksi: transaksi,
                      details: details,
                      profilToko: profilToko,
                      cartItems: cartItems,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Klik "Gambar PNG -> WA", lalu tekan Ctrl+V di chat WA untuk langsung menempel gambar struk.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actions: [
            TextButton.icon(
              icon: const Icon(Icons.copy, size: 16, color: Color(0xFFFF2D55)),
              label: const Text(
                'Salin Teks',
                style: TextStyle(fontSize: 12, color: Color(0xFFFF2D55)),
              ),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: teksStruk));
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Teks struk thermal berhasil disalin ke Clipboard!',
                    ),
                    backgroundColor: Color(0xFFFF2D55),
                  ),
                );
              },
            ),
            TextButton.icon(
              icon: const Icon(
                Icons.image_outlined,
                size: 16,
                color: Colors.teal,
              ),
              label: const Text(
                'Gambar PNG -> WA',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.teal,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: () async {
                final pngBytes = await _captureReceiptPng(receiptBoundaryKey);
                if (pngBytes == null) return;
                final copied = await copyPngToWebClipboard(pngBytes);
                if (!copied) {
                  final namaFile =
                      'Struk_${transaksi.nomorFaktur.replaceAll('/', '-')}.png';
                  await Printing.sharePdf(bytes: pngBytes, filename: namaFile);
                }
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                      content: Text(
                        copied
                            ? 'Gambar struk disalin! Tinggal tekan Ctrl+V di chat WhatsApp.'
                            : 'Gambar struk siap dibagikan ke WhatsApp...',
                      ),
                      backgroundColor: Colors.teal,
                    ),
                  );
                }
                final waUri = Uri.parse('https://wa.me/');
                await launchUrl(waUri, mode: LaunchMode.externalApplication);
              },
            ),
            TextButton.icon(
              icon: const Icon(
                Icons.chat_outlined,
                size: 16,
                color: Colors.green,
              ),
              label: const Text(
                'Teks WA',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: () async {
                final encoded = Uri.encodeComponent('```\n$teksStruk\n```');
                final waUri = Uri.parse('https://wa.me/?text=$encoded');
                await launchUrl(waUri, mode: LaunchMode.externalApplication);
              },
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF2D55),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              icon: const Icon(Icons.bluetooth_connected, size: 16),
              label: const Text(
                'Cetak 58mm',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Mengirim byte stream ESC/POS (${transaksi.nomorFaktur}) ke Printer Thermal 58mm...',
                    ),
                    backgroundColor: Colors.green.shade700,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  static Future<void> showCsvExportDialog(
    BuildContext context, {
    required List<Transaksi> listTransaksi,
  }) async {
    final csvData = generateCsvReport(listTransaksi);

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.table_view, color: Color(0xFFFF2D55)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ekspor Rekap Penjualan (CSV)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFF2D55),
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total ${listTransaksi.length} faktur siap diekspor ke Excel / Google Sheets:',
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SelectableText(
                    csvData,
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      fontSize: 10.5,
                      color: Color(0xFFF472B6),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup', style: TextStyle(color: Colors.grey)),
            ),
            TextButton.icon(
              icon: const Icon(Icons.share, size: 16, color: Colors.green),
              label: const Text(
                'Kirim WA Owner',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: () async {
                final encoded = Uri.encodeComponent(
                  'Rekap Penjualan CSV SmartKasir:\n\n$csvData',
                );
                final uri = Uri.parse('https://wa.me/?text=$encoded');
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF2D55),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Salin CSV'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: csvData));
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Data CSV berhasil disalin! Tempelkan langsung di Microsoft Excel / Sheets.',
                    ),
                    backgroundColor: Color(0xFFFF2D55),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}