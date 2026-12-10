import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../helpers/database_helper.dart';
import '../helpers/thermal_receipt_helper.dart';
import '../models/produk.dart';

class KasirPage extends StatefulWidget {
  const KasirPage({super.key});

  @override
  State<KasirPage> createState() => _KasirPageState();
}

class _KasirPageState extends State<KasirPage> {
  late Future<List<Produk>> _produkFuture;

  String _formatRupiah(double nominal) {
    final formatCurrency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatCurrency.format(nominal);
  }

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  void _muatData() {
    _produkFuture = DatabaseHelper.instance.getAllProduk();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Transaksi Kasir POS',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color(0xFFFF2D55),
      ),
      body: FutureBuilder<List<Produk>>(
        future: _produkFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFFF2D55)),
            );
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final produkList = snapshot.data ?? [];
          if (produkList.isEmpty) {
            return const Center(
              child: Text('Belum ada produk di database untuk kasir.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: produkList.length,
            itemBuilder: (context, index) {
              final produk = produkList[index];
              final adaDiskon = produk.diskonPersen > 0;
              final hargaAkhir = adaDiskon
                  ? produk.hargaJual * (1 - produk.diskonPersen / 100.0)
                  : produk.hargaJual;

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: ThermalReceiptHelper.buildProductImage(
                      produk.gambarUrl,
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          produk.nama,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (adaDiskon)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF2D55),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '-${produk.diskonPersen}%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Stok: ${produk.stok} | ${_formatRupiah(hargaAkhir)}',
                            style: const TextStyle(
                              color: Color(0xFFFF2D55),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (adaDiskon) ...[
                            const SizedBox(width: 6),
                            Text(
                              _formatRupiah(produk.hargaJual),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(
                      Icons.add_shopping_cart,
                      color: Color(0xFFFF2D55),
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${produk.nama} ditambahkan ke keranjang kasir!',
                          ),
                          backgroundColor: const Color(0xFFFF2D55),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
