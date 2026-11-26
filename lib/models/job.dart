import 'package:cloud_firestore/cloud_firestore.dart';

enum WorkArrangement {
  onsite('On-site'),
  remote('Remote'),
  hybrid('Hybrid');

  const WorkArrangement(this.label);
  final String label;

  static WorkArrangement parse(Object? value) {
    for (final item in WorkArrangement.values) {
      if (item.name == value) return item;
    }
    return WorkArrangement.onsite;
  }
}

enum EmploymentType {
  fullTime('full_time', 'Full-time'),
  partTime('part_time', 'Part-time'),
  internship('internship', 'Internship'),
  contract('contract', 'Contract');

  const EmploymentType(this.value, this.label);

  /// The text stored in Firestore (matches the security rules).
  final String value;
  final String label;

  static EmploymentType parse(Object? stored) {
    for (final item in EmploymentType.values) {
      if (item.value == stored) return item;
    }
    return EmploymentType.fullTime;
  }
}

enum JobStatus {
  draft('Draft'),
  published('Published'),
  closed('Closed');

  const JobStatus(this.label);
  final String label;

  static JobStatus parse(Object? value) {
    for (final item in JobStatus.values) {
      if (item.name == value) return item;
    }
    return JobStatus.draft;
  }
}

String _string(Object? value) => value is String ? value : '';

String? _nullableString(Object? value) {
  if (value is String && value.trim().isNotEmpty) return value;
  return null;
}

List<String> _stringList(Object? value) {
  if (value is! List) return <String>[];
  return value.whereType<String>().toList();
}

num? _number(Object? value) => value is num ? value : null;

DateTime? _date(Object? value) => value is Timestamp ? value.toDate() : null;

String _money(num amount) => '\u20B9${amount.round()}';

class Job {
  const Job({
    required this.id,
    required this.companyId,
    required this.title,
    required this.description,
    required this.location,
    required this.experienceRequired,
    this.responsibilities = const <String>[],
    this.workArrangement = WorkArrangement.onsite,
    this.employmentType = EmploymentType.fullTime,
    this.salaryMin,
    this.salaryMax,
    this.requiredSkills = const <String>[],
    this.status = JobStatus.draft,
    this.isDemo = false,
    this.applyUrl,
    this.sourceVerified = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String companyId;
  final String title;
  final String description;
  final List<String> responsibilities;
  final String location;
  final WorkArrangement workArrangement;
  final EmploymentType employmentType;
  final num? salaryMin;
  final num? salaryMax;
  final List<String> requiredSkills;
  final String experienceRequired;
  final JobStatus status;
  final bool isDemo;

  /// Link to the job on the company's official careers site (https).
  final String? applyUrl;

  /// True when an Admin opened the link and confirmed it is a real posting.
  final bool sourceVerified;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Salary text, only when the Admin supplied it. Otherwise null.
  String? get salaryText {
    final min = salaryMin;
    final max = salaryMax;
    if (min != null && max != null) return '${_money(min)} - ${_money(max)} / year';
    if (min != null) return 'From ${_money(min)} / year';
    if (max != null) return 'Up to ${_money(max)} / year';
    return null;
  }

  /// Safe parsing: missing or wrong-typed fields never crash the app.
  factory Job.fromMap(String id, Map<String, dynamic>? map) {
    final data = map ?? const <String, dynamic>{};
    return Job(
      id: id,
      companyId: _string(data['companyId']),
      title: _string(data['title']),
      description: _string(data['description']),
      responsibilities: _stringList(data['responsibilities']),
      location: _string(data['location']),
      workArrangement: WorkArrangement.parse(data['workArrangement']),
      employmentType: EmploymentType.parse(data['employmentType']),
      salaryMin: _number(data['salaryMin']),
      salaryMax: _number(data['salaryMax']),
      requiredSkills: _stringList(data['requiredSkills']),
      experienceRequired: _string(data['experienceRequired']),
      status: JobStatus.parse(data['status']),
      isDemo: data['isDemo'] == true,
      applyUrl: _nullableString(data['applyUrl']),
      sourceVerified: data['sourceVerified'] == true,
      createdAt: _date(data['createdAt']),
      updatedAt: _date(data['updatedAt']),
    );
  }

  Job copyWith({JobStatus? status, bool? sourceVerified, bool? isDemo}) {
    return Job(
      id: id,
      companyId: companyId,
      title: title,
      description: description,
      location: location,
      experienceRequired: experienceRequired,
      responsibilities: responsibilities,
      workArrangement: workArrangement,
      employmentType: employmentType,
      salaryMin: salaryMin,
      salaryMax: salaryMax,
      requiredSkills: requiredSkills,
      status: status ?? this.status,
      isDemo: isDemo ?? this.isDemo,
      applyUrl: applyUrl,
      sourceVerified: sourceVerified ?? this.sourceVerified,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  /// Exactly the fields the Firestore rules allow. Timestamps are added by
  /// the repository using the server clock. applyUrl and sourceVerified are
  /// only written when they have a value, so editing a job in the normal form
  /// never erases them.
  Map<String, dynamic> toMap() {
    return {
      'companyId': companyId,
      'title': title.trim(),
      'description': description.trim(),
      'responsibilities': responsibilities,
      'location': location.trim(),
      'workArrangement': workArrangement.name,
      'employmentType': employmentType.value,
      'salaryMin': salaryMin,
      'salaryMax': salaryMax,
      'requiredSkills': requiredSkills,
      'experienceRequired': experienceRequired.trim(),
      'status': status.name,
      'isDemo': isDemo,
      if (applyUrl != null) 'applyUrl': applyUrl,
      if (sourceVerified) 'sourceVerified': true,
    };
  }
}