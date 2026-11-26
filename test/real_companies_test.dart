import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/core/utils/open_link.dart';
import 'package:jobconnect/models/company.dart';
import 'package:jobconnect/repositories/company_repository.dart';
import 'package:jobconnect/services/demo_cleanup_service.dart';
import 'package:jobconnect/services/real_company_logic.dart';
import 'package:jobconnect/services/real_company_service.dart';

const _expectedNames = [
  'TCS', 'Infosys', 'Wipro', 'HCLTech', 'Tech Mahindra', 'Zoho', 'Freshworks',
  'Cognizant', 'Accenture', 'Capgemini', 'LTIMindtree', 'Mphasis', 'Hexaware',
  'IBM', 'Oracle', 'Microsoft', 'Google', 'Amazon', 'Deloitte', 'CGI',
];

const _allowedKeys = {
  'name', 'industry', 'location', 'description', 'website', 'careersUrl',
  'logoUrl', 'isDemo', 'verificationStatus', 'published', 'createdAt',
  'updatedAt',
};

String _datasetText() =>
    File('assets/data/real_companies.json').readAsStringSync();

Company _company(String id, String name, {String? website}) => Company(
      id: id,
      name: name,
      industry: 'IT',
      location: 'Somewhere',
      description: 'A company.',
      website: website,
    );

class _FakeStore implements CompanyStore {
  _FakeStore([List<Company>? existing]) : existing = existing ?? <Company>[];

  final List<Company> existing;
  final List<Company> saved = [];

  @override
  Future<List<Company>> fetchAll() async => [...existing, ...saved];

  @override
  Future<int> addMany(List<Company> companies) async {
    saved.addAll(companies);
    return companies.length;
  }
}

void main() {
  group('dataset file', () {
    test('has the 20 required companies, in order', () {
      final parsed = parseRealCompanies(_datasetText());
      expect(parsed.skipped, 0);
      expect(parsed.companies.map((c) => c.name).toList(), _expectedNames);
    });

    test('ids are unique and use the real_ prefix', () {
      final ids = parseRealCompanies(_datasetText()).companies.map((c) => c.id);
      expect(ids.toSet().length, 20);
      expect(ids.every((id) => id.startsWith('real_')), isTrue);
    });

    test('every entry is a real, unpublished, pending company with https links',
        () {
      for (final c in parseRealCompanies(_datasetText()).companies) {
        expect(c.isDemo, isFalse, reason: c.name);
        expect(c.published, isFalse, reason: c.name);
        expect(c.verificationStatus, VerificationStatus.pending, reason: c.name);
        expect(isHttpsUrl(c.website), isTrue, reason: c.name);
        expect(isHttpsUrl(c.careersUrl), isTrue, reason: c.name);
        expect(c.description.toLowerCase().contains('fictional'), isFalse);
      }
    });

    test('what is saved only uses fields the Firestore rules allow', () {
      for (final c in parseRealCompanies(_datasetText()).companies) {
        expect(_allowedKeys.containsAll(c.toMap().keys), isTrue, reason: c.name);
      }
    });
  });

  group('parseRealCompanies', () {
    String one(String body) => '{"companies":[$body]}';
    const good =
        '"id":"real_x","name":"X","industry":"IT","location":"L","description":"D","website":"https://x.com"';

    test('accepts a valid entry', () {
      expect(parseRealCompanies(one('{$good}')).companies.length, 1);
    });

    test('skips entries that are unsafe or incomplete', () {
      const bad = [
        '{"id":"demo_x","name":"X","industry":"IT","location":"L","description":"D","website":"https://x.com"}',
        '{"id":"real_x","name":"","industry":"IT","location":"L","description":"D","website":"https://x.com"}',
        '{"id":"real_x","name":"X","industry":"IT","location":"L","description":"D","website":"http://x.com"}',
        '{"id":"real_x","name":"X","industry":"IT","location":"L","description":"D"}',
        '{$good,"careersUrl":"http://x.com/jobs"}',
        '"not an object"',
      ];
      for (final entry in bad) {
        final parsed = parseRealCompanies(one(entry));
        expect(parsed.companies, isEmpty, reason: entry);
        expect(parsed.skipped, 1, reason: entry);
      }
    });

    test('skips a repeated id', () {
      final parsed = parseRealCompanies(one('{$good},{$good}'));
      expect(parsed.companies.length, 1);
      expect(parsed.skipped, 1);
    });

    test('throws a readable error for bad files', () {
      expect(() => parseRealCompanies('nope'),
          throwsA(isA<RealCompanyException>()));
      expect(() => parseRealCompanies('{"x":1}'),
          throwsA(isA<RealCompanyException>()));
    });
  });

  group('duplicate detection', () {
    final candidates = [
      _company('real_tcs', 'TCS', website: 'https://www.tcs.com'),
      _company('real_wipro', 'Wipro', website: 'https://www.wipro.com'),
      _company('real_ibm', 'IBM', website: 'https://www.ibm.com'),
      _company('real_zoho', 'Zoho', website: 'https://www.zoho.com'),
    ];

    test('same id', () {
      final dup = findDuplicates(candidates, [_company('real_tcs', 'Other')]);
      expect(dup.keys, ['real_tcs']);
    });

    test('same name ignoring case and punctuation', () {
      final dup = findDuplicates(candidates, [_company('abc', 'w.i.p.r.o')]);
      expect(dup.keys, ['real_wipro']);
    });

    test('same website host, with or without www', () {
      final dup = findDuplicates(
        candidates,
        [_company('abc', 'International Business Machines', website: 'https://ibm.com/in')],
      );
      expect(dup.keys, ['real_ibm']);
    });

    test('nothing matches when the list is empty or unrelated', () {
      expect(findDuplicates(candidates, []), isEmpty);
      expect(findDuplicates(candidates, [_company('z', 'Unrelated Co')]), isEmpty);
    });

    test('duplicates cannot be selected', () {
      final catalog = RealCompanyCatalog(
        companies: candidates,
        duplicates: {'real_tcs': 'Already added'},
        skippedInvalid: 0,
      );
      expect(catalog.selectableIds, {'real_wipro', 'real_ibm', 'real_zoho'});
    });
  });

  group('selection', () {
    test('toggleId adds and removes without changing the original', () {
      const start = <String>{'a'};
      final added = toggleId(start, 'b');
      expect(added, {'a', 'b'});
      expect(toggleId(added, 'a'), {'b'});
      expect(start, {'a'});
    });
  });

  group('RealCompanyService', () {
    RealCompanyService serviceFor(_FakeStore store) =>
        RealCompanyService(store: store, loadText: () async => _datasetText());

    test('fetch loads 20 companies and marks none as duplicates on an empty database',
        () async {
      final catalog = await serviceFor(_FakeStore()).fetch();
      expect(catalog.companies.length, 20);
      expect(catalog.duplicates, isEmpty);
    });

    test('fetch flags companies that already exist', () async {
      final store = _FakeStore([
        _company('abc', 'Tata Consultancy Services', website: 'https://www.tcs.com'),
        _company('def', 'Infosys'),
      ]);
      final catalog = await serviceFor(store).fetch();
      expect(catalog.duplicates.keys.toSet(), {'real_tcs', 'real_infosys'});
    });

    test('fetch reports a missing file clearly', () async {
      final service = RealCompanyService(
        store: _FakeStore(),
        loadText: () async => throw Exception('missing'),
      );
      expect(service.fetch(), throwsA(isA<RealCompanyException>()));
    });

    test('addSelected saves only the chosen, new companies', () async {
      final store = _FakeStore([_company('abc', 'Infosys')]);
      final service = serviceFor(store);
      final catalog = await service.fetch();
      final chosen = catalog.companies
          .where((c) => c.id == 'real_infosys' || c.id == 'real_wipro')
          .toList();

      final outcome = await service.addSelected(chosen, verifyAndPublish: false);

      expect(outcome.added, 1);
      expect(outcome.skippedNames, ['Infosys']);
      expect(store.saved.map((c) => c.id), ['real_wipro']);
      expect(outcome.summary, contains('Added 1 company'));
      expect(outcome.summary, contains('Infosys'));
    });

    test('saved companies are pending and unpublished by default', () async {
      final store = _FakeStore();
      final service = serviceFor(store);
      final catalog = await service.fetch();
      await service.addSelected([catalog.companies.first],
          verifyAndPublish: false);
      final saved = store.saved.single;
      expect(saved.verificationStatus, VerificationStatus.pending);
      expect(saved.published, isFalse);
      expect(saved.isDemo, isFalse);
      expect(saved.toMap()['careersUrl'], isNotNull);
    });

    test('verify and publish saves verified, published companies', () async {
      final store = _FakeStore();
      final service = serviceFor(store);
      final catalog = await service.fetch();
      await service.addSelected(catalog.companies.take(3).toList(),
          verifyAndPublish: true);
      expect(store.saved.length, 3);
      expect(store.saved.every((c) => c.published), isTrue);
      expect(store.saved.every(
              (c) => c.verificationStatus == VerificationStatus.verified),
          isTrue);
    });

    test('adding the same selection twice never duplicates', () async {
      final store = _FakeStore();
      final service = serviceFor(store);
      final catalog = await service.fetch();
      final picks = catalog.companies.take(5).toList();
      await service.addSelected(picks, verifyAndPublish: false);
      final second = await service.addSelected(picks, verifyAndPublish: false);
      expect(second.added, 0);
      expect(second.skippedNames.length, 5);
      expect(store.saved.length, 5);
    });

    test('nothing selected saves nothing', () async {
      final store = _FakeStore();
      final outcome =
          await serviceFor(store).addSelected([], verifyAndPublish: false);
      expect(outcome.added, 0);
      expect(store.saved, isEmpty);
    });
  });

  group('Company careersUrl', () {
    test('is read from a map and written back', () {
      final c = Company.fromMap('x', {
        'name': 'X',
        'careersUrl': 'https://x.com/careers',
      });
      expect(c.careersUrl, 'https://x.com/careers');
      expect(c.toMap()['careersUrl'], 'https://x.com/careers');
    });

    test('is left out of the saved map when empty', () {
      final c = Company.fromMap('x', {'name': 'X'});
      expect(c.careersUrl, isNull);
      expect(c.toMap().containsKey('careersUrl'), isFalse);
    });
  });

  group('demo cleanup safety', () {
    test('only records with a demo_ id AND isDemo are matched', () {
      expect(isClearlyDemo('demo_c001', {'isDemo': true}), isTrue);
      expect(isClearlyDemo('demo_c001', {'isDemo': false}), isFalse);
      expect(isClearlyDemo('demo_c001', {}), isFalse);
      expect(isClearlyDemo('real_tcs', {'isDemo': true}), isFalse);
      expect(isClearlyDemo('abc123', {'isDemo': true}), isFalse);
      expect(isClearlyDemo('demo_c001', null), isFalse);
    });
  });

  group('safeWebUri', () {
    test('accepts web links only', () {
      expect(safeWebUri('https://www.tcs.com/careers')?.host, 'www.tcs.com');
      expect(safeWebUri('http://example.com'), isNotNull);
      expect(safeWebUri('javascript:alert(1)'), isNull);
      expect(safeWebUri('file:///etc/passwd'), isNull);
      expect(safeWebUri('tcs.com'), isNull);
      expect(safeWebUri(null), isNull);
      expect(safeWebUri(''), isNull);
    });
  });
}