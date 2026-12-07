import 'package:flutter/material.dart';

/// Honest upload state: what is happening, how many photos are done, and how
/// far along the whole publish is.
class UploadProgressCard extends StatelessWidget {
  const UploadProgressCard({
    super.key,
    required this.label,
    required this.fraction,
  });

  final String label;

  /// 0 to 1. Values outside the range are clamped.
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final value = fraction.isNaN ? 0.0 : fraction.clamp(0.0, 1.0);
    final percent = (value * 100).round();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7E4DC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.cloud_upload_outlined,
                size: 20,
                color: Color(0xFF268064),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF20302A),
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF174C3C),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 7,
              backgroundColor: const Color(0xFFE8F1EC),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF268064),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
