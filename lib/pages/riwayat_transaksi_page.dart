// Layar Riwayat Penjualan & Rekapitulasi Omzet Kasir SmartKasir
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../helpers/database_helper.dart';
import '../helpers/struk_pdf_helper.dart';
import '../models/transaksi.dart';

class RiwayatTransaksiPage extends StatefulWidget {
  const RiwayatTransaksiPage({super.key});

  @override
  State<RiwayatTransaksiPage> createState() => _RiwayatTransaksiPageState();
}

class _RiwayatTransaksiPageState extends State<RiwayatTransaksiPage> {
  // Format mata uang Rupiah
  final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  // Future daftar transaksi dan ringkasan omzet
  late Future<List<Transaksi>> _transaksiFuture;
  late Future<Map<String, dynamic>> _omzetFuture;

  @override
  void initState() {
    super.initState();
    _muatDataRiwayat();
  }

  // Memuat data transaksi dan ringkasan omzet hari ini dari SQLite
  void _muatDataRiwayat() {
    setState(() {
      _transaksiFuture = DatabaseHelper.instance.getAllTransaksi();
      _omzetFuture = DatabaseHelper.instance.getRingkasanOmzetHariIni();
    });
  }

  // Membuka modal dialog rincian barang belanjaan pada suatu faktur
  void _tampilkanDetailTransaksi(Transaksi trx) async {
    final details = await DatabaseHelper.instance.getDetailTransaksi(trx.id!);
    if (!mounted) return;

    final subtotal = details.fold<double>(0.0, (sum, d) => sum + d.subtotal);
    final diskonMember = (trx.idPelanggan != null && subtotal > trx.totalBelanja)
        ? (subtotal - trx.totalBelanja)
        : 0.0;
    final tanggalTrx = DateTime.tryParse(trx.tanggalTransaksi) ?? DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              const Icon(Icons.receipt_long, color: Color(0xFFFF2D55)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  trx.nomorFaktur,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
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
                // Info Metadata Transaksi
                Text(
                  'Waktu: ${_formatTanggal(trx.tanggalTransaksi)}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                Text(
                  'Kasir: ${trx.namaKaryawan ?? "Kasir"}',
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  'Pelanggan: ${trx.namaPelanggan ?? "Pelanggan Umum"}',
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  'Metode: ${trx.metodePembayaran}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Divider(height: 20),

                // Rincian Daftar Barang
                const Text(
                  'Rincian Belanja:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 8),
                ...details.map(
                  (d) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                d.namaProduk,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${_currency.format(d.hargaSatuan)} x ${d.jumlahQty}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _currency.format(d.subtotal),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 20),

                // Ringkasan Pembayaran
                if (diskonMember > 0) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Subtotal:', style: TextStyle(fontSize: 12)),
                      Text(
                        _currency.format(subtotal),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Diskon Member (5%):',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '-${_currency.format(diskonMember)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Tagihan:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      _currency.format(trx.totalBelanja),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFFF2D55),
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Nominal Bayar:', style: TextStyle(fontSize: 12)),
                    Text(
                      _currency.format(trx.nominalBayar),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Kembalian:', style: TextStyle(fontSize: 12)),
                    Text(
                      _currency.format(trx.nominalKembali),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFFF2D55),
                side: const BorderSide(color: Color(0xFFFF2D55)),
              ),
              icon: const Icon(Icons.picture_as_pdf, size: 18),
              label: const Text('Simpan PDF'),
              onPressed: () async {
                try {
                  await StrukPdfHelper.unduhStrukPdf(
                    nomorFaktur: trx.nomorFaktur,
                    tanggal: tanggalTrx,
                    namaKasir: trx.namaKaryawan ?? 'Kasir',
                    namaPelanggan: trx.namaPelanggan ?? 'Pelanggan Umum',
                    metodePembayaran: trx.metodePembayaran,
                    items: details,
                    subtotal: subtotal,
                    diskonMember: diskonMember,
                    totalBelanja: trx.totalBelanja,
                    nominalBayar: trx.nominalBayar,
                    nominalKembali: trx.nominalKembali,
                  );
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Gagal ekspor PDF: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFFF2D55),
                side: const BorderSide(color: Color(0xFFFF2D55)),
              ),
              icon: const Icon(Icons.print, size: 18),
              label: const Text('Cetak'),
              onPressed: () async {
                try {
                  await StrukPdfHelper.cetakStrukPdf(
                    nomorFaktur: trx.nomorFaktur,
                    tanggal: tanggalTrx,
                    namaKasir: trx.namaKaryawan ?? 'Kasir',
                    namaPelanggan: trx.namaPelanggan ?? 'Pelanggan Umum',
                    metodePembayaran: trx.metodePembayaran,
                    items: details,
                    subtotal: subtotal,
                    diskonMember: diskonMember,
                    totalBelanja: trx.totalBelanja,
                    nominalBayar: trx.nominalBayar,
                    nominalKembali: trx.nominalKembali,
                  );
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Gagal mencetak PDF: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'Tutup',
                style: TextStyle(color: Color(0xFFFF2D55)),
              ),
            ),
          ],
        );
      },
    );
  }

  // Format string ISO 8601 ke tanggal manusiawi
  String _formatTanggal(String isoString) {
    try {
      final dt = DateTime.parse(isoString);
      return DateFormat('dd MMM yyyy, HH:mm').format(dt);
    } catch (_) {
      return isoString;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Riwayat Penjualan & Laporan',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFFFF2D55),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan Laporan',
            onPressed: _muatDataRiwayat,
          ),
        ],
      ),
      body: RefreshIndicator(
        color: const Color(0xFFFF2D55),
        onRefresh: () async => _muatDataRiwayat(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. BANNER RINGKASAN OMZET HARI INI (NUANSA PINK)
              FutureBuilder<Map<String, dynamic>>(
                future: _omzetFuture,
                builder: (context, snapshot) {
                  final omzet = snapshot.data?['total_omzet'] ?? 0.0;
                  final totalTrx = snapshot.data?['total_transaksi'] ?? 0;
                  final totalItem = snapshot.data?['total_item_terjual'] ?? 0;

                  return Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF2D55), Color(0xFFFF6080)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x4DFF2D55),
                          blurRadius: 8,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Omzet Penjualan Hari Ini',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  DateFormat('dd MMMM yyyy')
                                      .format(DateTime.now()),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _currency.format(omzet),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Divider(color: Colors.white24, height: 24),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Total Transaksi',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                      ),
                                    ),
                                    Text(
                                      '$totalTrx Faktur',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Produk Terjual',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                      ),
                                    ),
                                    Text(
                                      '$totalItem Pcs',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),

              // 2. JUDUL DAFTAR TRANSAKSI
              const Text(
                'Daftar Faktur Transaksi',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFFF2D55),
                ),
              ),
              const SizedBox(height: 10),

              // 3. DAFTAR KARTU FAKTUR DARI SQLITE
              FutureBuilder<List<Transaksi>>(
                future: _transaksiFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(
                          color: Color(0xFFFF2D55),
                        ),
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Text('Terjadi kesalahan: ${snapshot.error}'),
                    );
                  }

                  final daftar = snapshot.data ?? [];
                  if (daftar.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: Column(
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 60,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Belum ada transaksi tercatat',
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: daftar.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final trx = daftar[index];
                      final isTunai = trx.metodePembayaran == 'TUNAI';

                      return Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: Color(0xFFFFE4E6)),
                        ),
                        color: Colors.white,
                        child: ListTile(
                          onTap: () => _tampilkanDetailTransaksi(trx),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: CircleAvatar(
                            backgroundColor:
                                const Color(0xFFFF2D55).withValues(alpha: 0.1),
                            child: const Icon(
                              Icons.point_of_sale,
                              color: Color(0xFFFF2D55),
                            ),
                          ),
                          title: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  trx.nomorFaktur,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: isTunai
                                      ? Colors.green.shade50
                                      : const Color(0xFFFFEAEA),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  trx.metodePembayaran,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: isTunai
                                        ? Colors.green.shade800
                                        : const Color(0xFFFF2D55),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                '${_formatTanggal(trx.tanggalTransaksi)} • ${trx.totalItem} Item',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                              Text(
                                'Kasir: ${trx.namaKaryawan ?? "Ahmad"} | Member: ${trx.namaPelanggan ?? "Umum"}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _currency.format(trx.totalBelanja),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFFF2D55),
                                  fontSize: 13,
                                ),
                              ),
                              const Text(
                                'Lihat Detail >',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFFFF2D55),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
