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
    if (googleMapsApiKey.isEmpty) {
      setState(() {
        _error =
            'Autocomplete non configurato: avvia l’app con GOOGLE_MAPS_API_KEY.';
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
      final result = await _googleRequest('/maps/api/place/autocomplete/json', {
        'input': query,
        'components': 'country:it',
        'language': 'it',
      });
      final status = result['status'];
      if (status != 'OK' && status != 'ZERO_RESULTS') {
        throw StateError(
          result['error_message']?.toString() ??
              'Google Places ha restituito lo stato $status.',
        );
      }
      if (!mounted || requestVersion != _requestVersion) return;
      setState(() {
        _suggestions = (result['predictions'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .take(5)
            .toList();
      });
    } catch (error) {
      if (mounted && requestVersion == _requestVersion) {
        setState(() => _error = 'Ricerca indirizzi non riuscita: $error');
      }
    } finally {
      if (mounted && requestVersion == _requestVersion) {
        setState(() => _loading = false);
      }
    }
  }

  Future<Map<String, dynamic>> _googleRequest(
    String path,
    Map<String, String> parameters,
  ) async {
    final uri = Uri.https('maps.googleapis.com', path, {
      ...parameters,
      'key': googleMapsApiKey,
    });
    final request = await _httpClient.getUrl(uri);
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('Risposta HTTP ${response.statusCode}.');
    }
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Risposta Google Places non valida.');
    }
    return decoded;
  }

  Future<void> _selectSuggestion(Map<String, dynamic> suggestion) async {
    final placeId = suggestion['place_id']?.toString();
    if (placeId == null || placeId.isEmpty) {
      setState(
        () => _error = 'Il risultato selezionato non ha un identificativo.',
      );
      return;
    }
    final requestVersion = ++_requestVersion;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _googleRequest('/maps/api/place/details/json', {
        'place_id': placeId,
        'fields': 'formatted_address,geometry/location',
        'language': 'it',
      });
      if (result['status'] != 'OK') {
        throw StateError(
          result['error_message']?.toString() ??
              'Google Places ha restituito lo stato ${result['status']}.',
        );
      }
      final place = result['result'] as Map<String, dynamic>?;
      final address = place?['formatted_address']?.toString();
      final location =
          (place?['geometry'] as Map<String, dynamic>?)?['location']
              as Map<String, dynamic>?;
      final latitude = (location?['lat'] as num?)?.toDouble();
      final longitude = (location?['lng'] as num?)?.toDouble();
      if (address == null || latitude == null || longitude == null) {
        throw const FormatException(
          'Google Places non ha restituito indirizzo e coordinate.',
        );
      }
      if (!mounted || requestVersion != _requestVersion) return;
      _controller.text = address;
      widget.onAddressChanged(address);
      widget.onCoordinatesChanged(latitude, longitude);
      setState(() {
        _selected = true;
        _suggestions = [];
      });
    } catch (error) {
      if (mounted && requestVersion == _requestVersion) {
        setState(() => _error = 'Indirizzo non selezionato: $error');
      }
    } finally {
      if (mounted && requestVersion == _requestVersion) {
        setState(() => _loading = false);
      }
    }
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
                final formatting =
                    suggestion['structured_formatting']
                        as Map<String, dynamic>?;
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.place_outlined),
                  title: Text(
                    (formatting?['main_text'] ??
                            suggestion['description'] ??
                            '')
                        .toString(),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: formatting?['secondary_text'] == null
                      ? null
                      : Text(formatting!['secondary_text'].toString()),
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
