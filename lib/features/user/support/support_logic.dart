const int feedbackMinLength = 10;
const int feedbackMaxLength = 2000;

/// The values match the categories allowed by the Firestore rules.
enum FeedbackCategory {
  bug('bug', 'Report a problem'),
  suggestion('suggestion', 'Suggestion'),
  jobPosting('job_posting', 'Job or company issue'),
  account('account', 'Account or profile'),
  other('other', 'Other');

  const FeedbackCategory(this.value, this.label);

  final String value;
  final String label;
}

String? validateFeedbackMessage(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return 'Write your feedback';
  if (text.length < feedbackMinLength) {
    return 'Please write at least $feedbackMinLength characters';
  }
  if (text.length > feedbackMaxLength) {
    return 'Please keep it under $feedbackMaxLength characters';
  }
  return null;
}