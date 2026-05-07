class QuotaPeriod {
  final int quota;
  final int used;
  final int remain;
  final bool isPercent;

  const QuotaPeriod({
    required this.quota,
    required this.used,
    required this.remain,
    this.isPercent = false,
  });

  double get usagePercent => quota > 0 ? (used / quota) * 100 : 0;

  String get displayValue {
    if (isPercent) {
      final pct = used / 100.0;
      return '${pct.toStringAsFixed(1)}%';
    }
    return '$used/$quota';
  }

  factory QuotaPeriod.fromJson(Map<String, dynamic> json) {
    return QuotaPeriod(
      quota: (json['quota'] as num).toInt(),
      used: (json['used'] as num).toInt(),
      remain: (json['remain'] as num).toInt(),
    );
  }
}

class ProviderQuotas {
  final String providerName;
  final QuotaPeriod? fiveHour;
  final QuotaPeriod? oneWeek;
  final QuotaPeriod? oneMonth;
  final String? error;
  final DateTime? planEndDate;
  final DateTime? checkedAt;
  final String? modelsUrl;

  const ProviderQuotas({
    required this.providerName,
    this.fiveHour,
    this.oneWeek,
    this.oneMonth,
    this.error,
    this.planEndDate,
    this.checkedAt,
    this.modelsUrl,
  });

  bool get hasError => error != null;
}
