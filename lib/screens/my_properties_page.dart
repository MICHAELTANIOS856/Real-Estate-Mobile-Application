import 'dart:async';

import 'package:flutter/material.dart';

import '../models/property.dart';
import '../services/properties_service.dart';
import '../widgets/property_card.dart';
import 'property_details_page.dart';

class OwnerPropertiesList extends StatefulWidget {
  const OwnerPropertiesList({super.key, required this.ownerId, this.stream});
  final Stream<List<Property>>? stream;
  final String ownerId;
  @override
  State<OwnerPropertiesList> createState() => _OwnerPropertiesState();
}

class _OwnerPropertiesState extends State<OwnerPropertiesList> {
  late Stream<List<Property>> properties;
  Timer? refresh;
  @override
  void initState() {
    super.initState();
    refresh = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    properties =
        widget.stream ?? PropertiesService.watchOwnerProperties(widget.ownerId);
  }

  @override
  void didUpdateWidget(covariant OwnerPropertiesList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ownerId != widget.ownerId ||
        oldWidget.stream != widget.stream) {
      properties =
          widget.stream ??
          PropertiesService.watchOwnerProperties(widget.ownerId);
    }
  }

  @override
  void dispose() {
    refresh?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Property>>(
      stream: properties,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('تعذر تحميل عقاراتك، حاول مرة أخرى'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final listings = snapshot.data!
            .where((property) => property.ownerId == widget.ownerId)
            .toList();
        if (listings.isEmpty) {
          return const Center(child: _NoListingsYet());
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
          itemCount: listings.length,
          separatorBuilder: (_, index) => const SizedBox(height: 18),
          itemBuilder: (context, index) {
            final property = listings[index];
            return PropertyCard(
              property: property,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PropertyDetailsPage(
                    property: property,
                    allowViewingRequest: false,
                  ),
                ),
              ),
              footer: _OwnerListingFooter(property: property),
            );
          },
        );
      },
    );
  }
}

/// Owner-only details inside the shared listing card.
class _OwnerListingFooter extends StatelessWidget {
  const _OwnerListingFooter({required this.property});

  final Property property;

  Future<void> _renew(BuildContext context) async {
    try {
      await PropertiesService.renewProperty(property);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تجديد الإعلان لمدة 7 أيام')),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر التجديد، حاول مرة أخرى')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final notice = property.renewalNotice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        const Divider(height: 1, color: Color(0xFFEDEAE3)),
        if (notice != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              notice,
              style: TextStyle(
                fontSize: 13,
                color: property.isExpired
                    ? Colors.red.shade800
                    : Colors.orange.shade900,
              ),
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF174C3C),
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('العقار ما زال متاحًا، تجديد 7 أيام'),
            onPressed: () => _renew(context),
          ),
        ),
      ],
    );
  }
}

/// Empty state that keeps the app's card language.
class _NoListingsYet extends StatelessWidget {
  const _NoListingsYet();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 22, 20, 32),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF174C3C), width: 1.5),
      ),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.home_work_outlined,
            size: 48,
            color: Color(0xFF174C3C),
          ),
          SizedBox(height: 16),
          Text(
            'لم تضف أي عقارات بعد',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF174C3C),
            ),
          ),
          SizedBox(height: 10),
          Text(
            'اضغط "أضف عقارك" وانشر أول عقار ليك',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Color(0xFF20302A)),
          ),
        ],
      ),
    );
  }
}
