import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class BudgetRing extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final double terpakai;
  final double budget;

  const BudgetRing({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.terpakai,
    required this.budget,
  });

  @override
  Widget build(BuildContext context) {
    final persen = budget > 0 ? (terpakai / budget).clamp(0.0, 1.0) : 0.0;

    return Column(
      children: [
        SizedBox(
          width: 64,
          height: 64,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  startDegreeOffset: -90,
                  sectionsSpace: 0,
                  centerSpaceRadius: 22,
                  sections: [
                    PieChartSectionData(
                      value: persen * 100,
                      color: color,
                      showTitle: false,
                      radius: 10,
                    ),
                    PieChartSectionData(
                      value: (1 - persen) * 100,
                      color: color.withOpacity(0.15),
                      showTitle: false,
                      radius: 10,
                    ),
                  ],
                ),
              ),
              Icon(icon, size: 20, color: color),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1A1A1A),
          ),
        ),
        Text(
          budget <= 0
              ? 'Atur'
              : (persen >= 1
                    ? 'Habis'
                    : '${(persen * 100).toStringAsFixed(0)}%'),
          style: TextStyle(
            fontSize: 10,
            fontWeight: budget <= 0 ? FontWeight.w600 : FontWeight.normal,
            color: budget <= 0
                ? const Color(0xFFB71C1C)
                : (persen >= 1
                      ? const Color(0xFFB71C1C)
                      : const Color(0xFF757575)),
          ),
        ),
      ],
    );
  }
}
