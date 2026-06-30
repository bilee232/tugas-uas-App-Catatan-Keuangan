import 'package:flutter/material.dart';
import '../utils/rupiah_formatter.dart';
import '../data/kategori_data.dart';
import '../widgets/budget_ring.dart';
import '../widgets/transaksi_tile.dart';

const _kPrimary = Color(0xFFB71C1C);
const _kIncome = Color(0xFF2E7D32);
const _kExpense = Color(0xFFB71C1C);
const _kTextPrimary = Color(0xFF1A1A1A);
const _kTextSecondary = Color(0xFF757575);

class DashboardPage extends StatelessWidget {
  final List<dynamic> data;
  final Map<String, double> budget;
  final String Function(dynamic) rupiah;
  final String Function(String?) formatTanggal;
  final double Function(String, {DateTime? bulan}) totalByKategori;
  final VoidCallback onLihatSemua;
  final Future<bool> Function(String, double) onEditBudget;
  final void Function(Map<String, dynamic>) onEditTransaksi;
  final void Function(dynamic) onHapusTransaksi;
  final VoidCallback onLogout;

  const DashboardPage({
    super.key,
    required this.data,
    required this.budget,
    required this.rupiah,
    required this.formatTanggal,
    required this.totalByKategori,
    required this.onLihatSemua,
    required this.onEditBudget,
    required this.onEditTransaksi,
    required this.onHapusTransaksi,
    required this.onLogout,
  });

  double _total(String kategori) {
    return data
        .where(
          (t) =>
              t['kategori'].toString().toLowerCase() == kategori.toLowerCase(),
        )
        .fold(
          0.0,
          (sum, t) => sum + (double.tryParse(t['nominal'].toString()) ?? 0),
        );
  }

  void _editBudgetDialog(
    BuildContext context,
    String kategori,
    double current,
  ) {
    final ctrl = TextEditingController(
      text: current == 0
          ? ''
          : RupiahInputFormatter.formatDigits(current.toInt().toString()),
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Anggaran $kategori',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          inputFormatters: [RupiahInputFormatter()],
          autofocus: true,
          decoration: InputDecoration(
            prefixText: 'Rp ',
            hintText: 'Contoh: 1.000.000',
            filled: true,
            fillColor: const Color(0xFFF5F6FA),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _kPrimary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () async {
              final nilai = RupiahInputFormatter.parse(ctrl.text.trim());
              await onEditBudget(kategori, nilai);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalPemasukan = _total('Pemasukan');
    final totalPengeluaran = _total('Pengeluaran');
    final saldo = totalPemasukan - totalPengeluaran;
    final bulanIni = DateTime.now();
    final kategoriUtama = kategoriPengeluaran.map((k) => k.label).toList();
    final recent = data.take(4).toList();

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          // Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hi, selamat datang 👋',
                          style: TextStyle(
                            fontSize: 13,
                            color: _kTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Uang kamu tersedia saat ini',
                          style: TextStyle(
                            fontSize: 13,
                            color: _kTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    icon: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: _kPrimary.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.more_vert_rounded,
                        color: _kPrimary,
                        size: 20,
                      ),
                    ),
                    onSelected: (value) {
                      if (value == 'ganti_akun' || value == 'keluar') {
                        onLogout();
                      }
                    },
                    itemBuilder: (ctx) => [
                      const PopupMenuItem(
                        value: 'ganti_akun',
                        child: Row(
                          children: [
                            Icon(
                              Icons.swap_horiz_rounded,
                              size: 18,
                              color: _kTextSecondary,
                            ),
                            SizedBox(width: 10),
                            Text('Ganti Akun', style: TextStyle(fontSize: 13)),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'keluar',
                        child: Row(
                          children: [
                            Icon(
                              Icons.logout_rounded,
                              size: 18,
                              color: _kPrimary,
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Keluar',
                              style: TextStyle(fontSize: 13, color: _kPrimary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Saldo & ringkasan
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rupiah(saldo),
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: _kTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _ringkasanCard(
                          'Pemasukan',
                          rupiah(totalPemasukan),
                          _kIncome,
                          Icons.arrow_downward_rounded,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ringkasanCard(
                          'Pengeluaran',
                          rupiah(totalPengeluaran),
                          _kExpense,
                          Icons.arrow_upward_rounded,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Anggaran
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Text(
                'Anggaran Pengeluaran',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _kTextPrimary,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 110,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: kategoriUtama.length,
                itemBuilder: (context, i) {
                  final namaKategori = kategoriUtama[i];
                  final kat = cariKategori(namaKategori, false);
                  final terpakai = totalByKategori(
                    namaKategori,
                    bulan: bulanIni,
                  );
                  final budgetNilai = budget[namaKategori] ?? 0;
                  return Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: GestureDetector(
                      onTap: () =>
                          _editBudgetDialog(context, namaKategori, budgetNilai),
                      child: BudgetRing(
                        label: kat.label,
                        icon: kat.icon,
                        color: kat.color,
                        terpakai: terpakai,
                        budget: budgetNilai,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Transaksi terakhir
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Transaksi Terakhir',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _kTextPrimary,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: onLihatSemua,
                    child: const Text(
                      'Lihat semua',
                      style: TextStyle(
                        fontSize: 12,
                        color: _kPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (recent.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Center(
                  child: Text(
                    'Belum ada transaksi',
                    style: TextStyle(color: Colors.grey[400]),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final t = recent[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TransaksiTile(
                      data: t,
                      rupiah: rupiah,
                      formatTanggal: formatTanggal,
                      onEdit: () => onEditTransaksi(t),
                      onDelete: () => onHapusTransaksi(t['id']),
                    ),
                  );
                }, childCount: recent.length),
              ),
            ),
        ],
      ),
    );
  }

  Widget _ringkasanCard(
    String label,
    String value,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(fontSize: 12, color: _kTextSecondary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
