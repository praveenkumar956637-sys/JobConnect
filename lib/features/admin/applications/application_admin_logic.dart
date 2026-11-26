import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../models/application.dart';

/// Applications with the chosen status, or all of them when [status] is null.
List<JobApplication> filterApplications(
  List<JobApplication> all,
  ApplicationStatus? status,
) {
  if (status == null) return all;
  return [
    for (final application in all)
      if (application.status == status) application,
  ];
}

/// One entry for an application's statusHistory list. The device clock is
/// used because server timestamps cannot live inside a list.
Map<String, Object> newHistoryEntry(ApplicationStatus status, DateTime now) {
  return {
    'status': status.value,
    'at': Timestamp.fromDate(now),
  };
}

/// Users have no profile record, so Admins see a short applicant id.
String shortId(String uid) =>
    uid.length <= 8 ? uid : '${uid.substring(0, 8)}...';