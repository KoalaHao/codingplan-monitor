class QuotaRemap {
  final String path;
  final String quotaKey;
  final String usedKey;
  final String remainKey;
  final String type;

  const QuotaRemap({
    required this.path,
    required this.quotaKey,
    required this.usedKey,
    required this.remainKey,
    this.type = 'raw',
  });

  factory QuotaRemap.fromJson(Map<String, dynamic> json) {
    return QuotaRemap(
      path: json['path'] as String? ?? '',
      quotaKey: json['quota'] as String? ?? '',
      usedKey: json['used'] as String? ?? '',
      remainKey: json['remain'] as String? ?? '',
      type: json['type'] as String? ?? 'raw',
    );
  }

  bool get isConfigured => path.isNotEmpty;
  bool get isPercent => type == 'percent';
}

class ProviderConfig {
  final String name;
  final String apiUrl;
  final String apiKey;
  final Map<String, String> headers;
  final String cookies;
  final String method;
  final String body;
  final bool cookieAuth;
  final QuotaRemap? fiveHourRemap;
  final QuotaRemap? oneWeekRemap;
  final QuotaRemap? oneMonthRemap;
  final DateTime? planEndDate;
  final String? modelsUrl;

  const ProviderConfig({
    required this.name,
    required this.apiUrl,
    required this.apiKey,
    required this.headers,
    this.cookies = '',
    this.method = 'GET',
    this.body = '',
    this.cookieAuth = false,
    this.fiveHourRemap,
    this.oneWeekRemap,
    this.oneMonthRemap,
    this.planEndDate,
    this.modelsUrl,
  });

  factory ProviderConfig.fromJson(Map<String, dynamic> json) {
    final remap = json['remap'] as Map<String, dynamic>?;
    QuotaRemap? parseRemap(String key) {
      final m = remap?[key];
      if (m == null || m is! Map<String, dynamic>) return null;
      final r = QuotaRemap.fromJson(m);
      return r.isConfigured ? r : null;
    }

    return ProviderConfig(
      name: json['name'] as String,
      apiUrl: json['apiUrl'] as String,
      apiKey: json['apiKey'] as String? ?? '',
      headers: (json['headers'] as Map<String, dynamic>?)
              ?.map((k, v) => MapEntry(k, v as String)) ??
          {},
      cookies: json['cookies'] as String? ?? '',
      method: json['method'] as String? ?? 'GET',
      body: json['body'] as String? ?? '',
      cookieAuth: json['cookieAuth'] as bool? ?? false,
      fiveHourRemap: parseRemap('fiveHour'),
      oneWeekRemap: parseRemap('oneWeek'),
      oneMonthRemap: parseRemap('oneMonth'),
      planEndDate: json['planEndDate'] != null
          ? DateTime.tryParse(json['planEndDate'] as String)
          : null,
      modelsUrl: json['modelsUrl'] as String?,
    );
  }

  String? _extractCookieValue(String name) {
    final pattern = RegExp(RegExp.escape(name) + r'=([^;]+)');
    final match = pattern.firstMatch(cookies);
    return match?.group(1)?.trim();
  }

  Map<String, String> get resolvedHeaders {
    final result = headers.map((key, value) {
      var v = value.replaceAll('{apiKey}', apiKey);
      final csrfFromCookie = _extractCookieValue('csrfToken');
      if (csrfFromCookie != null) {
        v = v.replaceAll('{csrfToken}', csrfFromCookie);
      }
      return MapEntry(key, v);
    });
    if (cookies.isNotEmpty) {
      result['Cookie'] = cookies.trim();
    }
    final csrfFromCookie = _extractCookieValue('csrfToken');
    if (csrfFromCookie != null && !result.containsKey('x-csrf-token')) {
      result['x-csrf-token'] = csrfFromCookie;
    }
    return result;
  }
}
