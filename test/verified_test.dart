import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/models/company.dart';
import 'package:jobconnect/services/verified_providers.dart';

Company company(String id, VerificationStatus status) => Company(
      id: id,
      name: id,
      industry: 'IT',
      location: 'Chennai',
      description: 'd',
      verificationStatus: status,
    );

void main() {
  test('only verified companies are returned', () {
    final ids = verifiedCompanyIds([
      company('a', VerificationStatus.verified),
      company('b', VerificationStatus.pending),
      company('c', VerificationStatus.rejected),
      company('d', VerificationStatus.unverified),
      company('e', VerificationStatus.verified),
    ]);
    expect(ids, {'a', 'e'});
  });

  test('an empty list gives an empty set', () {
    expect(verifiedCompanyIds(const []), isEmpty);
  });
}