import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../helpers/database_helper.dart';
import '../helpers/thermal_receipt_helper.dart';
import '../models/produk.dart';

class FormProdukPage extends StatefulWidget {
  final Produk? produk;

  const FormProdukPage({super.key, this.produk});

  @override
  State<FormProdukPage> createState() => _FormProdukPageState();
}

class _FormProdukPageState extends State<FormProdukPage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _kodeController;
  late TextEditingController _namaController;
  late TextEditingController _hargaBeliController;
  late TextEditingController _hargaJualController;
  late TextEditingController _stokController;
  late TextEditingController _diskonController;

  final List<String> _daftarKategori = [
    'Makanan',
    'Minuman',
    'Snack',
    'Sembako',
    'ATK',
    'Lainnya',
  ];

  String _kategoriTerpilih = 'Makanan';
  String _gambarBase64OrUrl = '';
  bool _isSaving = false;

  bool get _isEditMode => widget.produk != null;

  @override
  void initState() {
    super.initState();
    final p = widget.produk;

    _kodeController = TextEditingController(
      text: p?.kodeProduk ?? _generateKodeSku(),
    );
    _namaController = TextEditingController(text: p?.nama ?? '');
    _hargaBeliController = TextEditingController(
      text: p != null
          ? ThermalReceiptHelper.formatAngkaRibuan(p.hargaBeli)
          : '',
    );
    _hargaJualController = TextEditingController(
      text: p != null
          ? ThermalReceiptHelper.formatAngkaRibuan(p.hargaJual)
          : '',
    );
    _stokController = TextEditingController(
      text: p != null ? p.stok.toString() : '10',
    );
    _diskonController = TextEditingController(
      text: p != null ? p.diskonPersen.toString() : '0',
    );

    if (p != null && _daftarKategori.contains(p.kategori)) {
      _kategoriTerpilih = p.kategori;
    }
    _gambarBase64OrUrl = p?.gambarUrl ?? '';
  }

  String _generateKodeSku() {
    final rand = Random();
    final angka = 100000 + rand.nextInt(900000);
    return 'PRD-$angka';
  }

  Future<void> _pilihFoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 80,
      );
      if (pickedFile == null) return;

      final bytes = await pickedFile.readAsBytes();
      final b64 = base64Encode(bytes);
      setState(() {
        _gambarBase64OrUrl = 'data:image/jpeg;base64,$b64';
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat foto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _simpanProduk() async {
    if (!_formKey.currentState!.validate()) return;

    final hargaBeli = ThermalReceiptHelper.parseAngkaRibuan(
      _hargaBeliController.text,
    );
    final hargaJual = ThermalReceiptHelper.parseAngkaRibuan(
      _hargaJualController.text,
    );
    final stok = int.tryParse(_stokController.text.trim()) ?? 0;
    final diskon = (int.tryParse(_diskonController.text.trim()) ?? 0)
        .clamp(0, 100)
        .toInt();

    setState(() => _isSaving = true);

    try {
      final dataProduk = Produk(
        id: widget.produk?.id,
        kodeProduk: _kodeController.text.trim(),
        nama: _namaController.text.trim(),
        kategori: _kategoriTerpilih,
        hargaBeli: hargaBeli,
        hargaJual: hargaJual,
        stok: stok,
        diskonPersen: diskon,
        gambarUrl: _gambarBase64OrUrl,
      );

      if (_isEditMode) {
        await DatabaseHelper.instance.updateProduk(dataProduk);
      } else {
        await DatabaseHelper.instance.insertProduk(dataProduk);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditMode
                ? 'Data produk berhasil diperbarui!'
                : 'Produk baru berhasil ditambahkan!',
          ),
          backgroundColor: Colors.green.shade700,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan produk: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _kodeController.dispose();
    _namaController.dispose();
    _hargaBeliController.dispose();
    _hargaJualController.dispose();
    _stokController.dispose();
    _diskonController.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: const Color(0xFFFF2D55)),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF94A3B8)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFFF2D55), width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          _isEditMode ? 'Edit Data Produk' : 'Tambah Produk Baru',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFFFF2D55),
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // KARTU FOTO PRODUK
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFFCCD5)),
                ),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ThermalReceiptHelper.buildProductImage(
                        _gambarBase64OrUrl,
                        height: 170,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFFF2D55),
                              side: const BorderSide(color: Color(0xFFFF2D55)),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25),
                              ),
                            ),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const Text(
                              'Kamera',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            onPressed: () => _pilihFoto(ImageSource.camera),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFF2D55),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25),
                              ),
                            ),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text(
                              'Galeri',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            onPressed: () => _pilihFoto(ImageSource.gallery),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // KODE SKU PRODUK
              TextFormField(
                controller: _kodeController,
                decoration: _inputDecoration(
                  label: 'Kode SKU Produk',
                  icon: Icons.qr_code_2,
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 14),

              // NAMA PRODUK BARANG
              TextFormField(
                controller: _namaController,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration(
                  label: 'Nama Produk Barang',
                  icon: Icons.shopping_bag_outlined,
                  hint: 'Contoh: Seblak Ceker',
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 14),

              // KELOMPOK KATEGORI
              DropdownButtonFormField<String>(
                initialValue: _kategoriTerpilih,
                decoration: _inputDecoration(
                  label: 'Kelompok Kategori',
                  icon: Icons.category_outlined,
                ),
                items: _daftarKategori
                    .map(
                      (kat) => DropdownMenuItem(value: kat, child: Text(kat)),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _kategoriTerpilih = val);
                  }
                },
              ),
              const SizedBox(height: 14),

              // HARGA MODAL & HARGA JUAL (DENGAN PEMISAH RIBUAN OTOMATIS)
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _hargaBeliController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        RibuanInputFormatter(),
                      ],
                      decoration: _inputDecoration(
                        label: 'Harga Modal (Rp)',
                        icon: Icons.monetization_on_outlined,
                        hint: '10.000',
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Wajib diisi';
                        }
                        if (ThermalReceiptHelper.parseAngkaRibuan(val) <= 0) {
                          return 'Harus > 0';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _hargaJualController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        RibuanInputFormatter(),
                      ],
                      decoration: _inputDecoration(
                        label: 'Harga Jual (Rp)',
                        icon: Icons.sell_outlined,
                        hint: '20.000',
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Wajib diisi';
                        }
                        if (ThermalReceiptHelper.parseAngkaRibuan(val) <= 0) {
                          return 'Harus > 0';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // STOK FISIK & DISKON (%)
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _stokController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _inputDecoration(
                        label: 'Stok Fisik',
                        icon: Icons.inventory_outlined,
                      ),
                      validator: (val) => (val == null || val.trim().isEmpty)
                          ? 'Wajib diisi'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _diskonController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _inputDecoration(
                        label: 'Diskon (%)',
                        icon: Icons.local_offer_outlined,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // TOMBOL SIMPAN
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF2D55),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _isSaving ? null : _simpanProduk,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    _isEditMode ? 'SIMPAN PERUBAHAN' : 'SIMPAN PRODUK BARU',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}