part of '../../home_page.dart';

class _DashboardStatsSnapshot {
  const _DashboardStatsSnapshot({
    required this.updatedAt,
    required this.totalTokens,
    required this.inputTokens,
    required this.outputTokens,
    required this.totalRequests,
    required this.successRequests,
    required this.failedRequests,
    required this.avgRpm,
    required this.avgTpm,
    required this.successRate,
    required this.requestChangePct24h,
    required this.tokenChangePct24h,
  });

  final DateTime updatedAt;
  final int totalTokens;
  final int inputTokens;
  final int outputTokens;
  final int totalRequests;
  final int successRequests;
  final int failedRequests;
  final double avgRpm;
  final double avgTpm;
  final double successRate;
  final double requestChangePct24h;
  final double tokenChangePct24h;

  factory _DashboardStatsSnapshot.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> tokenUsage = Map<String, dynamic>.from(
        json['token_usage'] as Map? ?? <String, dynamic>{});
    final Map<String, dynamic> requestStats = Map<String, dynamic>.from(
        json['request_stats'] as Map? ?? <String, dynamic>{});
    final Map<String, dynamic> performance = Map<String, dynamic>.from(
        json['performance'] as Map? ?? <String, dynamic>{});

    final int totalRequests =
        int.tryParse(requestStats['total']?.toString() ?? '') ?? 0;
    final int successRequests =
        int.tryParse(requestStats['success']?.toString() ?? '') ?? 0;

    final double successRateFromTotal =
        totalRequests == 0 ? 0 : (successRequests / totalRequests) * 100;

    return _DashboardStatsSnapshot(
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '') ??
          DateTime.now(),
      totalTokens: int.tryParse(tokenUsage['total']?.toString() ?? '') ?? 0,
      inputTokens: int.tryParse(tokenUsage['input']?.toString() ?? '') ?? 0,
      outputTokens: int.tryParse(tokenUsage['output']?.toString() ?? '') ?? 0,
      totalRequests: totalRequests,
      successRequests: successRequests,
      failedRequests:
          int.tryParse(requestStats['failed']?.toString() ?? '') ?? 0,
      avgRpm: double.tryParse(performance['avg_rpm']?.toString() ?? '') ?? 0,
      avgTpm: double.tryParse(performance['avg_tpm']?.toString() ?? '') ?? 0,
      successRate:
          double.tryParse(requestStats['success_rate_pct']?.toString() ?? '') ??
              successRateFromTotal,
      requestChangePct24h:
          double.tryParse(requestStats['change_pct_24h']?.toString() ?? '') ??
              0,
      tokenChangePct24h:
          double.tryParse(tokenUsage['change_pct_24h']?.toString() ?? '') ?? 0,
    );
  }
}

class _DashboardTokenLogEntry {
  const _DashboardTokenLogEntry({
    required this.timestamp,
    required this.provider,
    required this.model,
    required this.inputTokens,
    required this.outputTokens,
    required this.totalTokens,
    required this.success,
  });

  final DateTime timestamp;
  final String provider;
  final String model;
  final int inputTokens;
  final int outputTokens;
  final int totalTokens;
  final bool success;
}
