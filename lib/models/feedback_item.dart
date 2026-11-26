import 'package:cloud_firestore/cloud_firestore.dart';

import '../features/user/support/support_logic.dart';

/// One piece of feedback sent by a user (collection "feedback").
class FeedbackItem {
  const FeedbackItem({
    required this.id,
    required this.uid,
    this.email = '',
    this.name = '',
    required this.categoryValue,
    required this.message,
    this.status = 'new',
    this.createdAt,
  });

  final String id;
  final String uid;
  final String email;
  final String name;
  final String categoryValue;
  final String message;
  final String status;
  final DateTime? createdAt;

  bool get isNew => status != 'reviewed';

  String get categoryLabel {
    for (final category in FeedbackCategory.values) {
      if (category.value == categoryValue) return category.label;
    }
    return 'Other';
  }

  factory FeedbackItem.fromMap(String id, Map<String, dynamic>? data) {
    final map = data ?? const <String, dynamic>{};
    String text(Object? v) => v is String ? v.trim() : '';
    final created = map['createdAt'];
    return FeedbackItem(
      id: id,
      uid: text(map['uid']),
      email: text(map['email']),
      name: text(map['name']),
      categoryValue: text(map['category']),
      message: text(map['message']),
      status: text(map['status']).isEmpty ? 'new' : text(map['status']),
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}