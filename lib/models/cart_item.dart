import 'produk.dart';

class CartItem {
  final Produk produk;
  int kuantiti;

  CartItem({required this.produk, this.kuantiti = 1});

  double get hargaSetelahDiskon {
    if (produk.diskonPersen <= 0) return produk.hargaJual;
    final potongan = produk.hargaJual * (produk.diskonPersen / 100.0);
    return produk.hargaJual - potongan;
  }

  double get subtotal => hargaSetelahDiskon * kuantiti;

  bool tambahKuantiti() {
    if (kuantiti < produk.stok) {
      kuantiti++;
      return true;
    }
    return false;
  }

  bool kurangiKuantiti() {
    if (kuantiti > 1) {
      kuantiti--;
      return true;
    }
    return false;
  }
}
