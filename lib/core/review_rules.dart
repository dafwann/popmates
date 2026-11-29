/// Pure business logic functions for Reviews and Ratings (FR-30, FR-33).
library;

/// Calculates the average rating from a collection of ratings.
///
/// Scale: 1 to 10.
/// Returns 0.0 if [ratings] is empty.
/// Rounded to 1 decimal place (e.g. 8.333 -> 8.3).
double calculateMatesAverage(Iterable<num> ratings) {
  if (ratings.isEmpty) return 0.0;
  final total = ratings.fold<double>(0.0, (sum, r) => sum + r.toDouble());
  final avg = total / ratings.length;
  return (avg * 10).round() / 10;
}

/// Formats an average score to 1 decimal place (e.g. "8.3", "8.0").
String formatAverageScore(double score) {
  return score.toStringAsFixed(1);
}

/// Computes Watched count (count of tickets with status 'finished').
int calculateWatchedCount(Iterable<String> ticketStatuses) {
  return ticketStatuses.where((s) => s.toLowerCase() == 'finished').length;
}

/// Computes Reviews count (count of reviews linked to a group/solo plan, i.e. planId != null).
int calculatePlanReviewsCount(Iterable<String?> planIds) {
  return planIds.where((id) => id != null && id.isNotEmpty).length;
}
