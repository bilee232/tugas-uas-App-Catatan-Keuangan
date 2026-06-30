import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../data/kategori_data.dart';
import '../widgets/transaksi_tile.dart';

const _kPrimary = Color(0xFFB71C1C);
const _kTextPrimary = Color(0xFF1A1A1A);
const _kTextSecondary = Color(0xFF757575);

class LaporanPage extends StatefulWidget {
  final List<dynamic> data;
  final String Function(dynamic) rupiah;
  final String Function(String?) formatTanggal;
  final void Function(Map<String, dynamic>) onEditTransaksi;
  final void Function(dynamic) onHapusTransaksi;
  final Future<void> Function(List<dynamic>) onHapusBanyak;
  final VoidCallback onRefresh;

  const LaporanPage({
    super.key,
    required this.data,
    required this.rupiah,
    required this.formatTanggal,
    required this.onEditTransaksi,
    required this.onHapusTransaksi,
    required this.onHapusBanyak,
    required this.onRefresh,
  });

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  String _jenis = 'Pengeluaran';
  DateTime _bulan = DateTime.now();
  String? _filterKategori;

  bool _selectMode = false;
  final Set<dynamic> _selectedIds = {};

  List<dynamic> get _dataBulanIni {
    return widget.data.where((t) {
      final cocokJenis =
          t['kategori'].toString().toLowerCase() == _jenis.toLowerCase();
      final dt = DateTime.tryParse(t['created_at'].toString());
      final cocokBulan =
          dt != null && dt.month == _bulan.month && dt.year == _bulan.year;
      final cocokKategori =
          _filterKategori == null ||
          (t['sub_kategori']?.toString() ?? '') == _filterKategori;
      return cocokJenis && cocokBulan && cocokKategori;
    }).toList();
  }

  Map<String, double> get _breakdown {
    final map = <String, double>{};
    for (var t in _dataBulanIni) {
      final sub = t['sub_kategori']?.toString() ?? 'Lain-lain';
      final nominal = double.tryParse(t['nominal'].toString()) ?? 0;
      map[sub] = (map[sub] ?? 0) + nominal;
    }
    return map;
  }

  void _pilihBulan() async {
    final dipilih = await showDatePicker(
      context: context,
      initialDate: _bulan,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(primary: _kPrimary),
        ),
        child: child!,
      ),
    );
    if (dipilih != null) {
      setState(() => _bulan = DateTime(dipilih.year, dipilih.month));
    }
  }

  String get _namaBulan {
    const nama = [
      '',
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${nama[_bulan.month]} ${_bulan.year}';
  }

  void _masukModePilih(dynamic firstId) {
    setState(() {
      _selectMode = true;
      _selectedIds.add(firstId);
    });
  }

  void _toggleSelect(dynamic id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) _selectMode = false;
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _batalPilih() {
    setState(() {
      _selectMode = false;
      _selectedIds.clear();
    });
  }

  void _pilihSemua() {
    setState(() {
      _selectedIds.addAll(_dataBulanIni.map((t) => t['id']));
    });
  }

  Future<void> _konfirmasiHapusBanyak() async {
    final jumlah = _selectedIds.length;
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Hapus Transaksi',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Text('Yakin ingin menghapus $jumlah transaksi yang dipilih?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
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
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi == true) {
      await widget.onHapusBanyak(_selectedIds.toList());
      _batalPilih();
    }
  }

  Widget _chip(String label, bool aktif, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: aktif ? _kPrimary : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: aktif ? _kPrimary : Colors.black.withOpacity(0.1),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: aktif ? Colors.white : _kTextSecondary,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final breakdown = _breakdown;
    final listKategori = _jenis == 'Pemasukan'
        ? kategoriPemasukan
        : kategoriPengeluaran;
    final dataTampil = _dataBulanIni;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              color: _kPrimary,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _selectMode
                              ? '${_selectedIds.length} dipilih'
                              : 'Laporan Keuangan',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      if (_selectMode) ...[
                        TextButton(
                          onPressed: _pilihSemua,
                          child: const Text(
                            'Pilih Semua',
                            style: TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ),
                        IconButton(
                          onPressed: _batalPilih,
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ] else
                        IconButton(
                          onPressed: dataTampil.isEmpty
                              ? null
                              : () => setState(() => _selectMode = true),
                          icon: const Icon(
                            Icons.checklist_rounded,
                            color: Colors.white,
                          ),
                          tooltip: 'Pilih untuk hapus',
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.all(3),
                    child: Row(
                      children: ['Pemasukan', 'Pengeluaran'].map((j) {
                        final aktif = _jenis == j;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _jenis = j;
                              _filterKategori = null;
                              _batalPilih();
                            }),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                color: aktif
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                j,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: aktif ? _kPrimary : Colors.white70,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  _selectMode ? 90 : 110,
                ),
                children: [
                  if (!_selectMode) ...[
                    GestureDetector(
                      onTap: _pilihBulan,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.black.withOpacity(0.08),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.calendar_today_rounded,
                              size: 14,
                              color: _kPrimary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _namaBulan,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _kTextPrimary,
                              ),
                            ),
                            const Icon(
                              Icons.arrow_drop_down_rounded,
                              size: 18,
                              color: _kTextSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (breakdown.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.pie_chart_outline_rounded,
                                size: 48,
                                color: Colors.grey[300],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Belum ada data $_jenis bulan ini',
                                style: TextStyle(
                                  color: Colors.grey[400],
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: 200,
                        child: Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: PieChart(
                                PieChartData(
                                  sectionsSpace: 2,
                                  centerSpaceRadius: 36,
                                  sections: breakdown.entries.map((e) {
                                    final kat = cariKategori(
                                      e.key,
                                      _jenis == 'Pemasukan',
                                    );
                                    final total = breakdown.values.fold(
                                      0.0,
                                      (a, b) => a + b,
                                    );
                                    final persen = (e.value / total) * 100;
                                    return PieChartSectionData(
                                      value: e.value,
                                      color: kat.color,
                                      radius: 50,
                                      title: '${persen.toStringAsFixed(0)}%',
                                      titleStyle: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 4,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: breakdown.entries.map((e) {
                                  final kat = cariKategori(
                                    e.key,
                                    _jenis == 'Pemasukan',
                                  );
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: kat.color,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            kat.label,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: _kTextSecondary,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _chip(
                            'Semua',
                            _filterKategori == null,
                            () => setState(() => _filterKategori = null),
                          ),
                          ...listKategori.map(
                            (k) => _chip(
                              k.label,
                              _filterKategori == k.label,
                              () => setState(() => _filterKategori = k.label),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    _selectMode
                        ? 'Ketuk untuk pilih transaksi'
                        : 'Transaksi (${dataTampil.length})',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _kTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (dataTampil.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'Tidak ada transaksi',
                          style: TextStyle(color: Colors.grey[400]),
                        ),
                      ),
                    )
                  else
                    ...dataTampil.map(
                      (t) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TransaksiTile(
                          data: t,
                          rupiah: widget.rupiah,
                          formatTanggal: widget.formatTanggal,
                          onEdit: () => widget.onEditTransaksi(t),
                          onDelete: () => widget.onHapusTransaksi(t['id']),
                          selectMode: _selectMode,
                          isSelected: _selectedIds.contains(t['id']),
                          onToggleSelect: () => _toggleSelect(t['id']),
                          onLongPress: () {
                            if (!_selectMode) _masukModePilih(t['id']);
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: _selectMode && _selectedIds.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _konfirmasiHapusBanyak,
              backgroundColor: _kPrimary,
              icon: const Icon(Icons.delete_rounded, color: Colors.white),
              label: Text(
                'Hapus (${_selectedIds.length})',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          : null,
    );
  }
}
