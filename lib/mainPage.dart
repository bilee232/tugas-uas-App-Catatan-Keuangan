import 'package:shared_preferences/shared_preferences.dart';
import 'utils/rupiah_formatter.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'data/kategori_data.dart';
import 'pages/dashboard_page.dart';
import 'pages/laporan_page.dart';
import 'pages/notifikasi_page.dart';
import 'login.dart';

const kPrimary = Color(0xFFB71C1C);
const kSurface = Color(0xFFF5F6FA);

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  final _supabase = Supabase.instance.client;
  int _navIndex = 0;

  List<dynamic> _data = [];
  Map<String, double> _budget = {};
  bool _isLoading = true;
  String? _error;

  @override
  String? _username;

  @override
  void initState() {
    super.initState();
    _initUser();
  }

  Future<void> _initUser() async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString('logged_in_user');

    if (username == null) {
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const Login()),
          (route) => false,
        );
      }
      return;
    }

    _username = username;
    _loadAll();
  }

  void _cekSesiLaluLoad() {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      // Sesi tidak valid → lempar ke halaman Login
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const Login()),
          (route) => false,
        );
      });
      return;
    }
    _loadAll();
  }

  // ── LOAD DATA ─────────────────────────────────────────────────────────────
  Future<void> _loadAll() async {
    if (_username == null) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final transaksi = await _supabase
          .from('catatan_keuangan')
          .select()
          .eq('user_id', _username!)
          .order('created_at', ascending: false);

      final anggaran = await _supabase
          .from('anggaran')
          .select()
          .eq('user_id', _username!);

      final budgetMap = <String, double>{};
      for (var b in anggaran) {
        budgetMap[b['kategori'].toString()] =
            double.tryParse(b['jumlah_budget'].toString()) ?? 0;
      }

      setState(() {
        _data = transaksi;
        _budget = budgetMap;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  // ── SIMPAN ────────────────────────────────────────────────────────────────
  Future<bool> _simpanTransaksi({
    required double nominal,
    required String kategori,
    required String subKategori,
    required String keterangan,
  }) async {
    try {
      await _supabase.from('catatan_keuangan').insert({
        'nominal': nominal,
        'kategori': kategori,
        'sub_kategori': subKategori,
        'keterangan': keterangan,
        'user_id': _username,
      });
      await _loadAll();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── UPDATE ────────────────────────────────────────────────────────────────
  Future<bool> _updateTransaksi({
    required dynamic id,
    required double nominal,
    required String kategori,
    required String subKategori,
    required String keterangan,
  }) async {
    try {
      await _supabase
          .from('catatan_keuangan')
          .update({
            'nominal': nominal,
            'kategori': kategori,
            'sub_kategori': subKategori,
            'keterangan': keterangan,
          })
          .eq('id', id);
      await _loadAll();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── HAPUS SATU ────────────────────────────────────────────────────────────
  Future<bool> _hapusTransaksi(dynamic id) async {
    try {
      await _supabase.from('catatan_keuangan').delete().eq('id', id);
      await _loadAll();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── HAPUS BANYAK SEKALIGUS ────────────────────────────────────────────────
  Future<void> _hapusBanyakTransaksi(List<dynamic> ids) async {
    try {
      await _supabase.from('catatan_keuangan').delete().inFilter('id', ids);
      await _loadAll();
      _showSnack('🗑️ ${ids.length} transaksi berhasil dihapus');
    } catch (e) {
      _showSnack('❌ Gagal menghapus transaksi', isError: true);
    }
  }

  // ── UPDATE BUDGET ─────────────────────────────────────────────────────────
  Future<bool> _updateBudget(String kategori, double jumlah) async {
    try {
      await _supabase.from('anggaran').upsert({
        'kategori': kategori,
        'jumlah_budget': jumlah,
        'user_id': _username,
      }, onConflict: 'user_id,kategori');
      await _loadAll();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── HELPER: RUPIAH ────────────────────────────────────────────────────────
  String _rupiah(dynamic value) {
    try {
      double angka = double.parse(value.toString());
      String str = angka.toStringAsFixed(0);
      String hasil = '';
      int counter = 0;
      for (int i = str.length - 1; i >= 0; i--) {
        if (counter > 0 && counter % 3 == 0) hasil = '.$hasil';
        hasil = str[i] + hasil;
        counter++;
      }
      return 'Rp $hasil';
    } catch (_) {
      return 'Rp 0';
    }
  }

  // ── HELPER: TANGGAL ───────────────────────────────────────────────────────
  String _formatTanggal(String? isoString) {
    if (isoString == null) return '-';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return '-';
    }
  }

  // ── HELPER: TOTAL BY SUB KATEGORI ─────────────────────────────────────────
  double _totalByKategori(String subKategori, {DateTime? bulan}) {
    return _data
        .where((t) {
          final cocokSub = (t['sub_kategori']?.toString() ?? '') == subKategori;
          if (!cocokSub) return false;
          if (bulan != null) {
            final dt = DateTime.tryParse(t['created_at'].toString());
            if (dt == null || dt.month != bulan.month || dt.year != bulan.year)
              return false;
          }
          return true;
        })
        .fold(
          0.0,
          (sum, t) => sum + (double.tryParse(t['nominal'].toString()) ?? 0),
        );
  }

  // ── SNACKBAR ──────────────────────────────────────────────────────────────
  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError
            ? const Color(0xFFB71C1C)
            : const Color(0xFF2E7D32),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(12),
      ),
    );
  }

  // ── FORM TAMBAH / EDIT ────────────────────────────────────────────────────
  void _tampilkanForm({Map<String, dynamic>? editData}) {
    final isEdit = editData != null; // ← BARIS INI HARUS ADA
    final nominalCtrl = TextEditingController(
      text: isEdit ? editData!['nominal'].toString().replaceAll('.0', '') : '',
    );
    final keteranganCtrl = TextEditingController(
      text: isEdit ? (editData!['keterangan']?.toString() ?? '') : '',
    );
    String kategori = isEdit ? editData!['kategori'] : 'Pemasukan';
    String? subKategori = isEdit ? editData!['sub_kategori']?.toString() : null;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            final isPemasukan = kategori == 'Pemasukan';
            final listKategori = isPemasukan
                ? kategoriPemasukan
                : kategoriPengeluaran;

            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 28,
                top: 12,
                left: 20,
                right: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 3,
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Text(
                      isEdit ? 'Edit Transaksi' : 'Tambah Transaksi',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Nominal
                    const Text(
                      'NOMINAL',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF757575),
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nominalCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [RupiahInputFormatter()],
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A1A),
                      ),
                      decoration: InputDecoration(
                        prefixText: 'Rp ',
                        prefixStyle: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A1A1A),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF5F6FA),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Jenis (Pemasukan / Pengeluaran)
                    const Text(
                      'JENIS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF757575),
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F6FA),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setModal(() {
                                kategori = 'Pemasukan';
                                subKategori = null;
                              }),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: isPemasukan
                                      ? const Color(0xFFE8F5E9)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Text(
                                  'Pemasukan',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: isPemasukan
                                        ? const Color(0xFF2E7D32)
                                        : const Color(0xFF757575),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setModal(() {
                                kategori = 'Pengeluaran';
                                subKategori = null;
                              }),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: !isPemasukan
                                      ? const Color(0xFFFFEBEE)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Text(
                                  'Pengeluaran',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: !isPemasukan
                                        ? const Color(0xFFB71C1C)
                                        : const Color(0xFF757575),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Sub Kategori
                    const Text(
                      'KATEGORI',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF757575),
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: listKategori.map((k) {
                        final aktif = subKategori == k.label;
                        return GestureDetector(
                          onTap: () => setModal(() => subKategori = k.label),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: aktif
                                  ? k.color.withOpacity(0.15)
                                  : const Color(0xFFF5F6FA),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: aktif ? k.color : Colors.transparent,
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  k.icon,
                                  size: 14,
                                  color: aktif
                                      ? k.color
                                      : const Color(0xFF757575),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  k.label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: aktif
                                        ? k.color
                                        : const Color(0xFF757575),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // Keterangan
                    const Text(
                      'KETERANGAN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF757575),
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: keteranganCtrl,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF1A1A1A),
                      ),
                      decoration: InputDecoration(
                        hintText: 'Contoh: Pengeluaran cuking...',
                        hintStyle: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 14,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF5F6FA),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Tombol Simpan
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: isSaving
                            ? null
                            : () async {
                                final nominalBersih =
                                    RupiahInputFormatter.parse(
                                      nominalCtrl.text.trim(),
                                    );
                                if (nominalCtrl.text.trim().isEmpty ||
                                    nominalBersih <= 0) {
                                  _showSnack(
                                    'Masukkan nominal yang valid',
                                    isError: true,
                                  );
                                  return;
                                }
                                if (subKategori == null) {
                                  _showSnack(
                                    'Pilih kategori terlebih dahulu',
                                    isError: true,
                                  );
                                  return;
                                }
                                setModal(() => isSaving = true);
                                final berhasil = isEdit
                                    ? await _updateTransaksi(
                                        id: editData!['id'],
                                        nominal: nominalBersih,
                                        kategori: kategori,
                                        subKategori: subKategori!,
                                        keterangan: keteranganCtrl.text.trim(),
                                      )
                                    : await _simpanTransaksi(
                                        nominal: nominalBersih,
                                        kategori: kategori,
                                        subKategori: subKategori!,
                                        keterangan: keteranganCtrl.text.trim(),
                                      );
                                setModal(() => isSaving = false);
                                if (berhasil) {
                                  Navigator.pop(sheetContext);
                                  _showSnack(
                                    isEdit
                                        ? '✅ Transaksi diupdate'
                                        : '✅ Transaksi disimpan',
                                  );
                                } else {
                                  _showSnack(
                                    '❌ Gagal menyimpan',
                                    isError: true,
                                  );
                                }
                              },
                        child: isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                isEdit
                                    ? 'Update Transaksi'
                                    : 'Simpan Transaksi',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ── KONFIRMASI HAPUS ──────────────────────────────────────────────────────
  void _konfirmasiHapus(dynamic id) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Hapus Transaksi',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: const Text('Yakin ingin menghapus transaksi ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kPrimary,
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
      final berhasil = await _hapusTransaksi(id);
      _showSnack(
        berhasil ? '🗑️ Transaksi dihapus' : '❌ Gagal menghapus',
        isError: !berhasil,
      );
    }
  }

  // ── LOGOUT ────────────────────────────────────────────────────────────────
  void _konfirmasiLogout() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Keluar',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: const Text('Yakin ingin keluar dari aplikasi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kPrimary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (konfirmasi == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('logged_in_user');
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const Login()),
          (route) => false,
        );
      }
    }
  }

  // ── BUILD ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: kSurface,
        body: Center(child: CircularProgressIndicator(color: kPrimary)),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: kSurface,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 52, color: Colors.grey[400]),
              const SizedBox(height: 12),
              Text(
                'Gagal terhubung ke cloud',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _loadAll,
                child: const Text(
                  'Coba lagi',
                  style: TextStyle(color: kPrimary),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final pages = [
      DashboardPage(
        data: _data,
        budget: _budget,
        rupiah: _rupiah,
        formatTanggal: _formatTanggal,
        totalByKategori: _totalByKategori,
        onLihatSemua: () => setState(() => _navIndex = 1),
        onEditBudget: _updateBudget,
        onEditTransaksi: (t) => _tampilkanForm(editData: t),
        onHapusTransaksi: _konfirmasiHapus,
        onLogout: _konfirmasiLogout,
      ),
      LaporanPage(
        data: _data,
        rupiah: _rupiah,
        formatTanggal: _formatTanggal,
        onEditTransaksi: (t) => _tampilkanForm(editData: t),
        onHapusTransaksi: _konfirmasiHapus,
        onHapusBanyak: _hapusBanyakTransaksi,
        onRefresh: _loadAll,
      ),
      const SizedBox.shrink(),
      const NotifikasiPage(),
    ];

    return Scaffold(
      backgroundColor: kSurface,
      body: IndexedStack(index: _navIndex, children: pages),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _navItem(
                activeIcon: Icons.home_rounded,
                inactiveIcon: Icons.home_outlined,
                index: 0,
              ),
              _navItem(
                activeIcon: Icons.pie_chart_rounded,
                inactiveIcon: Icons.pie_chart_outline_rounded,
                index: 1,
              ),
              _tombolTambah(),
              _navItem(
                activeIcon: Icons.notifications_rounded,
                inactiveIcon: Icons.notifications_outlined,
                index: 3,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem({
    required IconData activeIcon,
    required IconData inactiveIcon,
    required int index,
  }) {
    final aktif = _navIndex == index;
    return InkWell(
      onTap: () => setState(() => _navIndex = index),
      customBorder: const CircleBorder(),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Icon(
          aktif ? activeIcon : inactiveIcon,
          color: aktif ? kPrimary : Colors.grey[400],
          size: 24,
        ),
      ),
    );
  }

  Widget _tombolTambah() {
    return InkWell(
      onTap: () => _tampilkanForm(),
      customBorder: const CircleBorder(),
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          color: Color.fromARGB(255, 174, 40, 40),
          shape: BoxShape.circle,
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: const Icon(
            Icons.add_rounded,
            color: Color.fromARGB(255, 244, 240, 240),
            size: 24,
          ),
        ),
      ),
    );
  }
}
