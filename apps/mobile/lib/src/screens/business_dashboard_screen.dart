import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../main.dart';
import '../theme/app_theme.dart';
import '../widgets/address_search_input.dart';
import '../widgets/badge_uploader.dart';

class BusinessDashboardScreen extends StatefulWidget {
  const BusinessDashboardScreen({super.key});

  @override
  State<BusinessDashboardScreen> createState() =>
      _BusinessDashboardScreenState();
}

class _BusinessDashboardScreenState extends State<BusinessDashboardScreen> {
  late Future<List<Map<String, dynamic>>> _businesses;
  bool _busy = false;
  bool _accountChecked = false;
  bool _isBusinessAccount = false;

  @override
  void initState() {
    super.initState();
    _businesses = _loadBusinesses();
    _checkAccountType();
  }

  Future<void> _checkAccountType() async {
    final client = supabaseOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      if (mounted) {
        setState(() => _accountChecked = true);
      }
      return;
    }
    try {
      final profile = await client
          .from('profiles')
          .select('account_type')
          .eq('id', user.id)
          .maybeSingle();
      if (mounted) {
        setState(() {
          _isBusinessAccount = profile?['account_type'] == 'business';
          _accountChecked = true;
        });
      }
    } catch (error) {
      debugPrint('CutroGo business account check failed: ${error.runtimeType}');
      if (mounted) {
        setState(() => _accountChecked = true);
        _showMessage('Impossibile verificare il tipo di account. Riprova.');
      }
    }
  }

  Future<List<Map<String, dynamic>>> _loadBusinesses() async {
    final client = supabaseOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return [];
    final rows = await client
        .from('business_memberships')
        .select(
          'status,review_note,business:businesses(id,name,status,address,latitude,longitude,phone,email,website_url,whatsapp_number,description,logo_path)',
        )
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    return rows.map((row) {
      final business = row['business'];
      if (business is Map<String, dynamic>) {
        return {
          ...business,
          'membership_status': row['status'],
          'review_note': row['review_note'],
        };
      }
      return <String, dynamic>{
        'name': 'Attività non più disponibile',
        'membership_status': row['status'],
        'review_note': row['review_note'],
      };
    }).toList();
  }

  void _reload() => setState(() => _businesses = _loadBusinesses());

  Future<void> _refresh() async {
    final next = _loadBusinesses();
    setState(() => _businesses = next);
    await next;
  }

  Future<void> _createRequest() async {
    final client = supabaseOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    setState(() => _busy = true);
    try {
      final categories = await client
          .from('business_categories')
          .select('id,name')
          .eq('is_active', true)
          .order('sort_order');
      if (!mounted) return;
      final form = await showDialog<_BusinessFormData>(
        context: context,
        builder: (context) => _BusinessRequestDialog(categories: categories),
      );
      if (form == null) return;
      await client.rpc(
        'submit_business_request',
        params: {
          'business_name': form.name,
          'business_slug': _slugify(form.name),
          'business_description': form.description,
          'business_address': form.address,
          'business_latitude': form.latitude,
          'business_longitude': form.longitude,
          'business_phone': form.phone,
          'business_category_id': form.categoryId,
        },
      );
      _showMessage(
        'Richiesta inviata. Potrai gestire la scheda dopo la verifica.',
      );
      _reload();
    } on PostgrestException catch (error) {
      debugPrint('CutroGo business submission failed: ${error.runtimeType}');
      _showMessage('Richiesta non completata. Verifica i dati e riprova.');
    } catch (error) {
      debugPrint('CutroGo business submission failed: ${error.runtimeType}');
      _showMessage('Richiesta non completata. Riprova più tardi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestAssociation() async {
    final client = supabaseOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    setState(() => _busy = true);
    try {
      final businesses = await client
          .from('businesses')
          .select('id,name,address')
          .eq('status', 'published')
          .order('name')
          .limit(100);
      if (!mounted) return;
      if (businesses.isEmpty) {
        _showMessage('Non ci sono attività pubblicate da richiedere.');
        return;
      }
      final businessId = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Richiedi associazione'),
          children: businesses
              .map(
                (business) => SimpleDialogOption(
                  onPressed: () =>
                      Navigator.pop(context, business['id'] as String),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(business['name'].toString()),
                    subtitle: Text(business['address']?.toString() ?? ''),
                  ),
                ),
              )
              .toList(),
        ),
      );
      if (businessId == null) return;
      await client.rpc(
        'request_business_membership',
        params: {'target_business_id': businessId},
      );
      _showMessage('Richiesta di associazione inviata per la verifica.');
      _reload();
    } on PostgrestException catch (error) {
      debugPrint('CutroGo membership request failed: ${error.runtimeType}');
      _showMessage('Richiesta non completata. Verifica i dati e riprova.');
    } catch (error) {
      debugPrint('CutroGo membership request failed: ${error.runtimeType}');
      _showMessage('Richiesta non completata. Riprova più tardi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _slugify(String value) => value
      .toLowerCase()
      .trim()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final client = supabaseOrNull;
    if (client?.auth.currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Le mie attività')),
        body: Center(
          child: Padding(
            padding: AppSpacing.cardPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.storefront_outlined,
                  size: 48,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Accedi per gestire le tue schede',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: () => context.go('/auth'),
                  child: const Text('Accedi'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (!_accountChecked) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!_isBusinessAccount) {
      return Scaffold(
        appBar: AppBar(title: const Text('Le mie attività')),
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Questa sezione è riservata agli account attività o associazione.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyLarge,
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Le mie attività'),
        actions: [
          IconButton(
            tooltip: 'Richiedi una nuova scheda',
            onPressed: _busy ? null : _createRequest,
            icon: const Icon(Icons.add_business_outlined),
          ),
          IconButton(
            tooltip: 'Richiedi associazione a un’attività esistente',
            onPressed: _busy ? null : _requestAssociation,
            icon: const Icon(Icons.link),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _businesses,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Impossibile caricare le schede. Controlla la connessione e riprova.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton.tonal(
                      onPressed: _reload,
                      child: const Text('Riprova'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.data!.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xxxl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.storefront_outlined,
                      size: 48,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Non hai ancora una scheda attività',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Invia una richiesta per creare o associare la tua attività.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton.icon(
                      onPressed: _busy ? null : _createRequest,
                      icon: const Icon(Icons.add_business_outlined),
                      label: const Text('Richiedi una scheda'),
                    ),
                    TextButton(
                      onPressed: _busy ? null : _requestAssociation,
                      child: const Text(
                        'Associa il tuo account a un’attività esistente',
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.huge,
              ),
              itemCount: snapshot.data!.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) => _BusinessCard(
                business: snapshot.data![index],
                onUpdated: _reload,
                onMessage: _showMessage,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BusinessCard extends StatelessWidget {
  const _BusinessCard({
    required this.business,
    required this.onUpdated,
    required this.onMessage,
  });

  final Map<String, dynamic> business;
  final VoidCallback onUpdated;
  final ValueChanged<String> onMessage;

  String get _status {
    if (business['membership_status'] == 'pending') {
      return business['status'] == 'pending'
          ? 'Nuova scheda in revisione'
          : 'Associazione in revisione';
    }
    if (business['membership_status'] == 'revoked' &&
        business['review_note'] != null) {
      return 'Rifiutata';
    }
    if (business['membership_status'] == 'active') {
      return switch (business['status']) {
        'pending' => 'Scheda in revisione',
        'published' => 'Associazione approvata · Pubblicata',
        'suspended' => 'Associazione approvata · Sospesa',
        'archived' => 'Associazione approvata · Archiviata',
        _ => 'Associazione approvata · Bozza',
      };
    }
    return 'Stato non disponibile';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final imagePath = business['logo_path']?.toString();
    final imageUrl = imagePath == null || supabaseOrNull == null
        ? null
        : supabaseOrNull!.storage
              .from('business-media')
              .getPublicUrl(imagePath);
    final canEdit =
        business['membership_status'] == 'active' &&
        (business['status'] == 'published' || business['status'] == 'draft');
    final statusColor =
        _status.contains('respinta') || _status.contains('Rifiutata')
        ? colors.error
        : _status.contains('revisione')
        ? AppPalette.warning
        : business['membership_status'] == 'active'
        ? AppPalette.success
        : colors.onSurfaceVariant;
    return AppPanel(
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BadgeUploader(
                category: BadgeCategory.activities,
                currentImage: imageUrl,
                enabled: canEdit,
                onImageChange: _uploadImage,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      business['name'].toString(),
                      style: AppTextStyles.headlineSmall,
                    ),
                    if (business['address'] != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        business['address'].toString(),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Chip(
                      label: Text(_status),
                      backgroundColor: statusColor.withValues(alpha: .12),
                      labelStyle: AppTextStyles.labelSmall.copyWith(
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (business['review_note'] != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Nota della revisione: ${business['review_note']}',
              style: AppTextStyles.bodySmall.copyWith(color: colors.error),
            ),
          ],
          if (canEdit) ...[
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: () => _edit(context),
              child: const Text('Modifica scheda'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              onPressed: () => _manageHours(context),
              child: const Text('Gestisci orari'),
            ),
            TextButton(
              onPressed: () =>
                  context.push('/detail/businesses/${business['id']}'),
              child: const Text('Anteprima pubblica'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context) async {
    final name = TextEditingController(text: business['name']?.toString());
    final description = TextEditingController(
      text: business['description']?.toString(),
    );
    var address = business['address']?.toString() ?? '';
    double? latitude = (business['latitude'] as num?)?.toDouble();
    double? longitude = (business['longitude'] as num?)?.toDouble();
    final phone = TextEditingController(text: business['phone']?.toString());
    final email = TextEditingController(text: business['email']?.toString());
    final website = TextEditingController(
      text: business['website_url']?.toString(),
    );
    final whatsapp = TextEditingController(
      text: business['whatsapp_number']?.toString(),
    );
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifica scheda'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Nome'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: description,
                decoration: const InputDecoration(labelText: 'Descrizione'),
                maxLines: 3,
              ),
              const SizedBox(height: 10),
              AddressSearchInput(
                initialAddress: address,
                initialLatitude: latitude,
                initialLongitude: longitude,
                onAddressChanged: (value) => address = value,
                onCoordinatesChanged: (lat, lng) {
                  latitude = lat;
                  longitude = lng;
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phone,
                decoration: const InputDecoration(labelText: 'Telefono'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: email,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: website,
                decoration: const InputDecoration(labelText: 'Sito web'),
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: whatsapp,
                decoration: const InputDecoration(labelText: 'WhatsApp'),
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Salva'),
          ),
        ],
      ),
    );
    if (result == true) {
      try {
        await supabaseOrNull!
            .from('businesses')
            .update({
              'name': name.text.trim(),
              'description': description.text.trim(),
              'address': address.trim(),
              'latitude': latitude,
              'longitude': longitude,
              'phone': phone.text.trim(),
              'email': email.text.trim().isEmpty ? null : email.text.trim(),
              'website_url': website.text.trim().isEmpty
                  ? null
                  : website.text.trim(),
              'whatsapp_number': whatsapp.text.trim().isEmpty
                  ? null
                  : whatsapp.text.trim(),
            })
            .eq('id', business['id']);
        onMessage('Scheda aggiornata.');
        onUpdated();
      } catch (error) {
        debugPrint('CutroGo business update failed: ${error.runtimeType}');
        onMessage('Salvataggio non riuscito. Riprova.');
      }
    }
    name.dispose();
    description.dispose();
    phone.dispose();
    email.dispose();
    website.dispose();
    whatsapp.dispose();
  }

  Future<void> _uploadImage(File image) async {
    final client = supabaseOrNull!;
    final path =
        '${business['id']}/${DateTime.now().microsecondsSinceEpoch}.jpg';
    await client.storage
        .from('business-media')
        .upload(
          path,
          image,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    await client
        .from('businesses')
        .update({'logo_path': path})
        .eq('id', business['id']);
    await client.from('business_images').insert({
      'business_id': business['id'],
      'storage_path': path,
      'alt_text': business['name'],
    });
    onMessage('Immagine caricata.');
    onUpdated();
  }

  Future<void> _manageHours(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _HoursManager(
        businessId: business['id'].toString(),
        onMessage: onMessage,
      ),
    );
    onUpdated();
  }
}

class _BusinessRequestDialog extends StatefulWidget {
  const _BusinessRequestDialog({required this.categories});

  final List<Map<String, dynamic>> categories;

  @override
  State<_BusinessRequestDialog> createState() => _BusinessRequestDialogState();
}

class _BusinessRequestDialogState extends State<_BusinessRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _phone = TextEditingController();
  String? _categoryId;
  String _address = '';
  double? _latitude;
  double? _longitude;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Richiedi una scheda'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nome attività'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Campo obbligatorio.'
                    : null,
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _categoryId,
                decoration: const InputDecoration(labelText: 'Categoria'),
                items: widget.categories
                    .map(
                      (category) => DropdownMenuItem<String>(
                        value: category['id'].toString(),
                        child: Text(category['name'].toString()),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _categoryId = value),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _description,
                decoration: const InputDecoration(labelText: 'Descrizione'),
                maxLines: 3,
              ),
              const SizedBox(height: 10),
              AddressSearchInput(
                onAddressChanged: (value) => _address = value,
                onCoordinatesChanged: (latitude, longitude) {
                  _latitude = latitude;
                  _longitude = longitude;
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _phone,
                decoration: const InputDecoration(labelText: 'Telefono'),
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(
              context,
              _BusinessFormData(
                name: _name.text.trim(),
                description: _description.text.trim(),
                address: _address.trim(),
                latitude: _latitude,
                longitude: _longitude,
                phone: _phone.text.trim(),
                categoryId: _categoryId,
              ),
            );
          },
          child: const Text('Invia'),
        ),
      ],
    );
  }
}

class _BusinessFormData {
  const _BusinessFormData({
    required this.name,
    required this.description,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.phone,
    required this.categoryId,
  });

  final String name;
  final String description;
  final String address;
  final double? latitude;
  final double? longitude;
  final String phone;
  final String? categoryId;
}

class _HoursManager extends StatefulWidget {
  const _HoursManager({required this.businessId, required this.onMessage});

  final String businessId;
  final ValueChanged<String> onMessage;

  @override
  State<_HoursManager> createState() => _HoursManagerState();
}

class _HoursManagerState extends State<_HoursManager> {
  late Future<List<Map<String, dynamic>>> _hours;

  static const _days = [
    'Domenica',
    'Lunedì',
    'Martedì',
    'Mercoledì',
    'Giovedì',
    'Venerdì',
    'Sabato',
  ];

  @override
  void initState() {
    super.initState();
    _hours = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    try {
      return await supabaseOrNull!
          .from('business_hours')
          .select('id,weekday,opens_at,closes_at,is_closed')
          .eq('business_id', widget.businessId)
          .order('weekday');
    } catch (error) {
      debugPrint('CutroGo business hours loading failed: ${error.runtimeType}');
      rethrow;
    }
  }

  void _reload() => setState(() => _hours = _load());

  Future<void> _add() async {
    final value = await showDialog<_HoursValue>(
      context: context,
      builder: (context) => const _HoursDialog(),
    );
    if (value == null) return;
    try {
      await supabaseOrNull!.from('business_hours').insert({
        'business_id': widget.businessId,
        'weekday': value.weekday,
        'opens_at': value.closed ? null : value.opensAt,
        'closes_at': value.closed ? null : value.closesAt,
        'is_closed': value.closed,
      });
      _reload();
    } catch (error) {
      debugPrint('CutroGo business hours insert failed: ${error.runtimeType}');
      widget.onMessage('Orario non salvato. Riprova.');
    }
  }

  Future<void> _delete(String id) async {
    try {
      await supabaseOrNull!.from('business_hours').delete().eq('id', id);
      _reload();
    } catch (error) {
      debugPrint('CutroGo business hours delete failed: ${error.runtimeType}');
      widget.onMessage('Orario non eliminato. Riprova.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          18,
          18,
          MediaQuery.viewInsetsOf(context).bottom + 18,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .65,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Orari di apertura',
                      style: AppTextStyles.headlineLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Aggiungi fascia oraria',
                    onPressed: _add,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _hours,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Impossibile caricare gli orari. Riprova.',
                            ),
                            TextButton(
                              onPressed: _reload,
                              child: const Text('Riprova'),
                            ),
                          ],
                        ),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.data!.isEmpty) {
                      return const Center(
                        child: Text('Nessun orario inserito.'),
                      );
                    }
                    return ListView(
                      children: snapshot.data!.map((row) {
                        final day = _days[row['weekday'] as int];
                        final label = row['is_closed'] == true
                            ? 'Chiuso'
                            : '${row['opens_at'].toString().substring(0, 5)} – ${row['closes_at'].toString().substring(0, 5)}';
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(day),
                          subtitle: Text(label),
                          trailing: IconButton(
                            tooltip: 'Rimuovi fascia',
                            onPressed: () => _delete(row['id'].toString()),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HoursDialog extends StatefulWidget {
  const _HoursDialog();

  @override
  State<_HoursDialog> createState() => _HoursDialogState();
}

class _HoursDialogState extends State<_HoursDialog> {
  int _weekday = 1;
  TimeOfDay? _opens;
  TimeOfDay? _closes;
  bool _closed = false;
  String? _error;

  String _format(TimeOfDay? time) =>
      time == null ? 'Scegli orario' : time.format(context);

  Future<void> _selectTime(bool isOpen) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: isOpen
          ? (_opens ?? const TimeOfDay(hour: 9, minute: 0))
          : (_closes ?? const TimeOfDay(hour: 18, minute: 0)),
    );
    if (selected == null) return;
    setState(() {
      if (isOpen) {
        _opens = selected;
      } else {
        _closes = selected;
      }
      _error = null;
    });
  }

  void _submit() {
    if (!_closed && (_opens == null || _closes == null)) {
      setState(() => _error = 'Seleziona entrambi gli orari.');
      return;
    }
    if (!_closed &&
        (_opens!.hour * 60 + _opens!.minute) >=
            (_closes!.hour * 60 + _closes!.minute)) {
      setState(() => _error = 'L’orario di chiusura deve essere successivo.');
      return;
    }
    String? toDatabaseTime(TimeOfDay? time) => time == null
        ? null
        : '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:00';
    Navigator.pop(
      context,
      _HoursValue(
        weekday: _weekday,
        opensAt: toDatabaseTime(_opens),
        closesAt: toDatabaseTime(_closes),
        closed: _closed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Aggiungi orario'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<int>(
            initialValue: _weekday,
            decoration: const InputDecoration(labelText: 'Giorno'),
            items: const [
              DropdownMenuItem(value: 0, child: Text('Domenica')),
              DropdownMenuItem(value: 1, child: Text('Lunedì')),
              DropdownMenuItem(value: 2, child: Text('Martedì')),
              DropdownMenuItem(value: 3, child: Text('Mercoledì')),
              DropdownMenuItem(value: 4, child: Text('Giovedì')),
              DropdownMenuItem(value: 5, child: Text('Venerdì')),
              DropdownMenuItem(value: 6, child: Text('Sabato')),
            ],
            onChanged: (value) => setState(() => _weekday = value ?? 1),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Giorno di chiusura'),
            value: _closed,
            onChanged: (value) => setState(() => _closed = value),
          ),
          if (!_closed)
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => _selectTime(true),
                    child: Text('Apre: ${_format(_opens)}'),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () => _selectTime(false),
                    child: Text('Chiude: ${_format(_closes)}'),
                  ),
                ),
              ],
            ),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Salva')),
      ],
    );
  }
}

class _HoursValue {
  const _HoursValue({
    required this.weekday,
    required this.opensAt,
    required this.closesAt,
    required this.closed,
  });

  final int weekday;
  final String? opensAt;
  final String? closesAt;
  final bool closed;
}
