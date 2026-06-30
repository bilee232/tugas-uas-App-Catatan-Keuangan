import 'package:flutter/material.dart';

class KategoriItem {
  final String label;
  final IconData icon;
  final Color color;
  const KategoriItem(this.label, this.icon, this.color);
}

const List<KategoriItem> kategoriPengeluaran = [
  KategoriItem('Makan', Icons.restaurant_rounded, Color(0xFFFF7043)),
  KategoriItem('Transportasi', Icons.directions_car_rounded, Color(0xFF1565C0)),
  KategoriItem('Belanja', Icons.shopping_bag_rounded, Color(0xFFFF9800)),
  KategoriItem('Hiburan', Icons.movie_rounded, Color(0xFFEC407A)),
  KategoriItem('Kopi', Icons.local_cafe_rounded, Color(0xFF8D6E63)),
  KategoriItem(
    'Hutang',
    Icons.account_balance_wallet_rounded,
    Color(0xFF26A69A),
  ),
  KategoriItem('Lain-lain', Icons.category_rounded, Color(0xFF9E9E9E)),
];

const List<KategoriItem> kategoriPemasukan = [
  KategoriItem('Gaji', Icons.work_rounded, Color(0xFF2E7D32)),
  KategoriItem('Bonus', Icons.card_giftcard_rounded, Color(0xFF7CB342)),
  KategoriItem(
    'Hutang dibayar',
    Icons.account_balance_wallet_rounded,
    Color(0xFF26A69A),
  ),
  KategoriItem('Lain-lain', Icons.category_rounded, Color(0xFF9E9E9E)),
];

KategoriItem cariKategori(String? label, bool isPemasukan) {
  final list = isPemasukan ? kategoriPemasukan : kategoriPengeluaran;
  return list.firstWhere(
    (k) => k.label.toLowerCase() == (label ?? '').toLowerCase(),
    orElse: () => list.last,
  );
}
