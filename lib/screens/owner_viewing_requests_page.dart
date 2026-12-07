import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/viewing_request.dart';
import '../services/viewing_requests_service.dart';

/// App bar action with the number of requests the owner has not opened yet.
class OwnerRequestsButton extends StatelessWidget {
  const OwnerRequestsButton({
    super.key,
    required this.count,
    required this.onPressed,
  });

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'طلبات المعاينة',
      onPressed: onPressed,
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: const Color(0xFFB3261E),
        label: Text(count > 99 ? '+99' : '$count'),
        child: const Icon(Icons.event_available_outlined),
      ),
    );
  }
}

/// Invitation above the owner's listings when requests are waiting.
class OwnerRequestsBanner extends StatelessWidget {
  const OwnerRequestsBanner({
    super.key,
    required this.count,
    required this.onTap,
  });

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Material(
        color: const Color(0xFFE8F1EC),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(
                  Icons.event_available_rounded,
                  color: Color(0xFF174C3C),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        count == 1
                            ? 'عندك طلب معاينة جديد'
                            : 'عندك $count طلبات معاينة جديدة',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF20302A),
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'اضغط لعرض بيانات المستأجرين والمواعيد',
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_left, color: Color(0xFF174C3C)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The viewing requests tenants sent on this owner's listings.
class OwnerViewingRequestsPage extends StatefulWidget {
  const OwnerViewingRequestsPage({
    super.key,
    required this.ownerId,
    this.stream,
    this.markSeen,
    this.now,
  });

  final String ownerId;
  final Stream<List<ViewingRequest>>? stream;
  final Future<void> Function(List<String> ids)? markSeen;

  /// Fixed clock for tests.
  final DateTime? now;

  @override
  State<OwnerViewingRequestsPage> createState() =>
      _OwnerViewingRequestsPageState();
}

class _OwnerViewingRequestsPageState extends State<OwnerViewingRequestsPage> {
  Stream<List<ViewingRequest>>? _requests;
  final Set<String> _newOnOpen = {};
  final Set<String> _marking = {};

  @override
  void initState() {
    super.initState();
    if (widget.stream == null && Firebase.apps.isNotEmpty) {
      _stampOwnerContact();
    }
    _requests =
        widget.stream ??
        (Firebase.apps.isEmpty
            ? null
            : ViewingRequestsService.watchOwnerRequests(widget.ownerId));
  }

  /// Stores the owner's name and phone on his requests that lack them.
  Future<void> _stampOwnerContact() async {
    try {
      await ViewingRequestsService.stampOwnerContact(widget.ownerId);
    } catch (_) {
      // The requests still load; the next visit tries again.
    }
  }

  /// Marks freshly arrived requests as seen, once per request.
  void _scheduleMarkSeen(List<ViewingRequest> requests) {
    final fresh = <String>[];
    for (final request in requests) {
      if (!request.isNew) continue;
      _newOnOpen.add(request.id);
      if (_marking.add(request.id)) fresh.add(request.id);
    }
    if (fresh.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await (widget.markSeen ?? ViewingRequestsService.markSeen)(fresh);
      } catch (_) {
        // Retry on the next snapshot; the badge stays until it succeeds.
        _marking.removeAll(fresh);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final requests = _requests;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4EF),
      appBar: AppBar(
        title: const Text('طلبات المعاينة'),
        backgroundColor: const Color(0xFFF6F4EF),
        foregroundColor: const Color(0xFF20302A),
      ),
      body: SafeArea(
        child: requests == null
            ? const _EmptyRequests()
            : StreamBuilder<List<ViewingRequest>>(
                stream: requests,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'تعذر تحميل طلبات المعاينة. تحقق من الاتصال ثم حاول مرة أخرى.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final list = snapshot.data!;
                  _scheduleMarkSeen(list);
                  if (list.isEmpty) return const _EmptyRequests();
                  final newCount = list
                      .where((request) => _newOnOpen.contains(request.id))
                      .length;
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                    itemCount: list.length + 1,
                    separatorBuilder: (_, index) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return _SummaryCard(
                          total: list.length,
                          newCount: newCount,
                        );
                      }
                      return _RequestCard(
                        request: list[index - 1],
                        isNew: _newOnOpen.contains(list[index - 1].id),
                        now: widget.now,
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.total, required this.newCount});

  final int total;
  final int newCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF174C3C),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_available_rounded, color: Colors.white),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$total طلب معاينة',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  newCount > 0
                      ? 'منهم $newCount طلب جديد'
                      : 'كل الطلبات اتفتحت',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request, required this.isNew, this.now});

  final ViewingRequest request;
  final bool isNew;
  final DateTime? now;

  Future<void> _copyPhone(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: request.customerPhone));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('تم نسخ رقم المستأجر')));
  }

  @override
  Widget build(BuildContext context) {
    final initial = request.customerName.isEmpty
        ? '؟'
        : request.customerName.substring(0, 1);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isNew ? const Color(0xFF268064) : const Color(0xFFE7E4DC),
          width: isNew ? 1.6 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: const Color(0xFFE8F1EC),
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Color(0xFF174C3C),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.customerName.isEmpty
                          ? 'مستخدم'
                          : request.customerName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF20302A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      request.arrivedLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black45,
                      ),
                    ),
                  ],
                ),
              ),
              if (isNew)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF268064),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'جديد',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _InfoRow(
            icon: Icons.phone_outlined,
            text: request.customerPhone,
            textDirection: TextDirection.ltr,
            trailing: IconButton(
              tooltip: 'نسخ رقم المستأجر',
              onPressed: () => _copyPhone(context),
              icon: const Icon(
                Icons.copy_rounded,
                size: 19,
                color: Color(0xFF268064),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _InfoRow(icon: Icons.home_work_outlined, text: request.propertyTitle),
          if (request.ownerName.isNotEmpty) ...[
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.person_pin_outlined,
              text: 'صاحب العقار: ${request.ownerName}',
            ),
          ],
          if (request.ownerPhone.isNotEmpty) ...[
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.call_outlined,
              text: request.ownerPhone,
              textDirection: TextDirection.ltr,
            ),
          ],
          const SizedBox(height: 8),
          _InfoRow(
            icon: Icons.calendar_month_outlined,
            text: request.requestedLabel,
            textDirection: TextDirection.ltr,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.text,
    this.trailing,
    this.textDirection,
  });

  final IconData icon;
  final String text;
  final Widget? trailing;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: Colors.black45),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            textDirection: textDirection,
            style: const TextStyle(fontSize: 15, color: Color(0xFF20302A)),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _EmptyRequests extends StatelessWidget {
  const _EmptyRequests();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: const Color(0xFFE7E4DC)),
              ),
              child: const Icon(
                Icons.event_note_outlined,
                size: 40,
                color: Color(0xFF268064),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'لا توجد طلبات معاينة بعد',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Color(0xFF20302A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'طلبات المستأجرين على عقاراتك هتظهر هنا ببيانات التواصل والموعد.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}
