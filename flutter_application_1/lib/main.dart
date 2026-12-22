import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api_client.dart';

const _green = Color(0xFF247A4B);
const _greenDark = Color(0xFF17623A);
const _mint = Color(0xFFE8F3E9);
const _ink = Color(0xFF203329);
const _muted = Color(0xFF758278);
const _line = Color(0xFFE4EAE3);
const _background = Color(0xFFF3F6F0);

void main() => runApp(const SampahKuApp());

class SampahKuApp extends StatefulWidget {
  const SampahKuApp({super.key});

  @override
  State<SampahKuApp> createState() => _SampahKuAppState();
}

class _SampahKuAppState extends State<SampahKuApp> {
  final _api = SampahKuApi();
  Map<String, dynamic>? _user;
  bool _loading = true;
  String? _startupError;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final response = await _api.getSession();
      final user = response['user'];
      if (mounted) {
        setState(() {
          _user = user is Map ? Map<String, dynamic>.from(user) : null;
          _startupError = null;
          _loading = false;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _startupError = error.message;
          _loading = false;
        });
      }
    }
  }

  void _authenticated(Map<String, dynamic> user) {
    setState(() {
      _user = user;
      _startupError = null;
    });
  }

  Future<void> _logout() async {
    try {
      await _api.logout();
      if (mounted) setState(() => _user = null);
    } on ApiException catch (error) {
      if (mounted) _showSnack(context, error.message, isError: true);
    }
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SampahKu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: _green),
        scaffoldBackgroundColor: _background,
        appBarTheme: const AppBarTheme(
          backgroundColor: _background,
          foregroundColor: _ink,
          elevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _green, width: 1.5),
          ),
        ),
      ),
      home: _loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _user == null
              ? AuthScreen(
                  api: _api,
                  startupError: _startupError,
                  onAuthenticated: _authenticated,
                )
              : AppShell(api: _api, user: _user!, onLogout: _logout),
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    required this.api,
    required this.onAuthenticated,
    this.startupError,
    super.key,
  });

  final SampahKuApi api;
  final ValueChanged<Map<String, dynamic>> onAuthenticated;
  final String? startupError;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_register) {
        await widget.api.register(
          _name.text.trim(),
          _email.text.trim(),
          _password.text,
        );
        if (mounted) {
          setState(() {
            _register = false;
            _password.clear();
          });
          _showSnack(context, 'Akun berhasil dibuat. Silakan masuk.');
        }
      } else {
        final result = await widget.api.login(
          _email.text.trim(),
          _password.text,
        );
        final user = result['user'];
        if (user is! Map) {
          throw const ApiException('Informasi akun dari server tidak valid.');
        }
        widget.onAuthenticated(Map<String, dynamic>.from(user));
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: AppCard(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Brand(),
                      const SizedBox(height: 26),
                      Text(
                        _register ? 'Buat akun masyarakat' : 'Selamat datang',
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        _register
                            ? 'Daftar untuk mulai menggunakan layanan bank sampah.'
                            : 'Masuk untuk mengelola akun dan saldo bank sampah.',
                        style: const TextStyle(color: _muted, height: 1.5),
                      ),
                      if (widget.startupError != null) ...[
                        const SizedBox(height: 16),
                        _InlineError(message: widget.startupError!),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 16),
                        _InlineError(message: _error!),
                      ],
                      const SizedBox(height: 18),
                      if (_register) ...[
                        TextFormField(
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          maxLength: 120,
                          decoration: const InputDecoration(
                            labelText: 'Nama lengkap',
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                                  ? 'Nama wajib diisi.'
                                  : null,
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(labelText: 'Email'),
                        validator: (value) => value == null ||
                                !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                    .hasMatch(value.trim())
                            ? 'Masukkan email yang valid.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        autofillHints: [
                          _register
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        decoration: InputDecoration(
                          labelText: 'Kata sandi',
                          helperText: _register ? 'Minimal 12 karakter.' : null,
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (value) => value == null ||
                                value.isEmpty ||
                                (_register && value.length < 12)
                            ? _register
                                ? 'Kata sandi minimal 12 karakter.'
                                : 'Kata sandi wajib diisi.'
                            : null,
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: _green,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                        child: _busy
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(_register ? 'Daftar' : 'Masuk'),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                  _register = !_register;
                                  _error = null;
                                }),
                        child: Text(
                          _register
                              ? 'Sudah punya akun? Masuk'
                              : 'Belum punya akun masyarakat? Daftar',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({
    required this.api,
    required this.user,
    required this.onLogout,
    super.key,
  });

  final SampahKuApi api;
  final Map<String, dynamic> user;
  final Future<void> Function() onLogout;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  bool get _isAdmin => widget.user['role'] == 'admin';

  @override
  Widget build(BuildContext context) {
    final destinations = _isAdmin
        ? const [
            _Destination('Ringkasan', Icons.dashboard_outlined),
            _Destination('Setoran', Icons.recycling_outlined),
            _Destination('Penarikan', Icons.account_balance_wallet_outlined),
            _Destination('Pesan', Icons.chat_bubble_outline),
            _Destination('Pengguna', Icons.people_outline),
          ]
        : const [
            _Destination('Beranda', Icons.home_outlined),
            _Destination('Setor', Icons.recycling_outlined),
            _Destination('Saldo', Icons.account_balance_wallet_outlined),
            _Destination('Chat', Icons.chat_bubble_outline),
          ];
    final pages = _isAdmin
        ? [
            AdminOverviewPage(api: widget.api),
            AdminDepositsPage(api: widget.api),
            AdminWithdrawalsPage(api: widget.api),
            AdminChatPage(api: widget.api),
            AdminUsersPage(api: widget.api),
          ]
        : [
            MemberHomePage(
              api: widget.api,
              user: widget.user,
              onNavigate: (index) => setState(() => _index = index),
            ),
            MemberCollectionPage(api: widget.api),
            WalletPage(api: widget.api, user: widget.user),
            MemberChatPage(api: widget.api),
          ];

    return Scaffold(
      appBar: AppBar(
        title: const _Brand(compact: true),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Akun',
            onSelected: (value) {
              if (value == 'logout') widget.onLogout();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.user['name']?.toString() ?? 'SampahKu',
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _isAdmin ? 'Administrator' : 'Masyarakat',
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'logout',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.logout),
                  title: Text('Keluar'),
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: _mint,
                child: Text(
                  _initial(widget.user['name']?.toString() ?? 'S'),
                  style: const TextStyle(
                    color: _greenDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SizedBox.expand(
        child: IndexedStack(index: _index, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: [
          for (final destination in destinations)
            NavigationDestination(
              icon: Icon(destination.icon),
              label: destination.label,
            ),
        ],
      ),
    );
  }
}

class _Destination {
  const _Destination(this.label, this.icon);

  final String label;
  final IconData icon;
}

class MemberHomePage extends StatefulWidget {
  const MemberHomePage({
    required this.api,
    required this.user,
    required this.onNavigate,
    super.key,
  });

  final SampahKuApi api;
  final Map<String, dynamic> user;
  final ValueChanged<int> onNavigate;

  @override
  State<MemberHomePage> createState() => _MemberHomePageState();
}

class _MemberHomePageState extends State<MemberHomePage> {
  String? _balance;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadBalance();
  }

  Future<void> _loadBalance() async {
    try {
      final data = await widget.api.getWallet();
      if (mounted) {
        setState(() {
          _balance = formatMoney(data['balance']);
          _error = null;
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.user['name']?.toString() ?? 'Sahabat';
    return RefreshIndicator(
      onRefresh: _loadBalance,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(17, 8, 17, 28),
        children: [
          const _Eyebrow('BANK SAMPAH DIGITAL'),
          const SizedBox(height: 4),
          Text(
            'Dashboard',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(color: _ink, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 17),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                colors: [_greenDark, Color(0xFF398D59)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Tag('BANK SAMPAH DIGITAL'),
                const SizedBox(height: 14),
                Text(
                  'Halo, $name!',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Kelola saldo dan hubungi admin dari satu tempat.',
                  style: TextStyle(color: Color(0xFFE2F1E5), height: 1.5),
                ),
                const SizedBox(height: 19),
                OutlinedButton.icon(
                  onPressed: () => widget.onNavigate(2),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _greenDark,
                    backgroundColor: Colors.white,
                    side: BorderSide.none,
                  ),
                  icon: const Icon(Icons.account_balance_wallet_outlined),
                  label: const Text('Lihat saldo'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Saldo tersedia',
                  value: _balance ?? '—',
                  error: _error,
                  onTap: () => widget.onNavigate(2),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: _StatCard(
                  icon: Icons.support_agent,
                  label: 'Bantuan',
                  value: 'Chat admin',
                  onTap: () => widget.onNavigate(3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const _SectionTitle(
            title: 'Akses cepat',
            subtitle: 'Setorkan sampah dan kelola akun',
          ),
          const SizedBox(height: 11),
          _QuickAction(
            icon: Icons.recycling_outlined,
            title: 'Setor sampah',
            subtitle: 'Pilih antar langsung atau minta dijemput',
            onTap: () => widget.onNavigate(1),
          ),
          const SizedBox(height: 9),
          _QuickAction(
            icon: Icons.payments_outlined,
            title: 'Tarik saldo',
            subtitle: 'Ajukan penarikan melalui bank atau e-wallet',
            onTap: () => widget.onNavigate(2),
          ),
          const SizedBox(height: 9),
          _QuickAction(
            icon: Icons.chat_outlined,
            title: 'Pusat bantuan',
            subtitle: 'Kirim pesan pribadi kepada admin SampahKu',
            onTap: () => widget.onNavigate(3),
          ),
          const SizedBox(height: 17),
          const _Note(
            'Estimasi setoran dihitung dari berat dan tarif kategori. '
            'Saldo baru masuk setelah admin memeriksa lokasi dan berat akhir.',
          ),
        ],
      ),
    );
  }
}

class MemberCollectionPage extends StatefulWidget {
  const MemberCollectionPage({required this.api, super.key});

  final CollectionApi api;

  @override
  State<MemberCollectionPage> createState() => _MemberCollectionPageState();
}

class _MemberCollectionPageState extends State<MemberCollectionPage> {
  final _weightController = TextEditingController(text: '1');
  final _addressController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();
  final _notesController = TextEditingController();
  Map<String, dynamic>? _data;
  String _method = 'antar';
  int? _wasteTypeId;
  int? _collectionPointId;
  DateTime? _scheduledDate;
  TimeOfDay _scheduledTime = const TimeOfDay(hour: 9, minute: 0);
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scheduledDate = DateTime.now().add(const Duration(days: 1));
    _load();
  }

  @override
  void dispose() {
    _weightController.dispose();
    _addressController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _wasteTypes =>
      ((_data?['waste_types'] as List<dynamic>?) ?? [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

  List<Map<String, dynamic>> get _collectionPoints =>
      ((_data?['collection_points'] as List<dynamic>?) ?? [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

  List<Map<String, dynamic>> get _collections =>
      ((_data?['collections'] as List<dynamic>?) ?? [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

  Map<String, dynamic>? get _selectedWasteType {
    for (final item in _wasteTypes) {
      if ((item['id'] as num?)?.toInt() == _wasteTypeId) return item;
    }
    return null;
  }

  Map<String, dynamic>? get _selectedCollectionPoint {
    for (final item in _collectionPoints) {
      if ((item['id'] as num?)?.toInt() == _collectionPointId) return item;
    }
    return null;
  }

  double get _estimate {
    final rawWeight = _weightController.text.trim().replaceAll(',', '.');
    if (!RegExp(r'^\d{1,8}(?:\.\d{1,2})?$').hasMatch(rawWeight)) return 0;
    final weight = double.tryParse(rawWeight);
    final price = double.tryParse('${_selectedWasteType?['price_per_kg']}');
    if (weight == null ||
        price == null ||
        !weight.isFinite ||
        !price.isFinite ||
        weight <= 0) {
      return 0;
    }
    return weight * price;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.api.getCollections();
      if (!mounted) return;
      final types = (data['waste_types'] as List<dynamic>?) ?? [];
      final points = (data['collection_points'] as List<dynamic>?) ?? [];
      setState(() {
        _data = data;
        if (!types.any(
          (item) => (item as Map)['id'] == _wasteTypeId,
        )) {
          _wasteTypeId = types.isEmpty
              ? null
              : ((types.first as Map)['id'] as num).toInt();
        }
        if (!points.any(
          (item) => (item as Map)['id'] == _collectionPointId,
        )) {
          _collectionPointId = points.isEmpty
              ? null
              : ((points.first as Map)['id'] as num).toInt();
        }
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = _scheduledDate ?? now.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) setState(() => _scheduledDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _scheduledTime,
    );
    if (picked != null) setState(() => _scheduledTime = picked);
  }

  Future<void> _submit() async {
    final weightValue = _weightController.text.trim().replaceAll(',', '.');
    final weight = double.tryParse(weightValue);
    if (_wasteTypeId == null) {
      _showSnack(context, 'Jenis sampah belum tersedia.', isError: true);
      return;
    }
    if (weight == null ||
        !weight.isFinite ||
        weight <= 0 ||
        !RegExp(r'^\d{1,8}(?:\.\d{1,2})?$').hasMatch(weightValue)) {
      _showSnack(
        context,
        'Masukkan berat lebih dari 0 kg dengan maksimal 2 angka desimal.',
        isError: true,
      );
      return;
    }
    if (_method == 'antar' && _collectionPointId == null) {
      _showSnack(context, 'Belum ada titik antar yang tersedia.',
          isError: true);
      return;
    }
    if (_method == 'jemput') {
      final latitude = double.tryParse(_latitudeController.text.trim());
      final longitude = double.tryParse(_longitudeController.text.trim());
      if (_addressController.text.trim().isEmpty ||
          latitude == null ||
          longitude == null ||
          !latitude.isFinite ||
          !longitude.isFinite ||
          latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        _showSnack(
          context,
          'Isi alamat dan koordinat lokasi penjemputan yang valid.',
          isError: true,
        );
        return;
      }
    }

    setState(() => _submitting = true);
    try {
      final date =
          _scheduledDate ?? DateTime.now().add(const Duration(days: 1));
      final scheduledAt = [
        '${date.year.toString().padLeft(4, '0')}-'
            '${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}',
        '${_scheduledTime.hour.toString().padLeft(2, '0')}:'
            '${_scheduledTime.minute.toString().padLeft(2, '0')}:00',
      ].join(' ');
      final result = await widget.api.createCollection(
        wasteTypeId: _wasteTypeId!,
        method: _method,
        weightKg: weightValue,
        collectionPointId: _method == 'antar' ? _collectionPointId : null,
        address: _method == 'jemput' ? _addressController.text.trim() : null,
        latitude: _method == 'jemput' ? _latitudeController.text.trim() : null,
        longitude:
            _method == 'jemput' ? _longitudeController.text.trim() : null,
        scheduledAt: _method == 'jemput' ? scheduledAt : null,
        notes: _notesController.text.trim(),
      );
      await _load();
      if (mounted) {
        _showSnack(
          context,
          'Permintaan ${result['transaction_code']} tercatat. Menunggu konfirmasi admin.',
        );
      }
    } on ApiException catch (error) {
      if (mounted) _showSnack(context, error.message, isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        primary: false,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const _Eyebrow('BANK SAMPAH DIGITAL'),
          const SizedBox(height: 5),
          Text('Setor Sampah', style: _pageTitle(context)),
          const SizedBox(height: 5),
          const Text(
            'Pilih cara pengumpulan, kategori, dan perkiraan berat sampah.',
            style: TextStyle(color: _muted, fontSize: 12, height: 1.5),
          ),
          const SizedBox(height: 13),
          if (_error != null) _InlineError(message: _error!),
          if (_loading && _data == null) const _LoadingCard(),
          if (_data != null) ...[
            AppCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionTitle(
                    title: 'Detail setoran',
                    subtitle: 'Harga estimasi mengikuti tarif aktif di server',
                  ),
                  const SizedBox(height: 13),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'antar',
                        icon: Icon(Icons.storefront_outlined),
                        label: Text('Antar'),
                      ),
                      ButtonSegment(
                        value: 'jemput',
                        icon: Icon(Icons.local_shipping_outlined),
                        label: Text('Jemput'),
                      ),
                    ],
                    selected: {_method},
                    onSelectionChanged: (selection) =>
                        setState(() => _method = selection.first),
                  ),
                  const SizedBox(height: 15),
                  DropdownButtonFormField<int>(
                    isExpanded: true,
                    key: ValueKey(_wasteTypeId),
                    initialValue: _wasteTypeId,
                    decoration: const InputDecoration(
                      labelText: 'Jenis sampah',
                    ),
                    items: [
                      for (final type in _wasteTypes)
                        DropdownMenuItem(
                          value: (type['id'] as num).toInt(),
                          child: Text(
                            '${type['name']} · ${formatMoney(type['price_per_kg'])}/kg',
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() => _wasteTypeId = value),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _weightController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Perkiraan berat (kg)',
                      hintText: 'Contoh: 2,5',
                      suffixText: 'kg',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 13),
                  if (_method == 'antar')
                    _buildDropOffLocation()
                  else
                    _buildPickupLocation(),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notesController,
                    maxLength: 2000,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)',
                      hintText: 'Keterangan jenis atau kondisi sampah',
                    ),
                  ),
                  const SizedBox(height: 9),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: _mint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.payments_outlined, color: _green),
                        const SizedBox(width: 11),
                        const Expanded(
                          child: Text(
                            'Estimasi nilai',
                            style: TextStyle(
                              color: _ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          formatMoney(_estimate.round()),
                          style: const TextStyle(
                            color: _greenDark,
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Rumus: berat × harga per kg. Saldo mengikuti berat akhir setelah verifikasi admin.',
                    style: TextStyle(color: _muted, fontSize: 11, height: 1.45),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _submitting ? null : _submit,
                      icon: _submitting
                          ? const SizedBox.square(
                              dimension: 17,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.recycling_outlined),
                      label: Text(
                        _submitting ? 'Menyimpan...' : 'Ajukan setoran',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: _green,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: _SectionTitle(
                    title: 'Status setoran',
                    subtitle: 'Riwayat dan tahapan verifikasi admin',
                  ),
                ),
                IconButton(
                  tooltip: 'Muat ulang',
                  onPressed: _loading ? null : _load,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_collections.isEmpty)
              const _EmptyCard(message: 'Belum ada permintaan setoran.')
            else
              for (final item in _collections) _collectionHistoryCard(item),
          ],
        ],
      ),
    );
  }

  Widget _buildDropOffLocation() {
    final points = _collectionPoints;
    if (points.isEmpty) {
      return const CollectionMapPreview(
        title: 'Titik antar belum tersedia',
        address:
            'Admin perlu menambahkan lokasi dan koordinat sebelum setoran antar dapat diajukan.',
        coordinates: null,
      );
    }
    final point = _selectedCollectionPoint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        DropdownButtonFormField<int>(
          isExpanded: true,
          key: ValueKey(_collectionPointId),
          initialValue: _collectionPointId,
          decoration: const InputDecoration(labelText: 'Titik antar'),
          items: [
            for (final item in points)
              DropdownMenuItem(
                value: (item['id'] as num).toInt(),
                child: Text(item['name']?.toString() ?? 'Titik pengumpulan'),
              ),
          ],
          onChanged: (value) => setState(() => _collectionPointId = value),
        ),
        if (point != null) ...[
          const SizedBox(height: 9),
          CollectionMapPreview(
            title: point['name']?.toString() ?? 'Titik pengumpulan',
            address: point['address']?.toString() ?? '',
            coordinates: _coordinateLabel(
              point['latitude']?.toString(),
              point['longitude']?.toString(),
            ),
            onTap: _mapAction(
              address: point['address']?.toString(),
              latitude: point['latitude']?.toString(),
              longitude: point['longitude']?.toString(),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPickupLocation() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _addressController,
            maxLength: 1000,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Alamat penjemputan',
              hintText: 'Nama jalan, nomor rumah, kelurahan',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _latitudeController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Latitude',
                    hintText: '-6.2000000',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: TextField(
                  controller: _longitudeController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Longitude',
                    hintText: '106.8166667',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const _Note(
            'Pilih titik di Google Maps, salin koordinatnya, lalu masukkan di sini. Gunakan format desimal.',
          ),
          const SizedBox(height: 7),
          CollectionMapPreview(
            title: 'Lokasi penjemputan',
            address: _addressController.text.trim(),
            coordinates: _coordinateLabel(
              _latitudeController.text.trim(),
              _longitudeController.text.trim(),
            ),
            onTap: _mapAction(
              address: _addressController.text.trim(),
              latitude: _latitudeController.text.trim(),
              longitude: _longitudeController.text.trim(),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    _scheduledDate == null
                        ? 'Pilih tanggal'
                        : '${_scheduledDate!.day.toString().padLeft(2, '0')}/'
                            '${_scheduledDate!.month.toString().padLeft(2, '0')}/'
                            '${_scheduledDate!.year}',
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule_outlined),
                  label: Text(_scheduledTime.format(context)),
                ),
              ),
            ],
          ),
        ],
      );

  VoidCallback? _mapAction({
    required String? address,
    required String? latitude,
    required String? longitude,
  }) {
    final latitudeValue = double.tryParse(latitude ?? '');
    final longitudeValue = double.tryParse(longitude ?? '');
    final hasCoordinates = latitudeValue != null &&
        longitudeValue != null &&
        latitudeValue.isFinite &&
        longitudeValue.isFinite &&
        latitudeValue >= -90 &&
        latitudeValue <= 90 &&
        longitudeValue >= -180 &&
        longitudeValue <= 180;
    final query = hasCoordinates
        ? '$latitudeValue,$longitudeValue'
        : address?.trim() ?? '';
    return query.isEmpty ? null : () => _openGoogleMaps(context, query);
  }

  String? _coordinateLabel(String? latitude, String? longitude) {
    final latitudeValue = double.tryParse(latitude ?? '');
    final longitudeValue = double.tryParse(longitude ?? '');
    if (latitudeValue == null ||
        longitudeValue == null ||
        !latitudeValue.isFinite ||
        !longitudeValue.isFinite ||
        latitudeValue < -90 ||
        latitudeValue > 90 ||
        longitudeValue < -180 ||
        longitudeValue > 180) {
      return null;
    }
    return '$latitudeValue, $longitudeValue';
  }

  Widget _collectionHistoryCard(Map<String, dynamic> item) {
    final latitude = item['latitude']?.toString();
    final longitude = item['longitude']?.toString();
    final address = item['address']?.toString() ?? '';
    return AppCard(
      margin: const EdgeInsets.only(bottom: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _IconBox(icon: Icons.recycling_outlined),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['transaction_code']?.toString() ?? 'Setoran',
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${item['waste_name'] ?? 'Sampah'} · '
                      '${item['method'] == 'jemput' ? 'Minta jemput' : 'Antar langsung'}',
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              _StatusPill(status: item['status']?.toString() ?? ''),
            ],
          ),
          const Divider(height: 20),
          _InfoLine(label: 'Berat', value: '${item['weight_kg'] ?? 0} kg'),
          const SizedBox(height: 6),
          _InfoLine(
            label: 'Estimasi nilai',
            value: formatMoney(item['total_amount']),
          ),
          if (item['scheduled_at'] != null) ...[
            const SizedBox(height: 6),
            _InfoLine(
              label: 'Jadwal',
              value: item['scheduled_at'].toString(),
            ),
          ],
          if (item['location_name'] != null || address.isNotEmpty) ...[
            const SizedBox(height: 6),
            _InfoLine(
              label: 'Lokasi',
              value: item['location_name']?.toString() ?? address,
            ),
            if (item['location_name'] != null && address.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  address,
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ),
          ],
          if (latitude != null && longitude != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () =>
                    _openGoogleMaps(context, '$latitude,$longitude'),
                icon: const Icon(Icons.map_outlined, size: 18),
                label: const Text('Lihat lokasi di Google Maps'),
              ),
            ),
        ],
      ),
    );
  }
}

class WalletPage extends StatefulWidget {
  const WalletPage({required this.api, required this.user, super.key});

  final SampahKuApi api;
  final Map<String, dynamic> user;

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class CollectionMapPreview extends StatelessWidget {
  const CollectionMapPreview({
    required this.title,
    required this.address,
    required this.coordinates,
    this.onTap,
  });

  final String title;
  final String address;
  final String? coordinates;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        key: ValueKey('map-preview-$title'),
        width: double.infinity,
        height: 144,
        child: Material(
          color: _background,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _IconBox(icon: Icons.location_on_outlined),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (address.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            address,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: _muted, fontSize: 11),
                          ),
                        ],
                        const SizedBox(height: 3),
                        Text(
                          coordinates ?? 'Koordinat belum tersedia',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _muted, fontSize: 10),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Icon(
                              onTap == null
                                  ? Icons.location_searching_outlined
                                  : Icons.directions_outlined,
                              size: 16,
                              color: onTap == null ? _muted : _green,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                onTap == null
                                    ? 'Lokasi belum siap'
                                    : 'Buka peta / navigasi',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: onTap == null ? _muted : _greenDark,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _WalletPageState extends State<WalletPage> {
  final _account = TextEditingController();
  final _amount = TextEditingController();
  Map<String, dynamic>? _wallet;
  String _method = 'bank';
  String _provider = 'BCA';
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  List<String> get _providers => _method == 'bank'
      ? const ['BCA', 'Mandiri', 'BRI', 'BNI']
      : const ['DANA', 'OVO', 'GoPay', 'ShopeePay'];

  @override
  void initState() {
    super.initState();
    _account.text = widget.user['name']?.toString() ?? '';
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.api.getWallet();
      if (mounted) setState(() => _wallet = data);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    final account = _account.text.trim();
    final amount = int.tryParse(_amount.text.trim());
    if (!RegExp(r'^[0-9+\-\s]{6,30}$').hasMatch(account)) {
      _showSnack(
        context,
        'Masukkan nomor rekening atau nomor HP yang valid.',
        isError: true,
      );
      return;
    }
    if (amount == null || amount < 10000) {
      _showSnack(context, 'Minimal penarikan adalah Rp 10.000.', isError: true);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi penarikan'),
        content: Text(
          'Ajukan ${formatMoney(amount)} ke $_provider dengan nomor $account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ajukan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.api.requestWithdrawal(
        method: _method,
        provider: _provider,
        accountNumber: account,
        amount: amount,
      );
      _amount.clear();
      await _load();
      if (mounted) _showSnack(context, 'Penarikan berhasil diajukan.');
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
        _showSnack(context, error.message, isError: true);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  void dispose() {
    _account.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final withdrawals = (_wallet?['withdrawals'] as List<dynamic>?) ?? const [];
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(17, 8, 17, 28),
        children: [
          const _Eyebrow('AKUN MASYARAKAT'),
          const SizedBox(height: 5),
          Text('Saldo Saya', style: _pageTitle(context)),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19),
              gradient: const LinearGradient(
                colors: [_greenDark, Color(0xFF398D59)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Saldo tersedia',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 8),
                Text(
                  _loading ? 'Memuat…' : formatMoney(_wallet?['balance']),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Saldo pending penarikan sudah ditahan.',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            _InlineError(message: _error!),
          ],
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionTitle(
                  title: 'Tarik saldo',
                  subtitle: 'Minimal Rp 10.000',
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _method,
                  decoration: const InputDecoration(
                    labelText: 'Metode penarikan',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'bank', child: Text('Bank')),
                    DropdownMenuItem(value: 'ewallet', child: Text('E-Wallet')),
                  ],
                  onChanged: _submitting
                      ? null
                      : (value) {
                          if (value == null) return;
                          setState(() {
                            _method = value;
                            _provider = _providers.first;
                          });
                        },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _provider,
                  decoration: InputDecoration(
                    labelText: _method == 'bank' ? 'Bank' : 'E-Wallet',
                  ),
                  items: [
                    for (final provider in _providers)
                      DropdownMenuItem(value: provider, child: Text(provider)),
                  ],
                  onChanged: _submitting
                      ? null
                      : (value) =>
                          setState(() => _provider = value ?? _provider),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _account,
                  keyboardType: TextInputType.phone,
                  maxLength: 30,
                  decoration: InputDecoration(
                    labelText: _method == 'bank'
                        ? 'Nomor rekening'
                        : 'Nomor HP / akun',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _amount,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Jumlah penarikan (Rp)',
                    hintText: 'Minimal 10000',
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _submitting || _loading ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: _green,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: _submitting
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.arrow_upward),
                    label: const Text('Ajukan penarikan'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 17),
          _SectionTitle(
            title: 'Riwayat penarikan',
            subtitle: '${withdrawals.length} permintaan',
            trailing: IconButton(
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh),
              tooltip: 'Muat ulang',
            ),
          ),
          const SizedBox(height: 8),
          if (_loading && _wallet == null)
            const _LoadingCard()
          else if (withdrawals.isEmpty)
            const _EmptyCard(message: 'Belum ada permintaan penarikan.')
          else
            for (final item in withdrawals)
              _WithdrawalTile(item: Map<String, dynamic>.from(item as Map)),
          const SizedBox(height: 12),
          const _Note(
            'Riwayat ini mengikuti data penarikan pada server. Riwayat setoran '
            'tidak disediakan oleh endpoint backend yang tersedia.',
          ),
        ],
      ),
    );
  }
}

class MemberChatPage extends StatefulWidget {
  const MemberChatPage({required this.api, super.key});

  final SampahKuApi api;

  @override
  State<MemberChatPage> createState() => _MemberChatPageState();
}

class _MemberChatPageState extends State<MemberChatPage> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  List<Map<String, dynamic>> _messages = [];
  Timer? _timer;
  bool _loading = true;
  bool _sending = false;
  String? _error;
  int _conversationId = 0;

  @override
  void initState() {
    super.initState();
    _load(forceScroll: true);
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _load());
  }

  Future<void> _load({bool forceScroll = false}) async {
    if (_loading && !forceScroll && _messages.isEmpty) return;
    try {
      final data = await widget.api.getMessages();
      final list = data['messages'];
      if (list is! List) {
        throw const ApiException('Format percakapan dari server tidak valid.');
      }
      if (!mounted) return;
      setState(() {
        _conversationId = (data['conversation_id'] as num?)?.toInt() ?? 0;
        _messages =
            list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
        _error = null;
        _loading = false;
      });
      if (forceScroll) _scrollToBottom();
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    }
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    if (text.length > 4000) {
      _showSnack(context, 'Pesan maksimal 4000 karakter.', isError: true);
      return;
    }
    setState(() => _sending = true);
    try {
      await widget.api.sendMessage(text);
      _text.clear();
      await _load(forceScroll: true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _load(forceScroll: true),
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: [
                const _Eyebrow('PUSAT BANTUAN'),
                const SizedBox(height: 5),
                Text('Chat Admin', style: _pageTitle(context)),
                const SizedBox(height: 14),
                const _ChatHeader(title: 'Admin SampahKu'),
                const SizedBox(height: 12),
                if (_error != null) _InlineError(message: _error!),
                if (_loading && _messages.isEmpty)
                  const _LoadingCard()
                else if (_messages.isEmpty)
                  const _EmptyCard(
                    message: 'Belum ada pesan. Silakan tanyakan kebutuhanmu.',
                  )
                else
                  for (final message in _messages)
                    _MessageBubble(
                      message: message,
                      mine: (message['sender_id'] as num?)?.toInt() !=
                          _conversationId,
                    ),
                const SizedBox(height: 10),
                const _Note(
                  'Jangan kirim kata sandi, PIN, atau informasi rahasia melalui chat.',
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: _line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _text,
                    maxLength: 4000,
                    minLines: 1,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Tulis pesan untuk admin...',
                      counterText: '',
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sending ? null : _send,
                  style: IconButton.styleFrom(backgroundColor: _green),
                  icon: _sending
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send, color: Colors.white),
                  tooltip: 'Kirim',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class AdminOverviewPage extends StatefulWidget {
  const AdminOverviewPage({required this.api, super.key});

  final SampahKuApi api;

  @override
  State<AdminOverviewPage> createState() => _AdminOverviewPageState();
}

class _AdminOverviewPageState extends State<AdminOverviewPage> {
  Map<String, dynamic>? _dashboard;
  List<dynamic> _withdrawals = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.api.getAdminDashboard(),
        widget.api.getAdminWithdrawals(),
      ]);
      if (mounted) {
        setState(() {
          _dashboard = results[0];
          _withdrawals = (results[1]['withdrawals'] as List<dynamic>?) ?? [];
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stats = (_dashboard?['stats'] as Map?)?.cast<String, dynamic>() ?? {};
    final deposits = (_dashboard?['deposits'] as List<dynamic>?) ?? [];
    final latestWithdrawals = _withdrawals.take(4).toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const _Eyebrow('PANEL ADMIN'),
          const SizedBox(height: 5),
          Text('Dashboard / Ringkasan', style: _pageTitle(context)),
          const SizedBox(height: 15),
          if (_error != null) _InlineError(message: _error!),
          if (_loading && _dashboard == null) const _LoadingCard(),
          GridView.count(
            crossAxisCount: 2,
            childAspectRatio: 1.48,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            children: [
              _AdminStat(
                icon: Icons.recycling_outlined,
                label: 'Sampah terkumpul',
                value:
                    '${formatNumber(stats['total_weight_kg'], decimals: 2)} kg',
              ),
              _AdminStat(
                icon: Icons.payments_outlined,
                label: 'Saldo nasabah',
                value: formatMoney(stats['total_customer_balance']),
              ),
              _AdminStat(
                icon: Icons.pending_actions_outlined,
                label: 'Penarikan pending',
                value: formatNumber(stats['pending_withdrawals']),
              ),
              _AdminStat(
                icon: Icons.people_outline,
                label: 'Pengguna aktif',
                value: formatNumber(stats['active_users']),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _SectionTitle(
            title: 'Setoran terbaru',
            subtitle: 'Transaksi yang perlu ditinjau',
          ),
          const SizedBox(height: 9),
          if (deposits.isEmpty)
            const _EmptyCard(message: 'Belum ada data setoran.')
          else
            for (final item in deposits.take(5))
              _DepositTile(
                item: Map<String, dynamic>.from(item as Map),
                onRefresh: _load,
                api: widget.api,
              ),
          const SizedBox(height: 16),
          const _SectionTitle(
            title: 'Penarikan terbaru',
            subtitle: 'Permintaan masyarakat',
          ),
          const SizedBox(height: 9),
          if (latestWithdrawals.isEmpty)
            const _EmptyCard(message: 'Belum ada permintaan penarikan.')
          else
            for (final item in latestWithdrawals)
              _WithdrawalTile(item: Map<String, dynamic>.from(item as Map)),
        ],
      ),
    );
  }
}

class AdminDepositsPage extends StatefulWidget {
  const AdminDepositsPage({required this.api, super.key});

  final SampahKuApi api;

  @override
  State<AdminDepositsPage> createState() => _AdminDepositsPageState();
}

class _AdminDepositsPageState extends State<AdminDepositsPage> {
  List<dynamic> _deposits = [];
  List<dynamic> _collectionPoints = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.api.getAdminDashboard(),
        widget.api.getAdminCollectionPoints(),
      ]);
      if (mounted) {
        setState(() {
          _deposits = (results[0]['deposits'] as List<dynamic>?) ?? [];
          _collectionPoints =
              (results[1]['collection_points'] as List<dynamic>?) ?? [];
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _editCollectionPoint([Map<String, dynamic>? point]) async {
    final name = TextEditingController(text: point?['name']?.toString() ?? '');
    final address = TextEditingController(
      text: point?['address']?.toString() ?? '',
    );
    final latitude = TextEditingController(
      text: point?['latitude']?.toString() ?? '',
    );
    final longitude = TextEditingController(
      text: point?['longitude']?.toString() ?? '',
    );
    final formKey = GlobalKey<FormState>();
    var active = point == null ||
        point['is_active'] == true ||
        point['is_active'] == 1 ||
        point['is_active'] == '1';

    try {
      final values = await showDialog<Map<String, Object?>>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(
              point == null ? 'Tambah titik antar' : 'Edit titik antar',
            ),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: name,
                      maxLength: 120,
                      decoration:
                          const InputDecoration(labelText: 'Nama lokasi'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Nama lokasi wajib diisi.'
                              : null,
                    ),
                    TextFormField(
                      controller: address,
                      maxLength: 1000,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Alamat'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Alamat wajib diisi.'
                              : null,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: latitude,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Latitude',
                            ),
                            validator: (value) =>
                                double.tryParse(value ?? '') == null
                                    ? 'Koordinat tidak valid.'
                                    : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: longitude,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Longitude',
                            ),
                            validator: (value) =>
                                double.tryParse(value ?? '') == null
                                    ? 'Koordinat tidak valid.'
                                    : null,
                          ),
                        ),
                      ],
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: active,
                      title: const Text('Titik aktif untuk dipilih warga'),
                      onChanged: (value) =>
                          setDialogState(() => active = value ?? false),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () {
                  if (formKey.currentState?.validate() != true) return;
                  Navigator.pop(context, {
                    'name': name.text.trim(),
                    'address': address.text.trim(),
                    'latitude': latitude.text.trim(),
                    'longitude': longitude.text.trim(),
                    'is_active': active,
                  });
                },
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      );
      if (values == null) return;
      await widget.api.saveAdminCollectionPoint(
        id: (point?['id'] as num?)?.toInt(),
        name: values['name']! as String,
        address: values['address']! as String,
        latitude: values['latitude']! as String,
        longitude: values['longitude']! as String,
        isActive: values['is_active']! as bool,
      );
      await _load();
      if (mounted) _showSnack(context, 'Titik pengumpulan berhasil disimpan.');
    } on ApiException catch (error) {
      if (mounted) _showSnack(context, error.message, isError: true);
    } finally {
      name.dispose();
      address.dispose();
      latitude.dispose();
      longitude.dispose();
    }
  }

  Future<void> _deactivateCollectionPoint(Map<String, dynamic> point) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nonaktifkan titik?'),
        content: Text(
          'Warga tidak lagi dapat memilih ${point['name']}. Riwayat yang sudah tercatat tetap tersimpan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Nonaktifkan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.deactivateCollectionPoint(
        (point['id'] as num).toInt(),
      );
      await _load();
      if (mounted) _showSnack(context, 'Titik pengumpulan dinonaktifkan.');
    } on ApiException catch (error) {
      if (mounted) _showSnack(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const _Eyebrow('PENGELOLAAN'),
          const SizedBox(height: 5),
          Text('Kelola Setor Sampah', style: _pageTitle(context)),
          const SizedBox(height: 8),
          const _Note(
            'Setujui hanya setelah jenis dan berat sampah diperiksa. '
            'Penjemputan dan kedatangan di titik antar diverifikasi sebelum berat akhir dikreditkan ke saldo.',
          ),
          const SizedBox(height: 12),
          if (_error != null) _InlineError(message: _error!),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: _SectionTitle(
                  title: 'Titik pengumpulan',
                  subtitle: 'Lokasi antar yang tersedia bagi masyarakat',
                ),
              ),
              IconButton(
                tooltip: 'Tambah lokasi',
                onPressed: () => _editCollectionPoint(),
                icon: const Icon(Icons.add_location_alt_outlined),
              ),
            ],
          ),
          if (_collectionPoints.isEmpty)
            const _EmptyCard(message: 'Belum ada titik pengumpulan.')
          else
            for (final item in _collectionPoints)
              _collectionPointCard(
                Map<String, dynamic>.from(item as Map),
              ),
          const SizedBox(height: 12),
          if (_loading && _deposits.isEmpty)
            const _LoadingCard()
          else if (_deposits.isEmpty)
            const _EmptyCard(message: 'Belum ada data setoran.')
          else
            for (final item in _deposits)
              _DepositTile(
                item: Map<String, dynamic>.from(item as Map),
                onRefresh: _load,
                api: widget.api,
              ),
        ],
      ),
    );
  }

  Widget _collectionPointCard(Map<String, dynamic> point) {
    final latitude = point['latitude']?.toString() ?? '';
    final longitude = point['longitude']?.toString() ?? '';
    final active = point['is_active'] == true ||
        point['is_active'] == 1 ||
        point['is_active'] == '1';
    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _IconBox(icon: Icons.location_on_outlined, size: 38),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      point['name']?.toString() ?? 'Titik pengumpulan',
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      point['address']?.toString() ?? '',
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              _StatusPill(status: active ? 'aktif' : 'nonaktif'),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '$latitude, $longitude',
            style: const TextStyle(color: _muted, fontSize: 11),
          ),
          Wrap(
            spacing: 4,
            children: [
              TextButton.icon(
                onPressed: () => _openGoogleMaps(
                  context,
                  '$latitude,$longitude',
                ),
                icon: const Icon(Icons.map_outlined, size: 18),
                label: const Text('Buka peta'),
              ),
              TextButton.icon(
                onPressed: () => _editCollectionPoint(point),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit'),
              ),
              if (active)
                TextButton.icon(
                  onPressed: () => _deactivateCollectionPoint(point),
                  icon: const Icon(Icons.block_outlined, size: 18),
                  label: const Text('Nonaktifkan'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DepositTile extends StatefulWidget {
  const _DepositTile({
    required this.item,
    required this.api,
    required this.onRefresh,
  });

  final Map<String, dynamic> item;
  final SampahKuApi api;
  final Future<void> Function() onRefresh;

  @override
  State<_DepositTile> createState() => _DepositTileState();
}

class _DepositTileState extends State<_DepositTile> {
  bool _busy = false;

  Future<void> _update(String status) async {
    final approve = status == 'selesai';
    final actualWeightController = TextEditingController(
      text: widget.item['weight_kg']?.toString() ?? '',
    );
    final confirmed = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          approve
              ? 'Berat akhir dan persetujuan'
              : status == 'ditolak'
                  ? 'Tolak setoran?'
                  : 'Perbarui tahap setoran?',
        ),
        content: approve
            ? TextField(
                controller: actualWeightController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Berat akhir terverifikasi',
                  suffixText: 'kg',
                ),
              )
            : Text(
                status == 'ditolak'
                    ? 'Setoran ini akan ditolak.'
                    : 'Lanjutkan setoran ke tahap ${collectionStatusLabel(status)}?',
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              approve ? actualWeightController.text.trim() : 'confirm',
            ),
            child: Text(
              approve
                  ? 'Selesaikan'
                  : status == 'ditolak'
                      ? 'Tolak'
                      : 'Lanjutkan',
            ),
          ),
        ],
      ),
    );
    actualWeightController.dispose();
    if (confirmed == null) return;
    final actualWeightKg = approve ? confirmed.replaceAll(',', '.') : null;
    if (approve) {
      final weight = double.tryParse(actualWeightKg!);
      if (weight == null || !weight.isFinite || weight <= 0) {
        _showSnack(context, 'Berat akhir harus lebih dari 0 kg.',
            isError: true);
        return;
      }
    }

    setState(() => _busy = true);
    try {
      await widget.api.updateDeposit(
        (widget.item['id'] as num).toInt(),
        status,
        actualWeightKg: actualWeightKg,
      );
      await widget.onRefresh();
      if (mounted) {
        _showSnack(
          context,
          approve
              ? 'Setoran selesai; saldo dikreditkan sesuai berat akhir.'
              : status == 'ditolak'
                  ? 'Setoran ditolak.'
                  : 'Status setoran diperbarui.',
        );
      }
    } on ApiException catch (error) {
      if (mounted) _showSnack(context, error.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.item['status']?.toString() ?? '';
    final method = widget.item['method']?.toString() ?? 'antar';
    final nextStatus = nextCollectionStatus(method, status);
    final latitude = widget.item['latitude']?.toString();
    final longitude = widget.item['longitude']?.toString();
    final address = widget.item['address']?.toString() ?? '';
    final locationName = widget.item['location_name']?.toString();
    final active = status != 'selesai' && status != 'ditolak';
    return AppCard(
      margin: const EdgeInsets.only(bottom: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _IconBox(icon: Icons.recycling_outlined),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item['transaction_code']?.toString() ?? 'Setoran',
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${widget.item['user_name'] ?? 'Masyarakat'} · ${widget.item['waste_name'] ?? 'Sampah'}',
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              _StatusPill(status: status),
            ],
          ),
          const Divider(height: 22),
          _InfoLine(
            label: 'Metode',
            value: method == 'jemput' ? 'Minta jemput' : 'Antar langsung',
          ),
          const SizedBox(height: 7),
          _InfoLine(
            label: 'Berat',
            value: '${widget.item['weight_kg'] ?? 0} kg',
          ),
          const SizedBox(height: 7),
          _InfoLine(
            label: 'Estimasi nilai',
            value: formatMoney(widget.item['total_amount']),
          ),
          if (locationName != null || address.isNotEmpty) ...[
            const SizedBox(height: 7),
            _InfoLine(
              label: 'Lokasi',
              value: locationName ?? address,
            ),
            if (locationName != null && address.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  address,
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ),
          ],
          if (widget.item['scheduled_at'] != null) ...[
            const SizedBox(height: 7),
            _InfoLine(
              label: 'Jadwal',
              value: widget.item['scheduled_at'].toString(),
            ),
          ],
          if (latitude != null && longitude != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _openGoogleMaps(
                  context,
                  '$latitude,$longitude',
                ),
                icon: const Icon(Icons.map_outlined, size: 18),
                label: const Text('Buka lokasi di Google Maps'),
              ),
            ),
          if (active) ...[
            const SizedBox(height: 13),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : () => _update('ditolak'),
                    child: const Text('Tolak'),
                  ),
                ),
                if (nextStatus != null) ...[
                  const SizedBox(width: 9),
                  Expanded(
                    child: FilledButton(
                      onPressed: _busy ? null : () => _update(nextStatus),
                      style: FilledButton.styleFrom(backgroundColor: _green),
                      child: _busy
                          ? const SizedBox.square(
                              dimension: 17,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              nextStatus == 'selesai'
                                  ? 'Selesaikan & kreditkan'
                                  : collectionActionLabel(
                                      method,
                                      nextStatus,
                                    ),
                            ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class AdminWithdrawalsPage extends StatefulWidget {
  const AdminWithdrawalsPage({required this.api, super.key});

  final SampahKuApi api;

  @override
  State<AdminWithdrawalsPage> createState() => _AdminWithdrawalsPageState();
}

class _AdminWithdrawalsPageState extends State<AdminWithdrawalsPage> {
  List<dynamic> _withdrawals = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.api.getAdminWithdrawals();
      if (mounted) {
        setState(
          () => _withdrawals = (data['withdrawals'] as List<dynamic>?) ?? [],
        );
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _update(Map<String, dynamic> item, String status) async {
    final success = status == 'success';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(success ? 'Konfirmasi transfer' : 'Tolak penarikan?'),
        content: Text(
          success
              ? 'Pastikan transfer ${formatMoney(item['amount'])} telah benar-benar dilakukan.'
              : 'Saldo akan dikembalikan kepada ${item['user_name'] ?? 'pengguna'}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              success ? 'Tandai berhasil' : 'Tolak & kembalikan saldo',
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.updateWithdrawal((item['id'] as num).toInt(), status);
      await _load();
      if (mounted) {
        _showSnack(
          context,
          success
              ? 'Penarikan ditandai berhasil.'
              : 'Penarikan ditolak dan saldo dikembalikan.',
        );
      }
    } on ApiException catch (error) {
      if (mounted) _showSnack(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const _Eyebrow('PANEL ADMIN'),
          const SizedBox(height: 5),
          Text('Persetujuan Penarikan', style: _pageTitle(context)),
          const SizedBox(height: 8),
          const _Note(
            'Tandai berhasil hanya setelah transfer benar-benar dilakukan. '
            'Penolakan otomatis mengembalikan saldo masyarakat.',
          ),
          const SizedBox(height: 12),
          if (_error != null) _InlineError(message: _error!),
          if (_loading && _withdrawals.isEmpty)
            const _LoadingCard()
          else if (_withdrawals.isEmpty)
            const _EmptyCard(message: 'Belum ada permintaan penarikan.')
          else
            for (final raw in _withdrawals)
              _AdminWithdrawalCard(
                item: Map<String, dynamic>.from(raw as Map),
                onUpdate: _update,
              ),
        ],
      ),
    );
  }
}

class _AdminWithdrawalCard extends StatelessWidget {
  const _AdminWithdrawalCard({required this.item, required this.onUpdate});

  final Map<String, dynamic> item;
  final Future<void> Function(Map<String, dynamic>, String) onUpdate;

  @override
  Widget build(BuildContext context) {
    final pending = item['status'] == 'pending';
    return AppCard(
      margin: const EdgeInsets.only(bottom: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _IconBox(icon: Icons.account_balance_wallet_outlined),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item['user_name']?.toString() ?? 'Masyarakat',
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _StatusPill(status: item['status']?.toString() ?? ''),
            ],
          ),
          const Divider(height: 22),
          _InfoLine(
            label: 'Tujuan',
            value:
                '${item['provider_name'] ?? '—'} · ${item['account_number'] ?? '—'}',
          ),
          const SizedBox(height: 7),
          _InfoLine(
            label: 'Metode',
            value: item['method_type'] == 'bank' ? 'Bank' : 'E-Wallet',
          ),
          const SizedBox(height: 7),
          _InfoLine(
            label: 'Pemilik',
            value: item['account_name']?.toString() ?? '—',
          ),
          const SizedBox(height: 7),
          _InfoLine(
            label: 'Nominal',
            value: formatMoney(item['amount']),
            bold: true,
          ),
          if (pending) ...[
            const SizedBox(height: 13),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => onUpdate(item, 'rejected'),
                    child: const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: FilledButton(
                    onPressed: () => onUpdate(item, 'success'),
                    style: FilledButton.styleFrom(backgroundColor: _green),
                    child: const Text('Tandai berhasil'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class AdminChatPage extends StatefulWidget {
  const AdminChatPage({required this.api, super.key});

  final SampahKuApi api;

  @override
  State<AdminChatPage> createState() => _AdminChatPageState();
}

class _AdminChatPageState extends State<AdminChatPage> {
  final _text = TextEditingController();
  List<Map<String, dynamic>> _conversations = [];
  List<Map<String, dynamic>> _messages = [];
  Timer? _timer;
  int? _selectedId;
  String _selectedName = '';
  String? _error;
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadInbox();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _loadInbox());
  }

  Future<void> _loadInbox() async {
    try {
      final data = await widget.api.getMessages();
      final raw = data['conversations'];
      if (data['mode'] != 'inbox' || raw is! List) {
        throw const ApiException('Format inbox admin tidak valid.');
      }
      final conversations =
          raw.map((item) => Map<String, dynamic>.from(item as Map)).toList();
      if (!mounted) return;
      final selectedStillExists = conversations.any(
        (item) => (item['conversation_id'] as num?)?.toInt() == _selectedId,
      );
      setState(() {
        _conversations = conversations;
        if (!selectedStillExists) {
          _selectedId = conversations.isEmpty
              ? null
              : (conversations.first['conversation_id'] as num).toInt();
          _selectedName = conversations.isEmpty
              ? ''
              : conversations.first['user_name']?.toString() ?? '';
          _messages = [];
        }
        _loading = false;
        _error = null;
      });
      final selected = _selectedId;
      if (selected != null) await _loadThread(selected);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadThread(int id) async {
    try {
      final data = await widget.api.getMessages(conversationId: id);
      final raw = data['messages'];
      if (raw is! List) {
        throw const ApiException('Format pesan percakapan tidak valid.');
      }
      if (mounted && _selectedId == id) {
        setState(() {
          _messages = raw
              .map((item) => Map<String, dynamic>.from(item as Map))
              .toList();
          _error = null;
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    final id = _selectedId;
    if (text.isEmpty || id == null) return;
    setState(() => _sending = true);
    try {
      await widget.api.sendMessage(text, conversationId: id);
      _text.clear();
      await _loadInbox();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _select(Map<String, dynamic> item) {
    setState(() {
      _selectedId = (item['conversation_id'] as num).toInt();
      _selectedName = item['user_name']?.toString() ?? '';
      _messages = [];
      _error = null;
    });
    _loadThread(_selectedId!);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadInbox,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: [
                const _Eyebrow('PANEL ADMIN'),
                const SizedBox(height: 5),
                Text('Pesan / Chat Masuk', style: _pageTitle(context)),
                const SizedBox(height: 12),
                if (_error != null) _InlineError(message: _error!),
                if (_loading && _conversations.isEmpty)
                  const _LoadingCard()
                else if (_conversations.isEmpty)
                  const _EmptyCard(message: 'Belum ada pesan masuk.')
                else ...[
                  const _SectionTitle(
                    title: 'Percakapan',
                    subtitle: 'Pilih masyarakat untuk membaca dan membalas',
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 80,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _conversations.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final item = _conversations[index];
                        final id = (item['conversation_id'] as num).toInt();
                        final selected = id == _selectedId;
                        final unread =
                            (item['unread_count'] as num?)?.toInt() ?? 0;
                        return InkWell(
                          onTap: () => _select(item),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 190,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: selected ? _mint : Colors.white,
                              border: Border.all(
                                color: selected ? _green : _line,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item['user_name']?.toString() ??
                                            'Warga',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: _ink,
                                        ),
                                      ),
                                    ),
                                    if (unread > 0)
                                      CircleAvatar(
                                        radius: 11,
                                        backgroundColor: _green,
                                        child: Text(
                                          '$unread',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item['last_message']?.toString() ??
                                      'Belum ada pesan',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ChatHeader(
                    title: _selectedName.isEmpty ? 'Percakapan' : _selectedName,
                  ),
                  const SizedBox(height: 8),
                  if (_messages.isEmpty)
                    const _EmptyCard(
                      message: 'Belum ada pesan pada percakapan ini.',
                    )
                  else
                    for (final message in _messages)
                      _MessageBubble(
                        message: message,
                        mine: (message['receiver_id'] as num?)?.toInt() ==
                            _selectedId,
                      ),
                ],
              ],
            ),
          ),
        ),
        if (_selectedId != null)
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: _line)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      maxLength: 4000,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Tulis balasan...',
                        counterText: '',
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    style: IconButton.styleFrom(backgroundColor: _green),
                    icon: _sending
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send, color: Colors.white),
                    tooltip: 'Kirim balasan',
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({required this.api, super.key});

  final SampahKuApi api;

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  List<dynamic> _users = [];
  bool _loading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.api.getAdminDashboard();
      if (mounted) {
        setState(() => _users = (data['users'] as List<dynamic>?) ?? []);
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final users = _users.where((raw) {
      final user = Map<String, dynamic>.from(raw as Map);
      final text =
          '${user['name'] ?? ''} ${user['email'] ?? ''} ${user['phone'] ?? ''}'
              .toLowerCase();
      return text.contains(_query.toLowerCase());
    }).toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const _Eyebrow('PANEL ADMIN'),
          const SizedBox(height: 5),
          Text('Data Pengguna', style: _pageTitle(context)),
          const SizedBox(height: 13),
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Cari nama, email, atau telepon',
            ),
          ),
          const SizedBox(height: 12),
          if (_error != null) _InlineError(message: _error!),
          if (_loading && _users.isEmpty)
            const _LoadingCard()
          else if (users.isEmpty)
            const _EmptyCard(message: 'Tidak ada pengguna yang cocok.')
          else
            for (final raw in users)
              _UserTile(item: Map<String, dynamic>.from(raw as Map)),
        ],
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          const _IconBox(icon: Icons.person_outline),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['name']?.toString() ?? 'Pengguna',
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  item['email']?.toString() ?? '—',
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
                if (item['phone'] != null)
                  Text(
                    item['phone'].toString(),
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
              ],
            ),
          ),
          Text(
            '#${item['id'] ?? '—'}',
            style: const TextStyle(color: _muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _WithdrawalTile extends StatelessWidget {
  const _WithdrawalTile({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final status = item['status']?.toString() ?? '';
    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _IconBox(icon: Icons.payments_outlined),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item['provider_name'] ?? 'Penarikan'} · ${formatMoney(item['amount'])}',
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item['method_type'] == 'bank' ? 'Bank' : 'E-Wallet'} · ${item['account_number'] ?? '—'}',
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
                if (item['user_name'] != null)
                  Text(
                    item['user_name'].toString(),
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
                const SizedBox(height: 6),
                _StatusPill(status: status),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.mine});

  final Map<String, dynamic> message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .82,
        ),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? _mint : Colors.white,
          border: Border.all(color: mine ? const Color(0xFFD6E9D8) : _line),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment:
              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              message['message']?.toString() ?? '',
              style: const TextStyle(color: _ink, height: 1.45),
            ),
            const SizedBox(height: 5),
            Text(
              message['created_at']?.toString() ?? '',
              style: const TextStyle(color: _muted, fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatHeader extends StatelessWidget {
  const _ChatHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Row(
          children: [
            const _IconBox(icon: Icons.support_agent),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Text(
                    'Percakapan pribadi · diperbarui otomatis',
                    style: TextStyle(color: _muted, fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(Icons.circle, size: 9, color: _green),
          ],
        ),
      );
}

class _AdminStat extends StatelessWidget {
  const _AdminStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
                ),
                Icon(icon, size: 18, color: _green),
              ],
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.error,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? error;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
                ),
                _IconBox(icon: icon, size: 30),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (error != null)
              const Text(
                'Data tidak tersedia',
                style: TextStyle(color: _muted, fontSize: 10),
              ),
          ],
        ),
      );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: onTap,
        child: Row(
          children: [
            _IconBox(icon: icon, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: _muted),
          ],
        ),
      );
}

class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.margin,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(17),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08234B30),
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
    return Container(
      margin: margin,
      child: onTap == null
          ? card
          : Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(17),
                child: card,
              ),
            ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 36 : 44,
            height: compact ? 36 : 44,
            decoration: BoxDecoration(
              color: _green,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              Icons.recycling,
              color: Colors.white,
              size: compact ? 22 : 27,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SampahKu',
                style: TextStyle(
                  color: _ink,
                  fontWeight: FontWeight.w800,
                  fontSize: compact ? 17 : 20,
                ),
              ),
              if (!compact)
                const Text(
                  'Bank Sampah Digital',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
            ],
          ),
        ],
      );
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          color: _green,
          fontWeight: FontWeight.w800,
          fontSize: 10,
          letterSpacing: 1.2,
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      subtitle!,
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      );
}

class _IconBox extends StatelessWidget {
  const _IconBox({required this.icon, this.size = 38});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: _mint,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: _greenDark, size: size * .5),
      );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final waiting = status == 'pending' || status == 'menunggu';
    final rejected = status == 'rejected' || status == 'ditolak';
    final inactive = status == 'nonaktif';
    final inProgress = [
      'dijadwalkan',
      'dalam_perjalanan',
      'tiba_di_lokasi',
      'diterima',
    ].contains(status);
    final textColor = waiting
        ? const Color(0xFF98651C)
        : rejected
            ? const Color(0xFFA74336)
            : inactive
                ? _muted
                : _green;
    final background = waiting
        ? const Color(0xFFFFF2DC)
        : rejected
            ? const Color(0xFFFDE8E5)
            : inactive
                ? _line
                : _mint;
    final label = switch (status) {
      'pending' => 'Pending',
      'success' => 'Berhasil',
      'rejected' || 'ditolak' => 'Ditolak',
      'menunggu' => 'Menunggu',
      'diterima' => 'Diterima',
      'dijadwalkan' => 'Dijadwalkan',
      'dalam_perjalanan' => 'Dalam penjemputan',
      'tiba_di_lokasi' => 'Lokasi terkonfirmasi',
      'selesai' => 'Selesai',
      'aktif' => 'Aktif',
      'nonaktif' => 'Nonaktif',
      _ => status,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: inProgress ? _greenDark : textColor,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: _ink,
                fontSize: 12,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ],
      );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF5DF),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Color(0xFF7E5A1B),
            fontSize: 11,
            height: 1.5,
          ),
        ),
      );
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .13),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            letterSpacing: .7,
            fontSize: 9,
          ),
        ),
      );
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFDE8E5),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          message,
          style: const TextStyle(
            color: Color(0xFFA74336),
            fontSize: 12,
            height: 1.45,
          ),
        ),
      );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          ),
        ),
      );
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) => const AppCard(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: CircularProgressIndicator(),
          ),
        ),
      );
}

TextStyle? _pageTitle(BuildContext context) => Theme.of(context)
    .textTheme
    .headlineSmall
    ?.copyWith(color: _ink, fontWeight: FontWeight.w800);

String collectionStatusLabel(String status) => switch (status) {
      'menunggu' => 'Menunggu konfirmasi',
      'diterima' => 'Diterima',
      'dijadwalkan' => 'Jadwal dikonfirmasi',
      'dalam_perjalanan' => 'Petugas menuju lokasi',
      'tiba_di_lokasi' => 'Lokasi terkonfirmasi',
      'selesai' => 'Selesai · saldo masuk',
      'ditolak' => 'Ditolak',
      _ => status,
    };

String? nextCollectionStatus(String method, String status) {
  if (status == 'diterima') return 'selesai';
  if (method == 'jemput') {
    return switch (status) {
      'menunggu' => 'dijadwalkan',
      'dijadwalkan' => 'dalam_perjalanan',
      'dalam_perjalanan' => 'tiba_di_lokasi',
      'tiba_di_lokasi' => 'selesai',
      _ => null,
    };
  }
  return switch (status) {
    'menunggu' => 'tiba_di_lokasi',
    'tiba_di_lokasi' => 'selesai',
    _ => null,
  };
}

String collectionActionLabel(String method, String status) =>
    switch ((method, status)) {
      ('jemput', 'dijadwalkan') => 'Jadwalkan jemput',
      ('jemput', 'dalam_perjalanan') => 'Petugas berangkat',
      ('jemput', 'tiba_di_lokasi') => 'Konfirmasi dijemput',
      ('antar', 'tiba_di_lokasi') => 'Konfirmasi kedatangan',
      _ => collectionStatusLabel(status),
    };

Future<void> _openGoogleMaps(BuildContext context, String query) async {
  final uri = Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': query,
  });
  final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!opened && context.mounted) {
    _showSnack(context, 'Google Maps tidak dapat dibuka.', isError: true);
  }
}

String formatMoney(Object? value) {
  final parsed = value is num ? value : (num.tryParse('$value') ?? 0);
  final amount = parsed.isFinite ? parsed.round() : 0;
  final digits = amount.abs().toString();
  final grouped = digits.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'Rp ${amount < 0 ? '-' : ''}$grouped';
}

String formatNumber(Object? value, {int decimals = 0}) {
  final number =
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
  return number.toStringAsFixed(decimals).replaceAll('.', ',');
}

String _initial(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? 'S' : trimmed.substring(0, 1).toUpperCase();
}

void _showSnack(BuildContext context, String message, {bool isError = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFFA74336) : _greenDark,
      ),
    );
}
