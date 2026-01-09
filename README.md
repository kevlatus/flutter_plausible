# flutter_plausible

A minimalist, lightweight Plausible Analytics integration for Flutter apps.

## Features

- 🚀 **Lightweight**: No heavy dependencies, uses standard `http` package.
- 📱 **Mobile First**: Automatically generates descriptive User-Agent strings for better device classification in Plausible.
- 🛣️ **Route Tracking**: Includes `PlausibleObserver` for automatic page view tracking with Flutter's Navigator.
- 🛠️ **Customizable**: Supports custom events, properties, and self-hosted Plausible instances.

## Installation

Add `flutter_plausible` to your `pubspec.yaml`:

```yaml
dependencies:
  flutter_plausible: ^0.0.1
```

Or run:

```bash
flutter pub add flutter_plausible
```

## Usage

### ⚙️ Initialization

You can create a basic instance or use the `create()` factory to automatically generate a descriptive User-Agent string (recommended).

```dart
// Recommended: generates User-Agent like "MyApp/1.0.0 (Android 14; Pixel 7)"
final plausible = await Plausible.create(domain: 'example.com');

// Constant initialization (Basic)
final plausible = Plausible(domain: 'example.com');
```

### 📈 Manual Tracking

#### Page Views
```dart
await plausible.trackPageview('/home');
```

#### Custom Events
```dart
await plausible.trackEvent(
  'Signup', 
  props: {'method': 'Google'},
  referrer: 'https://twitter.com',
  screenWidth: 1080,
);
```

### 🛣️ Automatic Route Tracking

Add `PlausibleObserver` to your `MaterialApp` to automatically track every route change as a page view.

```dart
MaterialApp(
  navigatorObservers: [
    PlausibleObserver(plausible),
  ],
  // ...
);
```

#### Custom Route Names
If you use a routing library like `go_router` or want to customize how routes are named in Plausible, use the `nameExtractor`:

```dart
PlausibleObserver(
  plausible,
  nameExtractor: (Route<dynamic> route) {
    if (route.settings.name == '/secret-page') return null; // Skip tracking
    return route.settings.name?.replaceAll('/', ''); // Clean up name
  },
)
```

### 🏠 Self-Hosting

If you are self-hosting Plausible, provide your server URL:

```dart
final plausible = Plausible(
  domain: 'example.com',
  serverUrl: 'https://plausible.custom-domain.com',
);
```

## Additional Information

- **User-Agent**: Plausible uses the User-Agent and IP address to calculate unique visitors. This package tries to provide a high-quality User-Agent string to ensure accurate analytics.
- **Protocol**: Mobile apps don't have real URLs. By default, this package uses `app://localhost/` as a prefix. You can change this via the `appProtocol` parameter.
- **Publishing**: See [docs/PUBLISHING.md](docs/PUBLISHING.md) for details on how this package is published to pub.dev.
