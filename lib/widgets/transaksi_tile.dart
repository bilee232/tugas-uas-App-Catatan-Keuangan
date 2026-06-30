import 'package:flutter/material.dart';
import '../data/kategori_data.dart';

const _kIncome = Color(0xFF2E7D32);
const _kExpense = Color(0xFFB71C1C);
const _kPrimary = Color(0xFFB71C1C);
const _kTextPrimary = Color(0xFF1A1A1A);
const _kTextSecondary = Color(0xFF757575);

class TransaksiTile extends StatelessWidget {
  final Map<String, dynamic> data;
  final String Function(dynamic) rupiah;
  final String Function(String?) formatTanggal;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  // Mode pilih (multi-select)
  final bool selectMode;
  final bool isSelected;
  final VoidCallback? onToggleSelect;
  final VoidCallback? onLongPress;

  const TransaksiTile({
    super.key,
    required this.data,
    required this.rupiah,
    required this.formatTanggal,
    this.onEdit,
    this.onDelete,
    this.selectMode = false,
    this.isSelected = false,
    this.onToggleSelect,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isPemasukan =
        data['kategori'].toString().toLowerCase() == 'pemasukan';
    final nominal = double.tryParse(data['nominal'].toString()) ?? 0;
    final keterangan = data['keterangan']?.toString() ?? '';
    final subKategori = data['sub_kategori']?.toString();
    final kat = cariKategori(subKategori, isPemasukan);

    final tile = Container(
      decoration: BoxDecoration(
        color: isSelected ? _kPrimary.withOpacity(0.06) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected
              ? _kPrimary.withOpacity(0.4)
              : Colors.black.withOpacity(0.05),
          width: isSelected ? 1.2 : 0.5,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: selectMode ? onToggleSelect : null,
        onLongPress: onLongPress,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 4,
          ),
          leading: selectMode
              ? AnimatedSwitcher(
                  duration: const Duration(milliseconds: 150),
                  child: Container(
                    key: ValueKey(isSelected),
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: isSelected ? _kPrimary : const Color(0xFFF5F6FA),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? _kPrimary
                            : Colors.grey.withOpacity(0.3),
                        width: 1.5,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 22,
                          )
                        : null,
                  ),
                )
              : Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: kat.color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(kat.icon, color: kat.color, size: 20),
                ),
          title: Text(
            keterangan.isNotEmpty ? keterangan : kat.label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: _kTextPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            '${kat.label} • ${formatTanggal(data['created_at']?.toString())}',
            style: const TextStyle(fontSize: 12, color: _kTextSecondary),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${isPemasukan ? '+' : '-'}${rupiah(nominal)}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isPemasukan ? _kIncome : _kExpense,
                ),
              ),
              if (onEdit != null && !selectMode) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onEdit,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F6FA),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.edit_rounded,
                      size: 16,
                      color: _kTextSecondary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (onDelete == null || selectMode) return tile;

    return Dismissible(
      key: Key(data['id'].toString()),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        onDelete!();
        return false;
      },
      background: Container(
        decoration: BoxDecoration(
          color: _kExpense,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_rounded, color: Colors.white, size: 24),
      ),
      child: tile,
    );
  }
}
