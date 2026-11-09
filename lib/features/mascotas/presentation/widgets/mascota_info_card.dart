import 'package:flutter/material.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';

/// Reusable card widget for displaying labeled information rows.
///
/// Each row consists of a label and its corresponding value.
class MascotaInfoCard extends StatelessWidget {
  final String title;
  final List<InfoRow> rows;

  const MascotaInfoCard({
    super.key,
    required this.title,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VeteRadii.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            ...rows.map((row) => _buildRow(context, row)),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, InfoRow row) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              row.label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade700,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              row.value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Data class representing a label-value pair for [MascotaInfoCard].
class InfoRow {
  final String label;
  final String value;

  const InfoRow({required this.label, required this.value});
}
