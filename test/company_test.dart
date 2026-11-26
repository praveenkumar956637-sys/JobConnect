import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/models/company.dart';

void main() {
  group('Company.fromMap', () {
    test('handles missing and wrong-typed fields without crashing', () {
      final company = Company.fromMap('abc', {
        'name': 123,
        'published': 'yes',
        'verificationStatus': 'bogus',
        'website': '   ',
      });
      expect(company.id, 'abc');
      expect(company.name, '');
      expect(company.published, false);
      expect(company.verificationStatus, VerificationStatus.unverified);
      expect(company.website, isNull);
      expect(company.createdAt, isNull);
    });

    test('handles a null map', () {
      final company = Company.fromMap('x', null);
      expect(company.name, '');
      expect(company.isDemo, false);
    });

    test('reads valid data including timestamps', () {
      final created = DateTime.utc(2026, 10, 27, 10);
      final company = Company.fromMap('c1', {
        'name': 'Sample Co',
        'industry': 'IT',
        'location': 'Chennai',
        'description': 'Demo',
        'website': 'https://example.com',
        'logoUrl': 'https://example.com/logo.png',
        'isDemo': true,
        'verificationStatus': 'verified',
        'published': true,
        'createdAt': Timestamp.fromDate(created),
      });
      expect(company.name, 'Sample Co');
      expect(company.isDemo, true);
      expect(company.published, true);
      expect(company.verificationStatus, VerificationStatus.verified);
      expect(company.createdAt?.toUtc(), created);
    });
  });

  test('toMap contains only the fields the Firestore rules allow', () {
    const company = Company(
      id: 'c1',
      name: '  Sample Co ',
      industry: 'IT',
      location: 'Chennai',
      description: 'Demo',
    );
    final map = company.toMap();
    expect(map.keys.toSet(), {
      'name',
      'industry',
      'location',
      'description',
      'website',
      'logoUrl',
      'isDemo',
      'verificationStatus',
      'published',
    });
    expect(map['name'], 'Sample Co');
    expect(map['verificationStatus'], 'unverified');
    expect(map['published'], false);
  });
}