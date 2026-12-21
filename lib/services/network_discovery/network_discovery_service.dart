import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:xml/xml.dart' as xml;

import '../sources/network_source_service.dart';

enum NetworkDiscoveredKind { upnpMediaServer, jellyfin }

/// A server seen on the local network. Discovery never authenticates or saves
/// anything; the user reviews and completes setup explicitly.
class NetworkDiscoveredServer {
  const NetworkDiscoveredServer({
    required this.id,
    required this.name,
    required this.kind,
    required this.endpoint,
    required this.protocol,
    this.detail,
  });

  final String id;
  final String name;
  final NetworkDiscoveredKind kind;
  final String endpoint;
  final String protocol;
  final String? detail;
}

/// Bounded, user-initiated LAN discovery for UPnP/DLNA media servers (SSDP)
/// and native Jellyfin servers (UDP discovery port 7359).
///
/// Both probes are best-effort and independently timed out. Discovery is
/// read-only: it fetches device descriptions where required but never sends
/// credentials or changes server state.
class NetworkDiscoveryService {
  NetworkDiscoveryService({this.httpClient});

  final http.Client? httpClient;

  static const _ssdpAddress = '239.255.255.250';
  static const _ssdpPort = 1900;
  static const _jellyfinDiscoveryPort = 7359;
  static const _jellyfinProbe = 'who is JellyfinServer?';
  static const _mediaServerSt = 'urn:schemas-upnp-org:device:MediaServer:1';

  Future<List<NetworkDiscoveredServer>> discover({
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final results = await Future.wait([
      _discoverUpnp(timeout: timeout),
      _discoverJellyfin(timeout: timeout),
    ]);
    final byId = <String, NetworkDiscoveredServer>{};
    for (final list in results) {
      for (final server in list) {
        byId.putIfAbsent(server.id, () => server);
      }
    }
    final servers = byId.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return servers;
  }

  Future<List<NetworkDiscoveredServer>> _discoverUpnp({
    required Duration timeout,
  }) async {
    List<String> locations;
    try {
      locations = await _ssdpLocations(timeout);
    } catch (_) {
      return const [];
    }
    if (locations.isEmpty) return const [];
    final servers = <NetworkDiscoveredServer>[];
    await Future.wait(
      locations.map((location) async {
        final resolved = await _resolveUpnpMediaServer(location);
        if (resolved != null) servers.add(resolved);
      }),
    );
    return servers;
  }

  Future<List<String>> _ssdpLocations(Duration timeout) async {
    final socket = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      _ssdpPort,
      reuseAddress: true,
    );
    final locations = <String>{};
    final subscription = socket.listen((event) {
      if (event != RawSocketEvent.read) return;
      final datagram = socket.receive();
      if (datagram == null) return;
      final message = utf8.decode(datagram.data, allowMalformed: true);
      final match = RegExp(
        r'^location:\s*(.+)$',
        caseSensitive: false,
        multiLine: true,
      ).firstMatch(message);
      final location = match?.group(1)?.trim();
      if (location != null && location.isNotEmpty) locations.add(location);
    });
    final done = Completer<void>();
    final timer = Timer(timeout, () {
      if (!done.isCompleted) done.complete();
    });
    try {
      socket.multicastLoopback = false;
      try {
        socket.joinMulticast(InternetAddress(_ssdpAddress));
      } catch (_) {
        // Some LANs/networks disallow multicast join; unicast SSDP responses
        // and the returned failure still behave normally.
      }
      final request =
          'M-SEARCH * HTTP/1.1\r\n'
          'HOST: $_ssdpAddress:$_ssdpPort\r\n'
          'MAN: "ssdp:discover"\r\n'
          'MX: 2\r\n'
          'ST: $_mediaServerSt\r\n\r\n';
      socket.send(
        utf8.encode(request),
        InternetAddress(_ssdpAddress),
        _ssdpPort,
      );
      await done.future;
    } finally {
      timer.cancel();
      await subscription.cancel();
      try {
        socket.leaveMulticast(InternetAddress(_ssdpAddress));
      } catch (_) {}
      socket.close();
    }
    return locations.toList();
  }

  Future<NetworkDiscoveredServer?> _resolveUpnpMediaServer(
    String location,
  ) async {
    try {
      final uri = Uri.parse(location);
      if (uri.scheme != 'http' && uri.scheme != 'https') return null;
      final response = await _get(uri).timeout(const Duration(seconds: 3));
      if (response.statusCode != 200) return null;
      final doc = xml.XmlDocument.parse(response.body);
      final serviceTypes = doc
          .findAllElements('serviceType', namespaceUri: '*')
          .map((e) => e.innerText.trim())
          .toList();
      final hasContentDirectory = serviceTypes.any(
        (type) => type.contains(':service:ContentDirectory:'),
      );
      if (!hasContentDirectory) return null;
      final deviceType =
          doc
              .findAllElements('deviceType', namespaceUri: '*')
              .firstOrNull
              ?.innerText
              .trim() ??
          '';
      if (deviceType.isNotEmpty && !deviceType.contains('MediaServer')) {
        return null;
      }
      final friendlyName =
          doc
              .findAllElements('friendlyName', namespaceUri: '*')
              .firstOrNull
              ?.innerText
              .trim() ??
          '';
      final modelName =
          doc
              .findAllElements('modelName', namespaceUri: '*')
              .firstOrNull
              ?.innerText
              .trim() ??
          '';
      final udn =
          doc.findAllElements('UDN', namespaceUri: '*').firstOrNull?.innerText
              .trim() ??
          location;
      final name = friendlyName.isNotEmpty
          ? friendlyName
          : modelName.isNotEmpty
          ? modelName
          : uri.host;
      return NetworkDiscoveredServer(
        id: 'upnp:$udn',
        name: name,
        kind: NetworkDiscoveredKind.upnpMediaServer,
        endpoint: location,
        protocol: NetworkProtocol.upnp,
        detail: modelName.isEmpty ? uri.host : modelName,
      );
    } catch (_) {
      return null;
    }
  }

  Future<List<NetworkDiscoveredServer>> _discoverJellyfin({
    required Duration timeout,
  }) async {
    RawDatagramSocket? socket;
    try {
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket.broadcastEnabled = true;
      final responses = <String, NetworkDiscoveredServer>{};
      final subscription = socket.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = socket?.receive();
        if (datagram == null) return;
        final server = _parseJellyfinResponse(datagram.data);
        if (server != null) responses.putIfAbsent(server.id, () => server);
      });
      final done = Completer<void>();
      final timer = Timer(timeout, () {
        if (!done.isCompleted) done.complete();
      });
      try {
        socket.send(
          utf8.encode(_jellyfinProbe),
          InternetAddress('255.255.255.255'),
          _jellyfinDiscoveryPort,
        );
        await done.future;
      } finally {
        timer.cancel();
        await subscription.cancel();
      }
      return responses.values.toList();
    } catch (_) {
      return const [];
    } finally {
      socket?.close();
    }
  }

  NetworkDiscoveredServer? _parseJellyfinResponse(List<int> bytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bytes, allowMalformed: true));
      if (decoded is! Map<String, dynamic>) return null;
      final rawAddress = decoded['Address'] ?? decoded['address'];
      final rawName = decoded['Name'] ?? decoded['name'];
      final rawId = decoded['Id'] ?? decoded['id'];
      if (rawAddress is! String) return null;
      final endpoint = rawAddress.trim().replaceAll(RegExp(r'/+$'), '');
      final uri = Uri.tryParse(endpoint);
      if (uri == null ||
          (uri.scheme != 'http' && uri.scheme != 'https') ||
          uri.host.isEmpty) {
        return null;
      }
      final name = rawName is String && rawName.trim().isNotEmpty
          ? rawName.trim()
          : uri.host;
      final id = rawId is String && rawId.trim().isNotEmpty
          ? rawId.trim()
          : endpoint;
      return NetworkDiscoveredServer(
        id: 'jellyfin:$id',
        name: name,
        kind: NetworkDiscoveredKind.jellyfin,
        endpoint: endpoint,
        protocol: NetworkProtocol.jellyfin,
        detail: uri.host,
      );
    } catch (_) {
      return null;
    }
  }

  Future<http.Response> _get(Uri uri) {
    final client = httpClient;
    if (client != null) return client.get(uri);
    return http.get(uri);
  }
}
