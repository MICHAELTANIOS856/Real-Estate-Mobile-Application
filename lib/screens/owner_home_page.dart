import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/property.dart';
import '../widgets/account_sheet.dart';
import '../widgets/app_header.dart';
import '../services/demo_properties.dart';
import '../services/viewing_requests_service.dart';
import 'add_property_page.dart';
import 'my_properties_page.dart';
import 'owner_viewing_requests_page.dart';

class OwnerHomePage extends StatefulWidget {
  const OwnerHomePage({
    super.key,
    required this.ownerId,
    this.stream,
    this.onSignOut,
    this.onAdd,
    this.requestsStream,
    this.stampContact,
  });
  final String ownerId;
  final Stream<List<Property>>? stream;
  final VoidCallback? onSignOut, onAdd;

  /// Unseen viewing-request count; injected in tests.
  final Stream<int>? requestsStream;

  /// Writes the owner's name and phone onto his requests; injected in tests.
  final Future<int> Function(String ownerId)? stampContact;

  @override
  State<OwnerHomePage> createState() => _OwnerHomePageState();
}

class _OwnerHomePageState extends State<OwnerHomePage> {
  Stream<int>? requests;

  @override
  void initState() {
    super.initState();
    final stamp =
        widget.stampContact ??
        (Firebase.apps.isEmpty
            ? null
            : ViewingRequestsService.stampOwnerContact);
    if (stamp != null) {
      _stampOwnerContact(stamp);
    }
    requests =
        widget.requestsStream ??
        (Firebase.apps.isEmpty
            ? null
            : ViewingRequestsService.watchUnseenCount(widget.ownerId));
  }

  /// Records who each request belongs to, silently, when the owner's app starts.
  Future<void> _stampOwnerContact(
    Future<int> Function(String ownerId) stamp,
  ) async {
    try {
      await stamp(widget.ownerId);
    } catch (_) {
      // Nothing to show; the next app start tries again.
    }
  }

  void openRequests() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OwnerViewingRequestsPage(ownerId: widget.ownerId),
      ),
    );
  }

  /// The same account sheet the consumer side opens from its profile icon.
  Future<void> openAccount() async {
    final user = Firebase.apps.isEmpty
        ? null
        : FirebaseAuth.instance.currentUser;
    await showAccountSheet(
      context,
      name: user?.displayName?.isNotEmpty == true
          ? user!.displayName!
          : 'حسابي',
      email: user?.email ?? '',
      onSignOut: widget.onSignOut != null
          ? () async => widget.onSignOut!()
          : () async {
              await FirebaseAuth.instance.signOut();
            },
    );
  }

  Future<void> openAddProperty() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddPropertyPage()),
    );
    if (added == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تم نشر عقارك بنجاح')));
    }
  }

  Future<void> showDebugMenu(String action) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          action == 'create'
              ? 'إضافة أو تجديد 8 عقارات وهمية؟'
              : 'حذف عقاراتك التجريبية؟',
        ),
        content: const Text(
          'للاختبار فقط. لا يتم تغيير العقارات الحقيقية. طلبات المعاينة التجريبية تبقى كسجل اختبار.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      if (action == 'create') {
        await DemoProperties.create();
      } else {
        await DemoProperties.remove();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تحديث العقارات التجريبية فقط')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'تعذر تحديث التجربة. تأكد من قواعد Firestore والاتصال',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: requests,
      initialData: 0,
      builder: (context, snapshot) {
        final newCount = snapshot.data ?? 0;
        return Scaffold(
          backgroundColor: const Color(0xFFF6F4EF),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: AppHeader(
                    title: 'عقاراتي',
                    subtitle: 'عقاراتك وطلبات المعاينة',
                    actions: [
                      OwnerRequestsButton(
                        count: newCount,
                        onPressed: openRequests,
                      ),
                      if (kDebugMode)
                        PopupMenuButton<String>(
                          tooltip: 'بيانات تجريبية',
                          onSelected: showDebugMenu,
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'create',
                              child: Text('إضافة عقارات تجريبية'),
                            ),
                            PopupMenuItem(
                              value: 'remove',
                              child: Text('حذف عقاراتي التجريبية'),
                            ),
                          ],
                        ),
                      IconButton(
                        tooltip: 'حسابي',
                        onPressed: openAccount,
                        icon: const Icon(
                          Icons.account_circle_rounded,
                          color: Color(0xFF174C3C),
                          size: 27,
                        ),
                      ),
                    ],
                  ),
                ),
                if (newCount > 0)
                  OwnerRequestsBanner(count: newCount, onTap: openRequests),
                Expanded(
                  child: OwnerPropertiesList(
                    ownerId: widget.ownerId,
                    stream: widget.stream,
                  ),
                ),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: const Color(0xFF174C3C),
            foregroundColor: Colors.white,
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            icon: const Icon(Icons.add_home_work_outlined),
            label: const Text('أضف عقارك'),
            onPressed: widget.onAdd ?? openAddProperty,
          ),
        );
      },
    );
  }
}
