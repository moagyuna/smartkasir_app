// Blueprint / Struktur Data (Model) entitas produk kasir ritel SmartKasir
class Produk {
  final int? id;
  final String kodeProduk;
  final String nama;
  final String kategori;
  final double hargaBeli;
  final double hargaJual;
  final int stok;
  final String gambarUrl;
  final int diskonPersen;

  const Produk({
    this.id,
    required this.kodeProduk,
    required this.nama,
    required this.kategori,
    required this.hargaBeli,
    required this.hargaJual,
    required this.stok,
    required this.gambarUrl,
    this.diskonPersen = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'kode_produk': kodeProduk,
      'nama_produk': nama,
      'kategori': kategori,
      'harga_beli': hargaBeli,
      'harga_jual': hargaJual,
      'stok': stok,
      'gambar_path': gambarUrl,
      'diskon_persen': diskonPersen,
      'created_at': DateTime.now().toIso8601String(),
    };
  }

  factory Produk.fromMap(Map<String, dynamic> map) {
    return Produk(
      id: map['id'] as int?,
      kodeProduk: map['kode_produk'] as String,
      nama: map['nama_produk'] as String,
      kategori: map['kategori'] as String,
      hargaBeli: (map['harga_beli'] as num).toDouble(),
      hargaJual: (map['harga_jual'] as num).toDouble(),
      stok: map['stok'] as int,
      gambarUrl: map['gambar_path'] as String? ?? '',
      diskonPersen: map['diskon_persen'] as int? ?? 0,
    );
  }
}

//--- DATA SEEDING AWAL DENGAN GAMBAR 100% AMAN DAN AKTIF ---
final List<Produk> produkAwalSQLite = [
  const Produk(
    kodeProduk: 'PRD-001',
    nama: 'Kopi Susu Gula Aren 250ml',
    kategori: 'Minuman',
    hargaBeli: 10000,
    hargaJual: 18000,
    stok: 24,
    gambarUrl: 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcT5uVVWPAcnU3L2GcmdZHeSRa_uMHewf-E0tDIYIfBVYw&s=10',
  ),
  const Produk(
    kodeProduk: 'PRD-002',
    nama: 'Roti Bakar Cokelat Keju',
    kategori: 'Makanan',
    hargaBeli: 8000,
    hargaJual: 15000,
    stok: 5,
    gambarUrl: 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcR7d5GLkWgYI5avC2iXXINnMqVs6pKNNrB-Szt2b26jAw&s=10',
  ),
  const Produk(
    kodeProduk: 'PRD-003',
    nama: 'Matcha Latte Ice',
    kategori: 'Minuman',
    hargaBeli: 12000,
    hargaJual: 22000,
    stok: 0,
    gambarUrl: 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQybE4Ztf4-Fgd4n-h5dm37PuyBSYl-t8LeIl1CzLrpsA&s=10',
  ),
  const Produk(
    kodeProduk: 'PRD-004',
    nama: 'Nasi Goreng Banjar Spesial',
    kategori: 'Makanan',
    hargaBeli: 15000,
    hargaJual: 25000,
    stok: 12,
    gambarUrl: 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcR1hDdA3p_PvW5LFln7OypCvBFQok_H8sVsvct7uO_kzYF-RKO5wEi5UtA&s=10',
    diskonPersen: 10,
  ),
  const Produk(
    kodeProduk: 'PRD-005',
    nama: 'Keripik Singkong Pedas Manis',
    kategori: 'Snack',
    hargaBeli: 6000,
    hargaJual: 12000,
    stok: 30,
    gambarUrl: 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQAfsIaY15u55ZtAM5DcGlt0WjG2V8AuZ_6yM128G5Ygg&s=10',
  ),
  const Produk(
    kodeProduk: 'PRD-006',
    nama: 'Pisang Goreng Pasir Crispy',
    kategori: 'Snack',
    hargaBeli: 7000,
    hargaJual: 14000,
    stok: 8,
    gambarUrl: 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcSwd413fBGIoY9KCJsKh4rF7HZcaJ7GzGAgnnOVRa4qXA&s=10',
  ),
];
