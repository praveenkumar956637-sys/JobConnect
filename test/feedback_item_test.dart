import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/models/feedback_item.dart';

void main() {
  test('reads a complete feedback document', () {
    final when = DateTime.utc(2026, 11, 2, 6);
    final item = FeedbackItem.fromMap('f1', {
      'uid': 'u1',
      'email': ' asha@example.com ',
      'name': 'Asha Kumar',
      'category': 'bug',
      'message': 'The page is slow.',
      'status': 'new',
      'createdAt': Timestamp.fromDate(when),
    });
    expect(item.id, 'f1');
    expect(item.email, 'asha@example.com');
    expect(item.categoryLabel, 'Report a problem');
    expect(item.isNew, true);
    expect(item.createdAt!.toUtc(), when);
  });

  test('a reviewed message is not new', () {
    final item = FeedbackItem.fromMap('f2', {'status': 'reviewed'});
    expect(item.isNew, false);
  });

  test('missing or wrong-typed fields never crash', () {
    final item = FeedbackItem.fromMap('f3', {
      'uid': 5,
      'category': 'something-else',
      'message': null,
      'createdAt': 'yesterday',
    });
    expect(item.uid, '');
    expect(item.message, '');
    expect(item.categoryLabel, 'Other');
    expect(item.status, 'new');
    expect(item.createdAt, isNull);
    expect(FeedbackItem.fromMap('f4', null).isNew, true);
  });
}