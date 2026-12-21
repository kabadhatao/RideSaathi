import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/ride_model.dart';
import '../services/api/api_client.dart';
import '../services/api/api_mappers.dart';
import '../services/api/ridesaathi_api.dart';
import '../theme/app_theme.dart';
import '../utils/app_feedback.dart';

/// Connect the app to the Node + PostgreSQL backend: server URL, sign in /
/// register, and a live rides preview that proves the API works end to end.
class BackendConnectionScreen extends StatefulWidget {
  const BackendConnectionScreen({super.key});

  @override
  State<BackendConnectionScreen> createState() =>
      _BackendConnectionScreenState();
}

class _BackendConnectionScreenState extends State<BackendConnectionScreen> {
  final _api = RideSaathiApi.instance;

  final _urlCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _registerMode = false;
  bool _busy = false;
  bool? _serverUp;
  String? _error;
  ApiUser? _user;
  List<RideModel> _rides = const [];

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _api.client.load();
    _urlCtrl.text = _api.client.baseUrl;
    await _checkServer();
    if (_serverUp == true) {
      try {
        _user = await _api.restoreSession();
      } on ApiException catch (e) {
        _error = e.friendly;
      }
      if (_user != null) await _loadRides();
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await job();
    } on ApiException catch (e) {
      _error = e.friendly;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkServer() async {
    try {
      _serverUp = await _api.health();
    } on ApiException catch (e) {
      // 503 from /health means server is up but DB is down.
      _serverUp = false;
      _error = e.status == 503
          ? 'Server is running but PostgreSQL is down. Run `npm run migrate`.'
          : e.friendly;
    }
    if (mounted) setState(() {});
  }

  Future<void> _saveUrl() => _run(() async {
        await _api.client.setBaseUrl(_urlCtrl.text);
        _urlCtrl.text = _api.client.baseUrl;
        await _checkServer();
        if (_serverUp == true && mounted) {
          showAppSnack(context, 'Connected to ${_api.client.baseUrl}');
        }
      });

  Future<void> _submitAuth() => _run(() async {
        final phone = _phoneCtrl.text.trim();
        final pass = _passCtrl.text;
        if (_registerMode) {
          _user = await _api.register(
            name: _nameCtrl.text.trim(),
            phone: phone,
            password: pass,
          );
        } else {
          _user = await _api.login(phone: phone, password: pass);
        }
        _passCtrl.clear();
        await _loadRides();
      });

  Future<void> _loadRides() async {
    _rides = await _api.searchRides();
    if (mounted) setState(() {});
  }

  Future<void> _logout() async {
    await _api.logout();
    if (!mounted) return;
    setState(() {
      _user = null;
      _rides = const [];
    });
  }

  InputDecoration _dec(String label, {IconData? icon}) => InputDecoration(
        labelText: label,
        prefixIcon: icon == null ? null : Icon(icon, size: 20),
        filled: true,
        fillColor: AppColors.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.border),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final up = _serverUp;
    final statusColor = up == null
        ? AppColors.muted
        : up
            ? const Color(0xFF22C55E)
            : const Color(0xFFEF4444);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(
          'Backend Connection',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: AppColors.text,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Row(
            children: [
              Icon(Icons.circle, size: 12, color: statusColor),
              const SizedBox(width: 8),
              Text(
                up == null
                    ? 'Checking server…'
                    : up
                        ? 'Server + PostgreSQL online'
                        : 'Server unreachable',
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Re-check',
                onPressed: _busy ? null : () => _run(_checkServer),
                icon: Icon(Icons.refresh_rounded, color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _urlCtrl,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: _dec('Server URL', icon: Icons.dns_rounded),
            onSubmitted: (_) => _saveUrl(),
          ),
          const SizedBox(height: 6),
          Text(
            'Emulator: http://10.0.2.2:4000 · Real phone: http://<PC-LAN-IP>:4000 '
            '(same Wi-Fi).',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonal(
              onPressed: _busy ? null : _saveUrl,
              child: const Text('Save & test'),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                _error!,
                style: const TextStyle(
                  color: Color(0xFFEF4444),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (_user == null) _authCard() else _accountCard(),
          if (_user != null) ...[
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Live rides from PostgreSQL (${_rides.length})',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _busy ? null : () => _run(_loadRides),
                  child: const Text('Refresh'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_rides.isEmpty)
              Text(
                'No upcoming rides on the server yet. Publish one via '
                'POST /api/rides (RideSaathiApi.publishRide).',
                style: TextStyle(color: AppColors.muted),
              )
            else
              for (final r in _rides.take(20)) _rideTile(r),
          ],
        ],
      ),
    );
  }

  Widget _authCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Sign in')),
              ButtonSegment(value: true, label: Text('Register')),
            ],
            selected: {_registerMode},
            onSelectionChanged: (s) => setState(() => _registerMode = s.first),
          ),
          const SizedBox(height: 14),
          if (_registerMode) ...[
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: _dec('Full name', icon: Icons.person_rounded),
            ),
            const SizedBox(height: 10),
          ],
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: _dec('Phone (10–13 digits)', icon: Icons.phone_rounded),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _passCtrl,
            obscureText: true,
            decoration: _dec('Password (min 6)', icon: Icons.lock_rounded),
            onSubmitted: (_) => _submitAuth(),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: (_busy || _serverUp != true) ? null : _submitAuth,
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_registerMode ? 'Create account' : 'Sign in'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _accountCard() {
    final u = _user!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.lime,
            child: Text(
              u.name.isEmpty ? '?' : u.name[0].toUpperCase(),
              style: TextStyle(
                color: AppColors.charcoal,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  u.name,
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '${u.phone} · ★ ${u.rating.toStringAsFixed(1)} · '
                  '${u.tripsCompleted} trips',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          TextButton(onPressed: _logout, child: const Text('Sign out')),
        ],
      ),
    );
  }

  Widget _rideTile(RideModel r) {
    final when = DateFormat('EEE d MMM · h:mm a').format(r.departureTime);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(
            r.isBike ? Icons.two_wheeler_rounded : Icons.directions_car_rounded,
            color: AppColors.muted,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${r.fromCity} → ${r.toCity}',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '$when · ${r.driverName} · ${r.seatsAvailable} seats',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            '₹${r.priceInr}',
            style: TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
