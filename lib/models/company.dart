import 'package:cloud_firestore/cloud_firestore.dart';

enum VerificationStatus {
  unverified('Unverified'),
  pending('Pending review'),
  verified('Verified'),
  rejected('Rejected');

  const VerificationStatus(this.label);
  final String label;

  static VerificationStatus parse(Object? value) {
    for (final status in VerificationStatus.values) {
      if (status.name == value) return status;
    }
    return VerificationStatus.unverified;
  }
}

String _string(Object? value) => value is String ? value : '';

String? _nullableString(Object? value) {
  if (value is String && value.trim().isNotEmpty) return value;
  return null;
}

DateTime? _date(Object? value) => value is Timestamp ? value.toDate() : null;

class Company {
  const Company({
    required this.id,
    required this.name,
    required this.industry,
    required this.location,
    required this.description,
    this.website,
    this.careersUrl,
    this.logoUrl,
    this.isDemo = false,
    this.verificationStatus = VerificationStatus.unverified,
    this.published = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String industry;
  final String location;
  final String description;
  final String? website;
  final String? careersUrl;
  final String? logoUrl;
  final bool isDemo;
  final VerificationStatus verificationStatus;
  final bool published;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Safe parsing: missing or wrong-typed fields never crash the app.
  factory Company.fromMap(String id, Map<String, dynamic>? map) {
    final data = map ?? const <String, dynamic>{};
    return Company(
      id: id,
      name: _string(data['name']),
      industry: _string(data['industry']),
      location: _string(data['location']),
      description: _string(data['description']),
      website: _nullableString(data['website']),
      careersUrl: _nullableString(data['careersUrl']),
      logoUrl: _nullableString(data['logoUrl']),
      isDemo: data['isDemo'] == true,
      verificationStatus: VerificationStatus.parse(data['verificationStatus']),
      published: data['published'] == true,
      createdAt: _date(data['createdAt']),
      updatedAt: _date(data['updatedAt']),
    );
  }

  Company copyWith({
    bool? isDemo,
    VerificationStatus? verificationStatus,
    bool? published,
  }) {
    return Company(
      id: id,
      name: name,
      industry: industry,
      location: location,
      description: description,
      website: website,
      careersUrl: careersUrl,
      logoUrl: logoUrl,
      isDemo: isDemo ?? this.isDemo,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      published: published ?? this.published,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  /// Exactly the fields the Firestore rules allow. Timestamps are added by
  /// the repository using the server clock. careersUrl is only written when
  /// it has a value.
  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'industry': industry.trim(),
      'location': location.trim(),
      'description': description.trim(),
      'website': website,
      if (careersUrl != null) 'careersUrl': careersUrl,
      'logoUrl': logoUrl,
      'isDemo': isDemo,
      'verificationStatus': verificationStatus.name,
      'published': published,
    };
  }
}