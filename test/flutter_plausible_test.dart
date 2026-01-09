import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_plausible/flutter_plausible.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('Plausible', () {
    test('instance creation', () {
      final plausible = Plausible(domain: 'example.com');
      expect(plausible.domain, 'example.com');
      expect(plausible.serverUrl, 'https://plausible.io');
    });

    test('trackPageview sends correct payload', () async {
      final mockClient = MockClient((request) async {
        final body = json.decode(request.body);
        expect(request.url.toString(), 'https://plausible.io/api/event');
        expect(request.method, 'POST');
        expect(body['name'], 'pageview');
        expect(body['domain'], 'example.com');
        expect(body['url'], 'app://localhost/home');
        expect(request.headers['User-Agent'], 'test-agent');
        return http.Response('', 202);
      });

      final plausible = Plausible(
        domain: 'example.com',
        userAgent: 'test-agent',
        client: mockClient,
      );

      await plausible.trackPageview('home');
    });

    test('trackEvent sends correct payload with props', () async {
      final mockClient = MockClient((request) async {
        final body = json.decode(request.body);
        expect(body['name'], 'Signup');
        expect(body['props'], jsonEncode({'method': 'Google'}));
        return http.Response('', 202);
      });

      final plausible = Plausible(domain: 'example.com', client: mockClient);

      await plausible.trackEvent('Signup', props: {'method': 'Google'});
    });

    test('appProtocol affects URL construction', () async {
      final mockClient = MockClient((request) async {
        final body = json.decode(request.body);
        expect(body['url'], 'https://example.com/home');
        return http.Response('', 202);
      });

      final plausible = Plausible(
        domain: 'example.com',
        appProtocol: 'https',
        client: mockClient,
      );

      await plausible.trackPageview('home');
    });
  });
}
