import 'package:cloud_firestore/cloud_firestore.dart';

/// A tenant's viewing request, as stored in `viewing_requests`.
class ViewingRequest {
  const ViewingRequest({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.propertyId,
    required this.propertyTitle,
    required this.location,
    required this.governorate,
    required this.requestedTime,
    required this.status,
    this.requestedDate,
    this.userId,
    this.ownerId,
    this.ownerName = '',
    this.ownerPhone = '',
    this.isSample = false,
    this.createdAt,
    this.seenAt,
  });

  final String id;
  final String customerName;
  final String customerPhone;
  final String propertyId;
  final String propertyTitle;
  final String location;
  final String governorate;
  final DateTime? requestedDate;
  final String requestedTime;
  final String status;
  final String? userId;
  final String? ownerId;

  /// The listing owner's name and phone, stored on the request by the owner's
  /// own app. Only the owner can read this document, so a consumer never sees
  /// an owner's contact details.
  final String ownerName;
  final String ownerPhone;

  final bool isSample;
  final DateTime? createdAt;

  /// Set by the owner the first time they open the requests screen.
  final DateTime? seenAt;

  /// A request the owner has not opened yet.
  bool get isNew => seenAt == null;

  /// Requests on the app's built-in samples have no owner to deliver to.
  bool get isSampleRequest => isSample || propertyId.startsWith('sample_');

  String get requestedDayLabel {
    final date = requestedDate;
    if (date == null) return '';
    final local = date.toLocal();
    return '${local.day}/${local.month}/${local.year}';
  }

  String get requestedLabel {
    final day = requestedDayLabel;
    return day.isEmpty ? requestedTime : '$day - $requestedTime';
  }

  String get arrivedLabel => relativeArrival(createdAt);

  factory ViewingRequest.fromData(String id, Map<String, dynamic> data) {
    return ViewingRequest(
      id: id,
      customerName: (data['customerName'] as String?)?.trim() ?? '',
      customerPhone: (data['customerPhone'] as String?)?.trim() ?? '',
      propertyId: data['propertyId'] as String? ?? '',
      propertyTitle: data['propertyTitle'] as String? ?? '',
      location: data['location'] as String? ?? '',
      governorate: data['governorate'] as String? ?? '',
      requestedDate: (data['requestedDate'] as Timestamp?)?.toDate(),
      requestedTime: data['requestedTime'] as String? ?? '',
      status: data['status'] as String? ?? '',
      userId: data['userId'] as String?,
      ownerId: data['ownerId'] as String?,
      ownerName: (data['ownerName'] as String?)?.trim() ?? '',
      ownerPhone: (data['ownerPhone'] as String?)?.trim() ?? '',
      isSample: data['isSample'] == true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      seenAt: (data['seenAt'] as Timestamp?)?.toDate(),
    );
  }

  factory ViewingRequest.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) => ViewingRequest.fromData(doc.id, doc.data() ?? const <String, dynamic>{});

  /// Short Arabic text for when the request arrived.
  static String relativeArrival(DateTime? at, {DateTime? now}) {
    if (at == null) return '';
    final current = now ?? DateTime.now();
    final difference = current.difference(at);
    if (difference.inMinutes < 1) return 'الآن';
    if (difference.inMinutes < 60) return 'منذ ${difference.inMinutes} دقيقة';
    if (difference.inHours < 24) return 'منذ ${difference.inHours} ساعة';
    if (difference.inDays == 1) return 'منذ يوم';
    if (difference.inDays < 30) return 'منذ ${difference.inDays} يوم';
    final local = at.toLocal();
    return '${local.day}/${local.month}/${local.year}';
  }
}
