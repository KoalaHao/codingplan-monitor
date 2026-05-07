import 'dart:convert';
import 'dart:developer' as developer;
import 'package:dio/dio.dart';
import '../models/provider_config.dart';
import '../models/quota.dart';

class ApiService {
  final Dio _dio = Dio();

  Future<ProviderQuotas> fetchQuotas(ProviderConfig config) async {
    try {
      print('Fetching :  ');
      print('Headers: ');

      final Response response;
      if (config.method.toUpperCase() == 'POST') {
        response = await _dio.post(
          config.apiUrl,
          data: config.body.isNotEmpty ? config.body : '{}',
          options: Options(
            headers: config.resolvedHeaders,
            contentType: 'application/json',
            responseType: ResponseType.json,
            validateStatus: (_) => true,
          ),
        );
      } else {
        response = await _dio.get(
          config.apiUrl,
          options: Options(
            headers: config.resolvedHeaders,
            responseType: ResponseType.json,
            validateStatus: (_) => true,
          ),
        );
      }

      dynamic rawData = response.data;
      print(' status= data type=');
      if (rawData is String) {
        try {
          rawData = jsonDecode(rawData);
        } catch (_) {
          return ProviderQuotas(
            providerName: config.name,
            error: 'Invalid response: $rawData',
            checkedAt: DateTime.now(),
          );
        }
      }
      final data = rawData as Map<String, dynamic>;

      if (response.statusCode != null &&
          response.statusCode! >= 400) {
        return ProviderQuotas(
          providerName: config.name,
          error: 'HTTP ${response.statusCode}',
          checkedAt: DateTime.now(),
        );
      }

      return ProviderQuotas(
        providerName: config.name,
        fiveHour: config.fiveHourRemap != null
            ? _extractQuota(data, config.fiveHourRemap!)
            : null,
        oneWeek: config.oneWeekRemap != null
            ? _extractQuota(data, config.oneWeekRemap!)
            : null,
        oneMonth: config.oneMonthRemap != null
            ? _extractQuota(data, config.oneMonthRemap!)
            : null,
        planEndDate: config.planEndDate,
        checkedAt: DateTime.now(),
        modelsUrl: config.modelsUrl,
      );
    } catch (e, stackTrace) {
      print('Error fetching quotas for : ');
      String errorMsg = e.toString();
      if (e is DioException) {
        final resp = e.response;
        if (resp != null) {
          errorMsg = 'HTTP ${resp.statusCode}: ${resp.data}';
        } else {
          errorMsg = e.message ?? e.type.toString();
        }
      }
      return ProviderQuotas(
        providerName: config.name,
        error: errorMsg,
        checkedAt: DateTime.now(),
      );
    }
  }

  Future<List<ModelInfo>> fetchModels(
      String modelsUrl, Map<String, String> headers) async {
    final response = await _dio.get(
      modelsUrl,
      options: Options(headers: headers),
    );
    final data = response.data;
    final List<dynamic> rawList;

    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is List) {
        rawList = data['data'] as List;
      } else if (data.containsKey('models') && data['models'] is List) {
        rawList = data['models'] as List;
      } else {
        rawList = [data];
      }
    } else if (data is List) {
      rawList = data;
    } else {
      rawList = [];
    }

    return rawList.map((item) {
      if (item is Map<String, dynamic>) {
        return ModelInfo(
          id: item['id']?.toString() ?? '',
          name: item['name']?.toString() ??
              item['id']?.toString() ??
              item['model']?.toString() ??
              '',
          ownedBy: item['owned_by']?.toString() ??
              item['owner']?.toString() ??
              '',
        );
      }
      return ModelInfo(id: item.toString(), name: item.toString());
    }).toList();
  }

  QuotaPeriod? _extractQuota(Map<String, dynamic> data, QuotaRemap remap) {
    try {
      dynamic current = data;
      final parts = remap.path.split('.');
      for (final part in parts) {
        if (current is Map<String, dynamic>) {
          current = current[part];
        } else if (current is List) {
          final index = int.tryParse(part);
          if (index == null || index < 0 || index >= current.length) {
            return null;
          }
          current = current[index];
        } else {
          return null;
        }
      }

      if (current is! Map<String, dynamic>) {
        return null;
      }

      if (remap.isPercent) {
        final pct = _parseDouble(current[remap.usedKey]);
        final used = (pct * 100).round();
        return QuotaPeriod(
          quota: 10000,
          used: used,
          remain: 10000 - used,
          isPercent: true,
        );
      }

      return QuotaPeriod(
        quota: _parseInt(current[remap.quotaKey]),
        used: remap.usedKey.isNotEmpty
            ? _parseInt(current[remap.usedKey])
            : _parseInt(current[remap.quotaKey]) -
                _parseInt(current[remap.remainKey]),
        remain: remap.remainKey.isNotEmpty
            ? _parseInt(current[remap.remainKey])
            : _parseInt(current[remap.quotaKey]) -
                _parseInt(current[remap.usedKey]),
      );
    } catch (e) {
      return null;
    }
  }

  double _parseDouble(dynamic value) {
    if (value == null) return 0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}

class ModelInfo {
  final String id;
  final String name;
  final String ownedBy;

  const ModelInfo({
    required this.id,
    required this.name,
    this.ownedBy = '',
  });
}
