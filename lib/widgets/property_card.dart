import 'package:flutter/material.dart';

import '../models/property.dart';
import 'property_image.dart';

/// Thousands separator for prices, shared by every screen.
String formatPrice(int price) {
  final digits = price.toString().split('').reversed.toList();
  final groups = <String>[];

  for (var i = 0; i < digits.length; i += 3) {
    final end = (i + 3 < digits.length) ? i + 3 : digits.length;
    groups.add(digits.sublist(i, end).reversed.join());
  }

  return groups.reversed.join(',');
}

/// The listing card shown in the consumer feed and in the owner's listings.
///
/// One card for both sides: cover photo, rent/sale chip, availability badge,
/// title, location, publication date, rooms and price. Owner-only details go
/// in [footer] so they keep the same look instead of a separate plain box.
class PropertyCard extends StatelessWidget {
  const PropertyCard({
    super.key,
    required this.property,
    this.onTap,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.footer,
  });

  final Property property;
  final VoidCallback? onTap;
  final bool isFavorite;

  /// When null the favourite button is not shown (the owner's own listings).
  final VoidCallback? onToggleFavorite;

  /// Extra content inside the card, below the price row.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final isForRent = property.mode == ListingMode.rent;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 205,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PropertyImage(
                    property.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: const Color(0xFFE5E1D8),
                        child: const Icon(
                          Icons.home_work_outlined,
                          size: 60,
                          color: Color(0xFF174C3C),
                        ),
                      );
                    },
                  ),
                  Positioned(
                    top: 13,
                    right: 13,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isForRent ? 'للإيجار' : 'للبيع',
                        style: const TextStyle(
                          color: Color(0xFF174C3C),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  if (onToggleFavorite != null)
                    Positioned(
                      top: 9,
                      left: 9,
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.95),
                        shape: const CircleBorder(),
                        child: IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: onToggleFavorite,
                          icon: Icon(
                            isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: isFavorite
                                ? Colors.redAccent
                                : const Color(0xFF20302A),
                            size: 21,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    bottom: 12,
                    right: 13,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF174C3C),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'متاح',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 14, 15, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    property.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF20302A),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 17,
                        color: Color(0xFF268064),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${property.location}، ${property.governorate}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'تاريخ النشر: ${property.publishedDate}',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 14),
                  // Wraps instead of overflowing: a long price and three
                  // specs can share the row, or take a second line when the
                  // screen is narrow.
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      _PropertyFeature(
                        icon: Icons.king_bed_outlined,
                        label: '${property.bedrooms}',
                      ),
                      _PropertyFeature(
                        icon: Icons.bathtub_outlined,
                        label: '${property.bathrooms}',
                      ),
                      _PropertyFeature(
                        icon: Icons.square_foot,
                        label: '${property.area} م²',
                      ),
                      Text(
                        '${formatPrice(property.price)} ج.م'
                        '${isForRent ? ' / شهر' : ''}',
                        style: const TextStyle(
                          color: Color(0xFF174C3C),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  if (footer != null) footer!,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PropertyFeature extends StatelessWidget {
  const _PropertyFeature({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: const Color(0xFF268064)),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ],
    );
  }
}
