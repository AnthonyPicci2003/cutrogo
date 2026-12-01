import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../main.dart';

class AddressSearchInput extends StatefulWidget {
  const AddressSearchInput({
    required this.onAddressChanged,
    required this.onCoordinatesChanged,
    this.initialAddress = '',
    this.initialLatitude,
    this.initialLongitude,
    this.label = 'Indirizzo',
    super.key,
  });

  final String initialAddress;
  final double? initialLatitude;
  final double? initialLongitude;
  final String label;
  final ValueChanged<String> onAddressChanged;
  final void Function(double? latitude, double? longitude) onCoordinatesChanged;

  @override
  State<AddressSearchInput> createState() => _AddressSearchInputState();
}

class _AddressSearchInputState extends State<AddressSearchInput> {
  final _controller = TextEditingController();
  final _httpClient = HttpClient();
  Timer? _debounce;
  List<Map<String, dynamic>> _suggestions = [];
  String? _error;
  bool _selected = false;
  bool _loading = false;
  int _requestVersion = 0;

  @override
  void initState() {
    super.initState();
    _controller.text = widget.initialAddress;
    _selected =
        widget.initialLatitude != null && widget.initialLongitude != null;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _httpClient.close(force: true);
    super.dispose();
  }

  void _onChanged(String value) {
    widget.onAddressChanged(value);
    widget.onCoordinatesChanged(null, null);
    _debounce?.cancel();
    _requestVersion++;
    setState(() {
      _selected = false;
      _suggestions = [];
      _error = null;
      _loading = false;
    });
    final query = value.trim();
    if (query.length < 3) return;
    if (geoapifyApiKey.isEmpty) {
      setState(() {
        _error =
            'Autocomplete non configurato: avvia l’app con GEOAPIFY_API_KEY.';
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _loadSuggestions(query);
    });
  }

  Future<void> _loadSuggestions(String query) async {
    if (!mounted) return;
    final requestVersion = ++_requestVersion;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _geoapifyRequest(query);
      final places = result['results'];
      if (places is! List) {
        throw const FormatException(
          'Geoapify non ha restituito un elenco di indirizzi.',
        );
      }
      if (!mounted || requestVersion != _requestVersion) return;
      setState(() {
        _suggestions = places
            .whereType<Map<String, dynamic>>()
            .where((place) {
              final formatted = place['formatted'];
              final latitude = place['lat'];
              final longitude = place['lon'];
              return formatted is String &&
                  formatted.isNotEmpty &&
                  latitude is num &&
                  latitude.isFinite &&
                  longitude is num &&
                  longitude.isFinite;
            })
            .take(5)
            .toList();
      });
    } catch (error) {
      if (mounted && requestVersion == _requestVersion) {
        debugPrint('CutroGo address search failed: ${error.runtimeType}');
        setState(
          () => _error =
              'Ricerca indirizzi non riuscita. Controlla la rete e riprova.',
        );
      }
    } finally {
      if (mounted && requestVersion == _requestVersion) {
        setState(() => _loading = false);
      }
    }
  }

  Future<Map<String, dynamic>> _geoapifyRequest(String query) async {
    final uri = Uri.https('api.geoapify.com', '/v1/geocode/autocomplete', {
      'text': query,
      'filter': 'countrycode:it',
      'lang': 'it',
      'limit': '5',
      'format': 'json',
      'apiKey': geoapifyApiKey,
    });
    final request = await _httpClient.getUrl(uri);
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    if (response.statusCode == 429) {
      throw StateError('Limite di richieste Geoapify raggiunto.');
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw StateError('Geoapify non autorizza questa chiave API.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('Risposta HTTP ${response.statusCode}.');
    }
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Risposta Geoapify non valida.');
    }
    return decoded;
  }

  void _selectSuggestion(Map<String, dynamic> suggestion) {
    final address = suggestion['formatted']?.toString();
    final latitude = (suggestion['lat'] as num?)?.toDouble();
    final longitude = (suggestion['lon'] as num?)?.toDouble();
    if (address == null ||
        address.isEmpty ||
        latitude == null ||
        longitude == null) {
      setState(() => _error = 'Il risultato non contiene coordinate valide.');
      return;
    }
    _requestVersion++;
    _controller.text = address;
    widget.onAddressChanged(address);
    widget.onCoordinatesChanged(latitude, longitude);
    setState(() {
      _selected = true;
      _suggestions = [];
      _error = null;
      _loading = false;
    });
  }

  void _clearSelection() {
    _requestVersion++;
    _controller.clear();
    widget.onAddressChanged('');
    widget.onCoordinatesChanged(null, null);
    setState(() {
      _selected = false;
      _suggestions = [];
      _error = null;
      _loading = false;
    });
  }

  Future<void> _openDirections() async {
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': _controller.text,
    });
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) setState(() => _error = 'Impossibile aprire Google Maps.');
    }
  }

  Future<void> _openGeoapifyAttribution() async {
    if (!await launchUrl(
      Uri.https('www.geoapify.com'),
      mode: LaunchMode.externalApplication,
    )) {
      if (mounted) setState(() => _error = 'Impossibile aprire Geoapify.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          readOnly: _selected,
          onChanged: _onChanged,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: 'Cerca indirizzo...',
            prefixIcon: const Icon(Icons.place_outlined),
            suffixIcon: _selected
                ? IconButton(
                    tooltip: 'Cambia indirizzo',
                    onPressed: _clearSelection,
                    icon: const Icon(Icons.close),
                  )
                : _loading
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : null,
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
              minimumSize: Size.zero,
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: Theme.of(context).textTheme.labelSmall,
            ),
            onPressed: _openGeoapifyAttribution,
            child: const Text('Powered by Geoapify'),
          ),
        ),
        if (_suggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(color: Theme.of(context).colorScheme.outline),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: _suggestions.map((suggestion) {
                final mainText =
                    suggestion['address_line1'] ?? suggestion['formatted'];
                final secondaryText = suggestion['address_line2'];
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.place_outlined),
                  title: Text(
                    (mainText ?? '').toString(),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: secondaryText == null
                      ? null
                      : Text(secondaryText.toString()),
                  onTap: () => _selectSuggestion(suggestion),
                );
              }).toList(),
            ),
          ),
        if (_error != null) ...[
          const SizedBox(height: 6),
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        if (_selected) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _openDirections,
              icon: const Icon(Icons.directions_outlined),
              label: const Text('Indicazioni stradali'),
            ),
          ),
        ],
      ],
    );
  }
}
