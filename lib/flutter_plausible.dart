import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// A lightweight client for Plausible Analytics.
///
/// See https://plausible.io/docs/events-api for API details.
class Plausible {
  /// The domain registered in your Plausible dashboard (e.g., 'myapp.com').
  final String domain;

  /// The API server URL. Defaults to 'https://plausible.io'.
  /// Change this if you are self-hosting Plausible.
  final String serverUrl;

  /// The User-Agent string to send with requests.
  ///
  /// Plausible uses the User-Agent + IP address to calculate unique visitors.
  /// Flutter's default http client often sends 'Dart/version', which might
  /// not be enough for Plausible to classify the device correctly.
  ///
  /// It is highly recommended to use [Plausible.create] or [Plausible.generateUserAgent]
  /// to build a string like "MyApp/1.0.0 (Android 14; Pixel 7)".
  final String userAgent;

  /// Optional prefix for the constructed URL.
  ///
  /// Mobile apps don't have real URLs. We simulate them.
  /// If [appProtocol] is 'app', a screen named 'home' becomes 'app://localhost/home'.
  /// You can also set this to 'https' to make it look like website traffic.
  final String appProtocol;

  final http.Client _client;

  Plausible({
    required this.domain,
    this.serverUrl = 'https://plausible.io',
    this.userAgent = 'FlutterApp/1.0 (Mobile)',
    this.appProtocol = 'app',
    http.Client? client,
  }) : _client = client ?? http.Client();

  /// Creates a [Plausible] instance with a user agent generated from device and package info.
  static Future<Plausible> create({
    required String domain,
    String serverUrl = 'https://plausible.io',
    String appProtocol = 'app',
    http.Client? client,
  }) async {
    final userAgent = await generateUserAgent();
    return Plausible(
      domain: domain,
      serverUrl: serverUrl,
      userAgent: userAgent,
      appProtocol: appProtocol,
      client: client,
    );
  }

  /// Generates a User-Agent string using `package_info_plus` and `device_info_plus`.
  /// Format: "AppName/Version (OS OSVersion; Model)"
  static Future<String> generateUserAgent() async {
    final packageInfo = await PackageInfo.fromPlatform();
    final appName = packageInfo.appName.isEmpty
        ? 'FlutterApp'
        : packageInfo.appName;
    final version = packageInfo.version;
    final buildNumber = packageInfo.buildNumber;

    final deviceInfo = DeviceInfoPlugin();
    String systemInfo = 'Unknown Device';

    if (kIsWeb) {
      final webInfo = await deviceInfo.webBrowserInfo;
      systemInfo = '${webInfo.browserName} (Web)';
    } else {
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final androidInfo = await deviceInfo.androidInfo;
          systemInfo =
              'Android ${androidInfo.version.release}; ${androidInfo.model}';
          break;
        case TargetPlatform.iOS:
          final iosInfo = await deviceInfo.iosInfo;
          systemInfo = 'iOS ${iosInfo.systemVersion}; ${iosInfo.model}';
          break;
        case TargetPlatform.macOS:
          final macInfo = await deviceInfo.macOsInfo;
          systemInfo = 'macOS ${macInfo.osRelease}; ${macInfo.model}';
          break;
        case TargetPlatform.windows:
          final windowsInfo = await deviceInfo.windowsInfo;
          systemInfo =
              'Windows ${windowsInfo.majorVersion}.${windowsInfo.minorVersion}';
          break;
        case TargetPlatform.linux:
          final linuxInfo = await deviceInfo.linuxInfo;
          systemInfo = 'Linux ${linuxInfo.name} ${linuxInfo.versionId}';
          break;
        case TargetPlatform.fuchsia:
          systemInfo = 'Fuchsia';
          break;
      }
    }

    return '$appName/$version+$buildNumber ($systemInfo)';
  }

  /// Tracks a page view.
  ///
  /// [pageName] is usually the route name (e.g., '/home' or 'settings').
  /// This will be converted into a URL format for Plausible.
  Future<void> trackPageview(
    String pageName, {
    Map<String, dynamic>? props,
    String? referrer,
    double? screenWidth,
  }) async {
    await _sendEvent(
      eventName: 'pageview',
      url: _constructUrl(pageName),
      props: props,
      referrer: referrer,
      screenWidth: screenWidth,
    );
  }

  /// Tracks a custom event (e.g., 'Signup', 'Purchase').
  Future<void> trackEvent(
    String eventName, {
    String? pageName,
    Map<String, dynamic>? props,
    String? referrer,
    double? screenWidth,
  }) async {
    await _sendEvent(
      eventName: eventName,
      url: pageName != null ? _constructUrl(pageName) : null,
      props: props,
      referrer: referrer,
      screenWidth: screenWidth,
    );
  }

  Future<void> _sendEvent({
    required String eventName,
    required String? url,
    Map<String, dynamic>? props,
    String? referrer,
    double? screenWidth,
  }) async {
    final Uri uri = Uri.parse('$serverUrl/api/event');

    // If no specific URL is provided for a custom event, use the domain root
    final String finalUrl = url ?? '$appProtocol://$domain/';

    final Map<String, dynamic> payload = {
      'name': eventName,
      'url': finalUrl,
      'domain': domain,
    };

    if (props != null) payload['props'] = jsonEncode(props);
    if (referrer != null) payload['referrer'] = referrer;
    if (screenWidth != null) payload['screen_width'] = screenWidth;

    try {
      final response = await _client.post(
        uri,
        headers: {
          'User-Agent': userAgent,
          'Content-Type': 'application/json',
          // X-Forwarded-For is usually not needed unless you are proxying
          // requests through your own backend.
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode != 202) {
        debugPrint('Plausible Error: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      debugPrint('Plausible Exception: $e');
    }
  }

  String _constructUrl(String pageName) {
    // Ensure pageName starts with / if it doesn't
    final path = pageName.startsWith('/') ? pageName : '/$pageName';

    // If you want it to look like a website in the dashboard,
    // you might use: 'https://$domain$path'
    // Otherwise, we use the app protocol format:
    if (appProtocol == 'https' || appProtocol == 'http') {
      return '$appProtocol://$domain$path';
    }
    return '$appProtocol://localhost$path';
  }
}

/// A NavigatorObserver that automatically tracks page views.
///
/// Add this to your `MaterialApp` or `GoRouter` configuration.
class PlausibleObserver extends NavigatorObserver {
  final Plausible plausible;

  /// If provided, this callback allows you to sanitize or ignore specific routes.
  /// Return `null` to skip tracking for a specific route.
  final String? Function(Route<dynamic> route)? nameExtractor;

  PlausibleObserver(this.plausible, {this.nameExtractor});

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _trackRoute(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    if (previousRoute != null) {
      _trackRoute(previousRoute);
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (newRoute != null) {
      _trackRoute(newRoute);
    }
  }

  void _trackRoute(Route<dynamic> route) {
    // Only track PageRoutes (screens), not Dialogs or BottomSheets unless desired
    if (route is! PageRoute) return;

    final String? name = _extractName(route);

    if (name != null) {
      // In GoRouter, simple paths often come as names.
      // Ensure we don't send purely empty names.
      if (name.isNotEmpty) {
        plausible.trackPageview(name);
      }
    }
  }

  String? _extractName(Route<dynamic> route) {
    // 1. Try custom extractor first
    if (nameExtractor != null) {
      return nameExtractor!(route);
    }

    // 2. Try standard settings.name (GoRouter populates this with the path or name)
    return route.settings.name;
  }
}
