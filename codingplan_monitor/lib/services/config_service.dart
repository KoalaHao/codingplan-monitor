import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import '../models/provider_config.dart';

class ConfigService {
  static final ConfigService _instance = ConfigService._internal();
  factory ConfigService() => _instance;
  ConfigService._internal();

  List<ProviderConfig> _providers = [];
  List<ProviderConfig> get providers => _providers;

  Map<String, String> _providerFilePaths = {};
  String? _configPath;

  Future<String> _getConfigDirPath() async {
    if (_configPath != null) return _configPath!;

    final exePath = Platform.resolvedExecutable;
    final exeDir = p.dirname(exePath);
    _configPath = p.join(exeDir, 'providers');

    return _configPath!;
  }

  Future<void> loadProviders() async {
    final configDirPath = await _getConfigDirPath();
    final configDir = Directory(configDirPath);

    if (!await configDir.exists()) {
      await configDir.create(recursive: true);
    }

    final configs = <ProviderConfig>[];
    _providerFilePaths.clear();
    await for (final entity in configDir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final content = await entity.readAsString();
          final json = jsonDecode(content) as Map<String, dynamic>;
          final config = ProviderConfig.fromJson(json);
          configs.add(config);
          _providerFilePaths[config.name] = entity.path;
          print('Loaded config: ${config.name} from ${entity.path}');
        } catch (e) {
          print('Error loading config ${entity.path}: $e');
        }
      }
    }

    _providers = configs;
  }

  Future<String> getConfigDirectoryPath() async {
    final path = await _getConfigDirPath();
    final dir = Directory(path);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return path;
  }

  Future<bool> updateCookies(String providerName, String cookies) async {
    final filePath = _providerFilePaths[providerName];
    if (filePath == null) return false;

    try {
      final file = File(filePath);
      final content = await file.readAsString();
      final json = jsonDecode(content) as Map<String, dynamic>;
      json['cookies'] = cookies;
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(json),
      );

      final index = _providers.indexWhere((p) => p.name == providerName);
      if (index >= 0) {
        _providers[index] = ProviderConfig.fromJson(json);
      }

      print('Updated cookies for $providerName');
      return true;
    } catch (e) {
      print('Error updating cookies: $e');
      return false;
    }
  }

  Future<bool> updatePlanEndDate(String providerName, DateTime date) async {
    final filePath = _providerFilePaths[providerName];
    if (filePath == null) {
      print('No file path found for provider: $providerName');
      print('Known providers: ${_providerFilePaths.keys}');
      return false;
    }

    try {
      final file = File(filePath);
      final content = await file.readAsString();
      final json = jsonDecode(content) as Map<String, dynamic>;
      json['planEndDate'] =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(json),
      );

      final index = _providers.indexWhere((p) => p.name == providerName);
      if (index >= 0) {
        _providers[index] = ProviderConfig.fromJson(json);
      }

      print('Updated planEndDate for $providerName in $filePath');
      return true;
    } catch (e) {
      print('Error updating planEndDate: $e');
      return false;
    }
  }
}
