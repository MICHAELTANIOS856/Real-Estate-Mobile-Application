import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/owner_contacts.dart';

/// Shows the listing owner's name and phone so a tenant can reach them.
///
/// Built-in samples have no owner, so this renders nothing for them. It also
/// renders nothing while the contact loads, and a short note when the owner has
/// not published a contact yet.
class OwnerContactCard extends StatefulWidget {
  const OwnerContactCard({super.key, required this.ownerId, this.fetch});

  final String? ownerId;
  final Future<OwnerContact?> Function(String ownerId)? fetch;

  @override
  State<OwnerContactCard> createState() => _OwnerContactCardState();
}

class _OwnerContactCardState extends State<OwnerContactCard> {
  Future<OwnerContact?>? _contact;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant OwnerContactCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ownerId != widget.ownerId) _load();
  }

  void _load() {
    final ownerId = widget.ownerId;
    if (ownerId == null || ownerId.isEmpty) {
      _contact = null;
      return;
    }
    _contact = (widget.fetch ?? OwnerContacts.fetch)(ownerId);
  }

  Future<void> _copyPhone(String phone) async {
    await Clipboard.setData(ClipboardData(text: phone));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('تم نسخ رقم المالك')));
  }

  @override
  Widget build(BuildContext context) {
    final contact = _contact;
    if (contact == null) return const SizedBox.shrink();
    return FutureBuilder<OwnerContact?>(
      future: contact,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }
        final owner = snapshot.data;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE7E4DC)),
          ),
          child: owner == null
              ? const Text(
                  'لسه مفيش بيانات تواصل للمالك. ابعت طلب معاينة وهيوصله اسمك ورقمك.',
                  style: TextStyle(color: Colors.black54, height: 1.6),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.support_agent_rounded,
                          color: Color(0xFF268064),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'للتواصل مع صاحب العقار',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF20302A),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(
                          Icons.person_outline,
                          size: 20,
                          color: Colors.black45,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            owner.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF20302A),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_outlined,
                          size: 20,
                          color: Colors.black45,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            owner.phone,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.start,
                            style: const TextStyle(
                              fontSize: 16,
                              color: Color(0xFF20302A),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'نسخ رقم المالك',
                          onPressed: () => _copyPhone(owner.phone),
                          icon: const Icon(
                            Icons.copy_rounded,
                            size: 20,
                            color: Color(0xFF268064),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        );
      },
    );
  }
}
