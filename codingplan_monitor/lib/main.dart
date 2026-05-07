import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:system_tray/system_tray.dart';
import 'package:window_manager/window_manager.dart';
import 'models/quota.dart';
import 'screens/quota_panel.dart';
import 'services/api_service.dart';
import 'services/config_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();

  const windowOptions = WindowOptions(
    size: Size(360, 500),
    center: false,
    backgroundColor: Colors.black,
    skipTaskbar: true,
    titleBarStyle: TitleBarStyle.hidden,
    alwaysOnTop: true,
  );

  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.hide();
  });

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const TrayApp(),
    );
  }
}

class TrayApp extends StatefulWidget {
  const TrayApp({super.key});

  @override
  State<TrayApp> createState() => _TrayAppState();
}

class _TrayAppState extends State<TrayApp> with WindowListener {
  final SystemTray _systemTray = SystemTray();
  final ConfigService _configService = ConfigService();
  final ApiService _apiService = ApiService();

  List<ProviderQuotas> _quotas = [];
  bool _isLoading = false;
  bool _isVisible = false;
  String? _configPath;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _initSystemTray();
    _loadAndRefresh();
    _refreshTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      _loadAndRefresh();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    windowManager.removeListener(this);
    super.dispose();
  }

  Future<String> _getIconPath() async {
    final appDir = await getApplicationSupportDirectory();
    final iconFile = File(p.join(appDir.path, 'app_icon.ico'));
    if (!await iconFile.exists()) {
      final data = await rootBundle.load('assets/app_icon.ico');
      await iconFile.writeAsBytes(data.buffer.asUint8List());
    }
    return iconFile.path;
  }

  Future<void> _initSystemTray() async {
    final iconPath = await _getIconPath();

    await _systemTray.initSystemTray(
      title: 'Coding Plan',
      iconPath: iconPath,
      toolTip: 'Coding Plan Monitor',
    );

    final Menu menu = Menu();
    await menu.buildFrom([
      MenuItemLabel(
        label: 'Refresh',
        onClicked: (menuItem) => _loadAndRefresh(),
      ),
      MenuItemLabel(
        label: 'Open Config Folder',
        onClicked: (menuItem) => _openConfigFolder(),
      ),
      MenuSeparator(),
      MenuItemLabel(
        label: 'Exit',
        onClicked: (menuItem) => _exitApp(),
      ),
    ]);

    await _systemTray.setContextMenu(menu);

    _systemTray.registerSystemTrayEventHandler((eventName) {
      if (eventName == kSystemTrayEventClick) {
        _toggleWindow();
      } else if (eventName == kSystemTrayEventRightClick) {
        _systemTray.popUpContextMenu();
      }
    });
  }

  Future<void> _openConfigFolder() async {
    final configDir = await _configService.getConfigDirectoryPath();
    await Process.run('explorer', [configDir]);
  }

  Future<void> _setPlanEndDate(
      String providerName, DateTime date) async {
    await _configService.updatePlanEndDate(providerName, date);
    await _loadAndRefresh();
  }

  Future<void> _updateCookies(
      String providerName, String cookies) async {
    await _configService.updateCookies(providerName, cookies);
    await _loadAndRefresh();
  }

  Future<void> _toggleWindow() async {
    if (_isVisible) {
      await windowManager.hide();
      setState(() => _isVisible = false);
    } else {
      await _positionWindowNearTray();
      await windowManager.show();
      await windowManager.focus();
      setState(() => _isVisible = true);
    }
  }

  Future<void> _positionWindowNearTray() async {
    try {
      final primaryDisplay = await screenRetriever.getPrimaryDisplay();
      final screenSize = primaryDisplay.size;
      final visiblePosition =
          primaryDisplay.visiblePosition ?? const Offset(0, 0);

      const windowWidth = 360.0;
      const windowHeight = 500.0;
      const margin = 12.0;

      final x = visiblePosition.dx + screenSize.width - windowWidth - margin;
      final y =
          visiblePosition.dy + screenSize.height - windowHeight - margin;

      await windowManager.setPosition(Offset(x, y));
    } catch (_) {
      await windowManager.setPosition(const Offset(100, 100));
    }
  }

  Future<void> _loadAndRefresh() async {
    setState(() => _isLoading = true);
    await _configService.loadProviders();
    final configDir = await _configService.getConfigDirectoryPath();
    if (mounted) {
      setState(() => _configPath = configDir);
    }

    final providers = _configService.providers;
    if (providers.isEmpty) {
      if (mounted) {
        setState(() {
          _quotas = [];
          _isLoading = false;
        });
      }
      return;
    }

    final results = await Future.wait(
      providers.map((p) => _apiService.fetchQuotas(p)),
    );

    if (mounted) {
      setState(() {
        _quotas = results;
        _isLoading = false;
      });
    }
  }

  Future<void> _exitApp() async {
    _refreshTimer?.cancel();
    await _systemTray.destroy();
    await windowManager.destroy();
    exit(0);
  }

  @override
  void onWindowBlur() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (_isVisible && mounted) {
        windowManager.hide();
        setState(() => _isVisible = false);
      }
    });
  }

  @override
  void onWindowFocus() {}

  @override
  void onWindowClose() {
    windowManager.hide();
    setState(() => _isVisible = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade900,
      body: GestureDetector(
        onTap: () {},
        child: QuotaPanel(
          quotas: _quotas,
          onRefresh: _loadAndRefresh,
          isLoading: _isLoading,
          configPath: _configPath,
          onSetPlanEndDate: _setPlanEndDate,
          onUpdateCookies: _updateCookies,
          onFetchModels: _apiService.fetchModels,
          providerHeaders: {
            for (final p in _configService.providers)
              p.name: p.resolvedHeaders,
          },
          providerCookies: {
            for (final p in _configService.providers)
              p.name: p.cookies,
          },
          cookieAuthProvider: {
            for (final p in _configService.providers)
              p.name: p.cookieAuth,
          },
        ),
      ),
    );
  }
}
