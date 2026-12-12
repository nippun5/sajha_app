import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

/// Reusable SaJHa marketplace detail UI.
///
/// Works with product/room/job screens. Displays the address that the seller
/// explicitly chose for PUBLIC display; if the API only returned coordinates,
/// resolves a city/region label (never a street address) using Geoapify.
///
/// Build with --dart-define=GEOAPIFY_API_KEY=... for a map preview and reverse
/// geocoding. Google Maps URL links work with no Google Maps API key.
class SajhaDetailField {
  const SajhaDetailField(this.label, this.value);

  final String label;
  final String value;
}

class SajhaDetailsTable extends StatelessWidget {
  const SajhaDetailsTable({
    super.key,
    required this.title,
    required this.fields,
    this.icon = Icons.info_outline,
  });

  final String title;
  final List<SajhaDetailField> fields;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final visible = fields.where((f) => f.value.trim().isNotEmpty).toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);

    return _SajhaSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeading(icon: icon, title: title),
          const SizedBox(height: 10),
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0)
              Divider(height: 1, color: theme.dividerColor.withOpacity(.45)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: LayoutBuilder(
                builder: (context, size) {
                  final field = visible[i];
                  final compact = size.maxWidth < 320;
                  final label = Text(
                    field.label,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  );
                  final value = Text(
                    field.value,
                    textAlign: compact ? TextAlign.start : TextAlign.end,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  );
                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [label, const SizedBox(height: 3), value],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 126, child: label),
                      const SizedBox(width: 12),
                      Expanded(child: value),
                    ],
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class SajhaDescriptionCard extends StatelessWidget {
  const SajhaDescriptionCard({super.key, required this.description});
  final String description;

  @override
  Widget build(BuildContext context) {
    if (description.trim().isEmpty) return const SizedBox.shrink();
    return _SajhaSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeading(
              icon: Icons.notes_outlined, title: 'Description'),
          const SizedBox(height: 14),
          SelectableText(description.trim(),
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(height: 1.55)),
        ],
      ),
    );
  }
}

class SajhaLocationCard extends StatefulWidget {
  const SajhaLocationCard({
    super.key,
    required this.location,
    this.displayLocation,
    this.latitude,
    this.longitude,
    this.remote = false,
    this.approximate = true,
  });

  /// Legacy location field, which may be either a readable label or lat/lon.
  final String location;

  /// Public display address supplied by the backend (preferred to reverse geocoding).
  final String? displayLocation;
  final double? latitude;
  final double? longitude;
  final bool remote;

  /// Show a location disclaimer when the listing represents a general area.
  final bool approximate;

  @override
  State<SajhaLocationCard> createState() => _SajhaLocationCardState();
}

class _SajhaLocationCardState extends State<SajhaLocationCard> {
  static const _apiKey = String.fromEnvironment('GEOAPIFY_API_KEY');
  late Future<_ResolvedLocation> _location;

  @override
  void initState() {
    super.initState();
    _location = _resolve();
  }

  @override
  void didUpdateWidget(covariant SajhaLocationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.location != widget.location ||
        oldWidget.displayLocation != widget.displayLocation ||
        oldWidget.latitude != widget.latitude ||
        oldWidget.longitude != widget.longitude ||
        oldWidget.remote != widget.remote) {
      _location = _resolve();
    }
  }

  Future<_ResolvedLocation> _resolve() async {
    if (widget.remote) return const _ResolvedLocation('Remote', null);
    final raw = widget.location.trim();
    final given = widget.displayLocation?.trim() ?? '';
    final fromRaw = _GeoPoint.fromText(raw);
    final point =
        _GeoPoint.fromNumbers(widget.latitude, widget.longitude) ?? fromRaw;
    final display = given.isNotEmpty && _GeoPoint.fromText(given) == null
        ? given
        : (raw.isNotEmpty && fromRaw == null ? raw : '');

    if (_apiKey.isEmpty) {
      return _ResolvedLocation(
          display.isEmpty ? 'Location shown on map' : display, point);
    }

    if (point != null) {
      if (display.isNotEmpty) return _ResolvedLocation(display, point);
      // Old coordinate-only listings: ask Geoapify for an area label, not the
      // full street address. That avoids unexpectedly exposing residences.
      final area = await _lookup('reverse', {
        'lat': point.latitude.toString(),
        'lon': point.longitude.toString(),
        'type': 'city',
      });
      return _ResolvedLocation(
          _publicArea(area) ?? 'Approximate location', point);
    }
    if (display.isEmpty)
      return const _ResolvedLocation('Location unavailable', null);
    final found = await _lookup('search', {'text': display, 'limit': '1'});
    final latitude = _number(found?['lat']);
    final longitude = _number(found?['lon']);
    return _ResolvedLocation(
        display, _GeoPoint.fromNumbers(latitude, longitude));
  }

  static double? _number(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  Future<Map<String, dynamic>?> _lookup(
      String endpoint, Map<String, String> params) async {
    try {
      final url = Uri.https('api.geoapify.com', '/v1/geocode/$endpoint', {
        ...params,
        'format': 'json',
        'apiKey': _apiKey,
      });
      final response = await http.get(url).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body);
      if (json is! Map<String, dynamic>) return null;
      final results = json['results'];
      if (results is! List || results.isEmpty || results.first is! Map)
        return null;
      return Map<String, dynamic>.from(results.first as Map);
    } catch (_) {
      return null;
    }
  }

  static String? _publicArea(Map<String, dynamic>? data) {
    if (data == null) return null;
    final city = (data['city'] ??
            data['town'] ??
            data['village'] ??
            data['municipality'] ??
            data['county'])
        ?.toString()
        .trim();
    final state = (data['state'] ?? data['region'])?.toString().trim();
    final country = data['country']?.toString().trim();
    final parts = <String>[];
    for (final part in [city, state, country]) {
      if (part != null && part.isNotEmpty && !parts.contains(part))
        parts.add(part);
    }
    return parts.isEmpty ? null : parts.join(', ');
  }

  _GeoPoint _publicPoint(_GeoPoint point) => widget.approximate
      ? _GeoPoint(double.parse(point.latitude.toStringAsFixed(2)),
          double.parse(point.longitude.toStringAsFixed(2)))
      : point;

  Uri _googleMapsUri(_ResolvedLocation location) {
    final point = location.point == null ? null : _publicPoint(location.point!);
    final query = point != null
        ? '${point.latitude},${point.longitude}'
        : location.display;
    return Uri.https(
        'www.google.com', '/maps/search/', {'api': '1', 'query': query});
  }

  Future<void> _openMap(_ResolvedLocation location) async {
    final uri = _googleMapsUri(location);
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
          mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open the map.')));
      }
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open the map.')));
    }
  }

  Widget _mapPreview(_GeoPoint point) {
    if (_apiKey.isEmpty) return const SizedBox.shrink();
    final publicPoint = _publicPoint(point);
    final uri = Uri.https('maps.geoapify.com', '/v1/staticmap', {
      'style': 'osm-bright',
      'width': '640',
      'height': '320',
      'center': 'lonlat:${publicPoint.longitude},${publicPoint.latitude}',
      'zoom': widget.approximate ? '11' : '14',
      'apiKey': _apiKey,
    });
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: 2,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              uri.toString(),
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: const Center(child: Icon(Icons.map_outlined, size: 42)),
              ),
            ),
            Center(
              child: Icon(
                Icons.location_on,
                size: 40,
                color: Theme.of(context).colorScheme.primary,
                shadows: const [Shadow(color: Colors.white, blurRadius: 6)],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _SajhaSection(
      child: FutureBuilder<_ResolvedLocation>(
        future: _location,
        builder: (context, snapshot) {
          final resolved = snapshot.data ??
              _ResolvedLocation(
                widget.displayLocation?.trim().isNotEmpty == true
                    ? widget.displayLocation!.trim()
                    : 'Loading location…',
                _GeoPoint.fromNumbers(widget.latitude, widget.longitude) ??
                    _GeoPoint.fromText(widget.location),
              );
          final canOpen = !widget.remote &&
              (resolved.point != null ||
                  (resolved.display.isNotEmpty &&
                      resolved.display != 'Location unavailable'));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SectionHeading(
                  icon: Icons.place_outlined, title: 'Location'),
              const SizedBox(height: 10),
              Text(resolved.display,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600)),
              if (widget.approximate && !widget.remote) ...[
                const SizedBox(height: 4),
                Text(
                    'Approximate area • confirm exact location with the poster',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
              if (resolved.point != null &&
                  !widget.remote &&
                  _apiKey.isNotEmpty) ...[
                const SizedBox(height: 14),
                Semantics(
                    label: 'Map preview of the listing location',
                    child: _mapPreview(resolved.point!)),
                const SizedBox(height: 4),
                Text('Map data © OpenStreetMap contributors · Geoapify',
                    style: Theme.of(context).textTheme.labelSmall),
              ],
              if (canOpen) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _openMap(resolved),
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('View on map'),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _GeoPoint {
  const _GeoPoint(this.latitude, this.longitude);
  final double latitude;
  final double longitude;

  static _GeoPoint? fromNumbers(double? lat, double? lon) {
    if (lat == null ||
        lon == null ||
        !lat.isFinite ||
        !lon.isFinite ||
        lat.abs() > 90 ||
        lon.abs() > 180) return null;
    return _GeoPoint(lat, lon);
  }

  static _GeoPoint? fromText(String input) {
    final plain = RegExp(
            r'^\s*\(?\s*(-?\d{1,2}(?:\.\d+)?)\s*[,;]\s*(-?\d{1,3}(?:\.\d+)?)\s*\)?\s*$')
        .firstMatch(input);
    final named = RegExp(
      r'^\s*lat(?:itude)?\s*[:=]\s*(-?\d+(?:\.\d+)?)\s*[,; ]+\s*(?:lon|lng|longitude)\s*[:=]\s*(-?\d+(?:\.\d+)?)\s*$',
      caseSensitive: false,
    ).firstMatch(input);
    final match = plain ?? named;
    if (match == null) return null;
    return fromNumbers(
        double.tryParse(match.group(1)!), double.tryParse(match.group(2)!));
  }
}

class _ResolvedLocation {
  const _ResolvedLocation(this.display, this.point);
  final String display;
  final _GeoPoint? point;
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
        ],
      );
}

class _SajhaSection extends StatelessWidget {
  const _SajhaSection({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          side: BorderSide(
              color: Theme.of(context).dividerColor.withOpacity(.65)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(padding: const EdgeInsets.all(18), child: child),
      );
}
