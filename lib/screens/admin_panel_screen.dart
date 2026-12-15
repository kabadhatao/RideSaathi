import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/ride_model.dart';
import '../state/app_state.dart';
import '../utils/app_feedback.dart';

/// Obsidian Admin Command Center — forced dark Gen-Z surface.
class _A {
  static const bg = Color(0xFF0B1120);
  static const surface = Color(0xFF1E293B);
  static const border = Color(0xFF334155);
  static const lime = Color(0xFFC6F432);
  static const text = Color(0xFFF8FAFC);
  static const muted = Color(0xFF94A3B8);
  static const danger = Color(0xFFEF4444);
}

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen>
    with SingleTickerProviderStateMixin {
  static final ThemeData _adminTheme = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: _A.bg,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    colorScheme: const ColorScheme.dark(
      primary: _A.lime,
      onPrimary: _A.bg,
      surface: _A.surface,
      onSurface: _A.text,
    ),
  );

  static const _tabLabels = [
    'Overview',
    'Rides & Requests',
    'KYC & Users',
    'Wallet & Promos',
    'Safety & Broadcast',
  ];

  int _selectedTabIndex = 0;
  bool _treeReady = false;
  late final AnimationController _pulse;
  late final TextEditingController _broadcastMsg;
  late final TextEditingController _communityLabel;
  late final TextEditingController _communitySubtitle;

  @override
  void initState() {
    super.initState();
    _broadcastMsg = TextEditingController();
    _communityLabel = TextEditingController();
    _communitySubtitle = TextEditingController();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    // Defer AppState Consumer until the route is in the tree — attaching
    // Provider dependents during the push frame caused a red ErrorWidget flash.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<AppState>();
      if (_broadcastMsg.text.isEmpty) {
        _broadcastMsg.text = state.broadcastMessage;
      }
      setState(() => _treeReady = true);
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    _broadcastMsg.dispose();
    _communityLabel.dispose();
    _communitySubtitle.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (_selectedTabIndex == index) return;
    setState(() => _selectedTabIndex = index);
  }

  /// Run AppState mutations after the current frame so InheritedWidget
  /// dependents are not notified mid-gesture (red-screen ancestor assert).
  void _adminAct(VoidCallback action, [String? snack]) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      action();
      if (snack != null) showAppSnack(context, snack);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Single top-level listener. Never watch AppState inside nested helpers.
    // Local ScaffoldMessenger keeps snacks off the root MaterialApp messenger.
    return Theme(
      data: _adminTheme,
      child: ScaffoldMessenger(
        child: Scaffold(
          backgroundColor: _A.bg,
          body: SafeArea(
            child: !_treeReady
                ? const Center(
                    child: SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: _A.lime,
                      ),
                    ),
                  )
                : Consumer<AppState>(
                    builder: (context, appState, _) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHeader(context, appState),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                            child: _buildKpiGrid(appState),
                          ),
                          const SizedBox(height: 14),
                          _buildTabPills(),
                          const SizedBox(height: 8),
                          Expanded(
                            child: IndexedStack(
                              index: _selectedTabIndex,
                              children: [
                                KeyedSubtree(
                                  key: const ValueKey('admin_tab_0'),
                                  child: _buildOverviewTab(appState),
                                ),
                                KeyedSubtree(
                                  key: const ValueKey('admin_tab_1'),
                                  child: _RidesRequestsBody(appState: appState),
                                ),
                                KeyedSubtree(
                                  key: const ValueKey('admin_tab_2'),
                                  child: _buildKycTab(appState),
                                ),
                                KeyedSubtree(
                                  key: const ValueKey('admin_tab_3'),
                                  child: _buildWalletTab(appState),
                                ),
                                KeyedSubtree(
                                  key: const ValueKey('admin_tab_4'),
                                  child: _buildSafetyTab(appState),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, AppState appState) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded, color: _A.text),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'RideSaathi Admin',
                  style: TextStyle(
                    color: _A.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                FadeTransition(
                  opacity: Tween(begin: 0.45, end: 1.0).animate(_pulse),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _A.lime.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                      border:
                          Border.all(color: _A.lime.withValues(alpha: 0.5)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, size: 8, color: _A.lime),
                        SizedBox(width: 6),
                        Text(
                          'SYSTEM LIVE',
                          style: TextStyle(
                            color: _A.lime,
                            fontWeight: FontWeight.w900,
                            fontSize: 10,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'PIN / Settings',
            onPressed: () => _showAdminSettings(context, appState),
            style: IconButton.styleFrom(
              backgroundColor: _A.surface,
              side: const BorderSide(color: _A.border),
            ),
            icon: const Icon(Icons.settings_rounded, color: _A.lime),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(AppState appState) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.4,
      children: [
        _KpiCard(
          label: 'Active Rides',
          value: '${appState.adminActiveRideCount.clamp(0, 9999)}',
          subtitle:
              'Car ${appState.adminActiveCarRides.clamp(0, 9999)} · Bike ${appState.adminActiveBikeRides.clamp(0, 9999)}',
          icon: Icons.directions_car_filled_rounded,
        ),
        _KpiCard(
          label: 'Open Requests',
          value: '${appState.adminOpenRequestCount.clamp(0, 9999)}',
          subtitle: 'Waiting for drivers',
          icon: Icons.hail_rounded,
        ),
        _KpiCard(
          label: 'Pending KYC',
          value: '${appState.adminPendingKycCount.clamp(0, 4)}',
          subtitle: 'of 4 checks open',
          icon: Icons.verified_user_outlined,
        ),
        _KpiCard(
          label: 'Wallet & Escrows',
          value: '₹${appState.walletBalanceInr.clamp(0, 999999)}',
          subtitle: '${appState.walletPoints.clamp(0, 999999)} pts',
          icon: Icons.account_balance_wallet_rounded,
        ),
      ],
    );
  }

  Widget _buildTabPills() {
    return SizedBox(
      height: 44,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            for (var i = 0; i < _tabLabels.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Material(
                color: _selectedTabIndex == i ? _A.lime : _A.surface,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => _selectTab(i),
                  borderRadius: BorderRadius.circular(12),
                  splashFactory: NoSplash.splashFactory,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _selectedTabIndex == i ? _A.lime : _A.border,
                      ),
                    ),
                    child: Text(
                      _tabLabels[i],
                      style: TextStyle(
                        color: _selectedTabIndex == i ? _A.bg : _A.muted,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab(AppState appState) {
    final openTickets =
        appState.adminTickets.where((t) => !t.resolved).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      physics: const BouncingScrollPhysics(),
      children: [
        _SectionCard(
          title: 'Pulse',
          child: Text(
            'Published rides ${appState.rides.length} · '
            'Requests ${appState.rideRequests.length} · '
            'Open tickets $openTickets · '
            'Trust ${appState.trustScore}/100',
            style: const TextStyle(color: _A.muted, height: 1.45),
          ),
        ),
        const SizedBox(height: 10),
        _SectionCard(
          title: 'Broadcast',
          child: Text(
            appState.isBroadcastEnabled &&
                    appState.broadcastMessage.trim().isNotEmpty
                ? 'ON · ${appState.broadcastMessage}'
                : 'OFF · no live announcement',
            style: TextStyle(
              color: appState.isBroadcastEnabled ? _A.lime : _A.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 10),
        _SectionCard(
          title: 'Quick actions',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _LimeChip(
                label: '+₹100 wallet',
                onTap: () => _adminAct(
                  () => appState.addWalletMoney(100, via: 'Admin bonus'),
                  'Credited ₹100',
                ),
              ),
              _LimeChip(
                label: 'Toggle broadcast',
                onTap: () {
                  final turningOn = !appState.isBroadcastEnabled;
                  _adminAct(
                    () => appState.setBroadcast(
                      enabled: turningOn,
                      message: appState.broadcastMessage,
                    ),
                    turningOn
                        ? 'Broadcast live on Explore'
                        : 'Broadcast off',
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKycTab(AppState appState) {
    final items = <(String, bool, VoidCallback, VoidCallback)>[
      (
        'Govt ID (Aadhaar/DL)',
        appState.verifiedGovtId,
        () => appState.adminSetVerification(govtId: true),
        () => appState.adminSetVerification(govtId: false),
      ),
      (
        'Work/College Email',
        appState.verifiedWorkEmail,
        () => appState.adminSetVerification(workEmail: true),
        () => appState.adminSetVerification(workEmail: false),
      ),
      (
        'Phone & Selfie',
        appState.verifiedPhoneSelfie,
        () => appState.adminSetVerification(phoneSelfie: true),
        () => appState.adminSetVerification(phoneSelfie: false),
      ),
      (
        'RC Verified',
        appState.verifiedRc,
        () => appState.adminSetVerification(rc: true),
        () => appState.adminSetVerification(rc: false),
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      physics: const BouncingScrollPhysics(),
      children: [
        _SectionCard(
          title: appState.userName,
          trailing: _Pill(
            text: 'Trust ${appState.trustScore}/100',
            lime: true,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                appState.userBio,
                style: const TextStyle(color: _A.muted, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Text(
                'Garage · ${appState.garageVehicles.map((v) => v.model).join(', ').ifEmpty('empty')}',
                style: const TextStyle(color: _A.muted, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final item in items) ...[
          _SectionCard(
            title: item.$1,
            trailing: _Pill(
              text: item.$2 ? 'Verified' : 'Pending',
              lime: item.$2,
            ),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _adminAct(
                      item.$3,
                      'Approved · trust updated',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _A.lime,
                      foregroundColor: _A.bg,
                      elevation: 0,
                    ),
                    child: const Text('Approve'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _adminAct(
                      item.$4,
                      'Reset · trust updated',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _A.danger,
                      side: const BorderSide(color: _A.danger),
                    ),
                    child: const Text('Reject / Reset'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        _SectionCard(
          title: 'Verified Communities',
          child: Column(
            children: [
              for (final c in appState.communityPools)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    c.label,
                    style: const TextStyle(
                      color: _A.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    c.subtitle,
                    style: const TextStyle(color: _A.muted, fontSize: 12),
                  ),
                  trailing: IconButton(
                    onPressed: () => _adminAct(
                      () => appState.removeOfficialCommunity(c.id),
                      'Community removed',
                    ),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: _A.danger,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              _DarkField(
                controller: _communityLabel,
                label: 'New community name',
              ),
              const SizedBox(height: 8),
              _DarkField(
                controller: _communitySubtitle,
                label: 'Subtitle (optional)',
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (_communityLabel.text.trim().isEmpty) {
                      showAppSnack(context, 'Enter a community name');
                      return;
                    }
                    final label = _communityLabel.text;
                    final subtitle = _communitySubtitle.text;
                    _communityLabel.clear();
                    _communitySubtitle.clear();
                    _adminAct(
                      () => appState.addOfficialCommunity(
                        label: label,
                        subtitle: subtitle,
                      ),
                      'Community added',
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _A.lime,
                    foregroundColor: _A.bg,
                    elevation: 0,
                  ),
                  child: const Text('Add community'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWalletTab(AppState appState) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      physics: const BouncingScrollPhysics(),
      children: [
        _SectionCard(
          title: 'Referral',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Code ${appState.referralCode} · Reward ₹${appState.referralRewardInr}',
                style: const TextStyle(
                  color: _A.lime,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Edit in Admin Settings (gear button).',
                style: TextStyle(color: _A.muted, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _SectionCard(
          title: 'Credit Bonus to Wallet',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final amt in [100, 250, 500])
                _LimeChip(
                  label: '+₹$amt',
                  onTap: () => _adminAct(
                    () => appState.addWalletMoney(amt, via: 'Admin bonus'),
                    'Credited ₹$amt + points',
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _SectionCard(
          title: 'Fuel vouchers',
          child: appState.fuelVouchers.isEmpty
              ? const Text(
                  'No redeemed vouchers yet.',
                  style: TextStyle(color: _A.muted),
                )
              : Column(
                  children: [
                    for (final v in appState.fuelVouchers)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${v.brand} · ${v.code}',
                          style: const TextStyle(
                            color: _A.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '₹${v.valueInr} · ${v.fulfilled ? 'Fulfilled' : 'Pending'}',
                          style:
                              const TextStyle(color: _A.muted, fontSize: 12),
                        ),
                        trailing: v.fulfilled
                            ? const Icon(Icons.check_circle, color: _A.lime)
                            : TextButton(
                                onPressed: () => _adminAct(
                                  () =>
                                      appState.markFuelVoucherFulfilled(v.id),
                                  'Marked fulfilled',
                                ),
                                child: const Text('Mark Fulfilled'),
                              ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildSafetyTab(AppState appState) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      physics: const BouncingScrollPhysics(),
      children: [
        _SectionCard(
          title: 'SOS & Support Desk',
          child: Column(
            children: [
              if (appState.sosContacts.isEmpty)
                const Text(
                  'No SOS contacts saved.',
                  style: TextStyle(color: _A.muted),
                ),
              for (final c in appState.sosContacts)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.contact_emergency_rounded,
                    color: _A.lime,
                  ),
                  title: Text(
                    c.name,
                    style: const TextStyle(
                      color: _A.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    c.phone,
                    style: const TextStyle(color: _A.muted, fontSize: 12),
                  ),
                ),
              const Divider(color: _A.border),
              if (appState.adminTickets.isEmpty)
                const Text(
                  'No support tickets.',
                  style: TextStyle(color: _A.muted),
                ),
              for (final t in appState.adminTickets)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    t.title,
                    style: const TextStyle(
                      color: _A.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${t.kind.toUpperCase()} · ${t.body}',
                    style: const TextStyle(color: _A.muted, fontSize: 12),
                  ),
                  trailing: t.resolved
                      ? const Icon(Icons.check_circle, color: _A.lime)
                      : TextButton(
                          onPressed: () => _adminAct(
                            () => appState.markAdminTicketResolved(t.id),
                            'Ticket resolved',
                          ),
                          child: const Text('Mark Resolved'),
                        ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _SectionCard(
          title: 'Broadcast Announcement',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DarkField(
                controller: _broadcastMsg,
                label: 'Live notice for Explore',
              ),
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Show on Explore',
                  style: TextStyle(
                    color: _A.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  appState.isBroadcastEnabled
                      ? 'Banner is LIVE'
                      : 'Banner hidden',
                  style: const TextStyle(color: _A.muted, fontSize: 12),
                ),
                value: appState.isBroadcastEnabled,
                activeThumbColor: _A.bg,
                activeTrackColor: _A.lime,
                onChanged: (v) {
                  final msg = _broadcastMsg.text;
                  if (v && msg.trim().isEmpty) {
                    _broadcastMsg.text = AppState.defaultBroadcastMessage;
                  }
                  _adminAct(
                    () => appState.setBroadcast(enabled: v, message: msg),
                    v ? 'Broadcast ON' : 'Broadcast OFF',
                  );
                },
              ),
              ElevatedButton(
                onPressed: () {
                  final msg = _broadcastMsg.text;
                  if (msg.trim().isEmpty) {
                    _broadcastMsg.text = AppState.defaultBroadcastMessage;
                  }
                  _adminAct(
                    () => appState.setBroadcast(enabled: true, message: msg),
                    'Announcement published',
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _A.lime,
                  foregroundColor: _A.bg,
                  elevation: 0,
                ),
                child: const Text('Publish & Turn ON'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showAdminSettings(
    BuildContext context,
    AppState appState,
  ) async {
    final pin = TextEditingController(text: appState.adminPin);
    final code = TextEditingController(text: appState.referralCode);
    final reward = TextEditingController(
      text: appState.referralRewardInr.toString(),
    );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottom = MediaQuery.viewInsetsOf(ctx).bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            decoration: BoxDecoration(
              color: _A.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _A.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _A.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Admin Settings',
                  style: TextStyle(
                    color: _A.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 14),
                _DarkField(controller: pin, label: 'Admin PIN', obscure: true),
                const SizedBox(height: 10),
                _DarkField(controller: code, label: 'Referral code'),
                const SizedBox(height: 10),
                _DarkField(
                  controller: reward,
                  label: 'Referral reward (₹)',
                  keyboard: TextInputType.number,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    // Capture values, close sheet first, then mutate —
                    // notifyListeners while the modal is still mounted
                    // caused the InheritedElement red screen.
                    final pinText = pin.text;
                    final codeText = code.text;
                    final rewardVal =
                        int.tryParse(reward.text.trim()) ?? 100;
                    Navigator.of(ctx).pop();
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      appState.saveAdminCommandSettings(
                        pin: pinText,
                        referralCode: codeText,
                        referralRewardInr: rewardVal,
                      );
                      showAppSnack(context, 'Settings saved');
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _A.lime,
                    foregroundColor: _A.bg,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Save',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    pin.dispose();
    code.dispose();
    reward.dispose();
  }
}

/// Rides tab keeps its own filter chip state — IndexedStack keeps it alive.
class _RidesRequestsBody extends StatefulWidget {
  const _RidesRequestsBody({required this.appState});
  final AppState appState;

  @override
  State<_RidesRequestsBody> createState() => _RidesRequestsBodyState();
}

class _RidesRequestsBodyState extends State<_RidesRequestsBody> {
  String _filter = 'all'; // all | car | bike | requests

  @override
  Widget build(BuildContext context) {
    final appState = widget.appState;
    final rides = appState.rides.where((r) {
      final t = r.vehicleType.toLowerCase();
      return switch (_filter) {
        'car' => t == 'car',
        'bike' => t == 'bike',
        'requests' => false,
        _ => true,
      };
    }).toList(growable: false);

    final requests = (_filter == 'all' || _filter == 'requests')
        ? appState.rideRequests
            .where((r) => r.isActive || r.isAccepted)
            .toList(growable: false)
        : const <RideRequest>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      physics: const BouncingScrollPhysics(),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final f in const [
              ('all', 'All'),
              ('car', 'Car'),
              ('bike', 'Bike'),
              ('requests', 'Requests'),
            ])
              _FilterChip(
                label: f.$2,
                selected: _filter == f.$1,
                onTap: () {
                  if (_filter == f.$1) return;
                  setState(() => _filter = f.$1);
                },
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_filter != 'requests')
          for (final ride in rides)
            _AdminRideCard(ride: ride, appState: appState),
        if (_filter == 'all' || _filter == 'requests')
          for (final req in requests)
            _AdminRequestCard(request: req, appState: appState),
        if (rides.isEmpty && requests.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'Nothing in this filter.',
              style: TextStyle(color: _A.muted),
            ),
          ),
      ],
    );
  }
}

class _AdminRideCard extends StatelessWidget {
  const _AdminRideCard({required this.ride, required this.appState});
  final RideModel ride;
  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final boosted = appState.isRideBoosted(ride.id);
    final fmt = DateFormat('EEE, d MMM · h:mm a');
    return _SectionCard(
      title: '${ride.fromCity} → ${ride.toCity}',
      trailing: boosted
          ? const _Pill(text: 'BOOSTED', lime: true)
          : _Pill(text: ride.isBike ? 'Bike' : 'Car'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${ride.driverName} · ${ride.carModel} · ₹${ride.priceInr}',
            style: const TextStyle(color: _A.muted, fontSize: 13),
          ),
          Text(
            fmt.format(ride.departureTime),
            style: const TextStyle(color: _A.muted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _confirmRemove(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _A.danger,
                    side: const BorderSide(color: _A.danger),
                  ),
                  child: const Text('Remove / Cancel'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _safeAdminAct(
                    context,
                    () => appState.toggleRideBoost(ride.id),
                    boosted ? 'Boost removed' : 'Ride boosted',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: boosted ? _A.border : _A.lime,
                    foregroundColor: boosted ? _A.text : _A.bg,
                    elevation: 0,
                  ),
                  child: Text(boosted ? 'Unboost' : 'Verify / Boost'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRemove(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _A.surface,
        title: const Text(
          'Remove this ride?',
          style: TextStyle(color: _A.text, fontWeight: FontWeight.w900),
        ),
        content: const Text(
          'It will disappear from Explore and Your rides.',
          style: TextStyle(color: _A.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Remove',
              style: TextStyle(color: _A.danger),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    _safeAdminAct(
      context,
      () => appState.adminRemoveRide(ride.id),
      'Ride removed',
    );
  }
}

class _AdminRequestCard extends StatelessWidget {
  const _AdminRequestCard({required this.request, required this.appState});
  final RideRequest request;
  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final boosted = appState.isRequestBoosted(request.id);
    final fmt = DateFormat('EEE, d MMM');
    return _SectionCard(
      title: '${request.fromCity} → ${request.toCity}',
      trailing: boosted
          ? const _Pill(text: 'BOOSTED', lime: true)
          : _Pill(text: request.isAccepted ? 'Accepted' : 'Request'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${fmt.format(request.date)} · ${request.timeWindowLabel}',
            style: const TextStyle(color: _A.muted, fontSize: 12),
          ),
          Text(
            '${request.seats} seat · ${request.vehiclePrefLabel}'
            '${request.maxBudget != null ? ' · Max ₹${request.maxBudget}' : ''}',
            style: const TextStyle(color: _A.muted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _safeAdminAct(
                    context,
                    () => appState.adminCancelRideRequest(request.id),
                    'Request cancelled',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _A.danger,
                    side: const BorderSide(color: _A.danger),
                  ),
                  child: const Text('Remove / Cancel'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _safeAdminAct(
                    context,
                    () => appState.toggleRequestBoost(request.id),
                    boosted ? 'Boost removed' : 'Request boosted',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: boosted ? _A.border : _A.lime,
                    foregroundColor: boosted ? _A.text : _A.bg,
                    elevation: 0,
                  ),
                  child: Text(boosted ? 'Unboost' : 'Verify / Boost'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _A.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _A.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _A.lime, size: 18),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              color: _A.text,
              fontWeight: FontWeight.w900,
              fontSize: 22,
              letterSpacing: -0.5,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: _A.text,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          Text(
            subtitle,
            style: const TextStyle(color: _A.muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _A.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _A.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: _A.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          Material(
            type: MaterialType.transparency,
            child: child,
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, this.lime = false});
  final String text;
  final bool lime;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: lime ? _A.lime.withValues(alpha: 0.18) : _A.border,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: lime ? _A.lime : _A.muted,
          fontWeight: FontWeight.w800,
          fontSize: 10,
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _A.lime : _A.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        splashFactory: NoSplash.splashFactory,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: selected ? _A.lime : _A.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? _A.bg : _A.muted,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}

class _LimeChip extends StatelessWidget {
  const _LimeChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _A.lime,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        splashFactory: NoSplash.splashFactory,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(
            label,
            style: const TextStyle(
              color: _A.bg,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}

class _DarkField extends StatelessWidget {
  const _DarkField({
    required this.controller,
    required this.label,
    this.obscure = false,
    this.keyboard,
  });

  final TextEditingController controller;
  final String label;
  final bool obscure;
  final TextInputType? keyboard;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboard,
      style: const TextStyle(color: _A.text, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: _A.muted),
        filled: true,
        fillColor: _A.bg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _A.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _A.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _A.lime, width: 1.4),
        ),
      ),
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => trim().isEmpty ? fallback : this;
}

/// Shared deferred mutate for admin cards outside [_AdminPanelScreenState].
void _safeAdminAct(
  BuildContext context,
  VoidCallback action, [
  String? snack,
]) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;
    action();
    if (snack != null) showAppSnack(context, snack);
  });
}

/// PIN gate used from Profile → Admin Command Center.
Future<void> showAdminPinGate(BuildContext context) async {
  final pin = TextEditingController();
  String? error;
  // Root navigator so sheet pop + Admin push don't fight Shell/Profile
  // InheritedElements mid-frame (that flash was the red ErrorWidget).
  final nav = Navigator.of(context, rootNavigator: true);

  final ok = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (sheetContext, setModal) {
          final bottom = MediaQuery.viewInsetsOf(sheetContext).bottom;
          return Padding(
            padding: EdgeInsets.only(bottom: bottom),
            child: Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              decoration: BoxDecoration(
                color: _A.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: _A.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: _A.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Row(
                    children: [
                      Icon(Icons.shield_moon_rounded, color: _A.lime),
                      SizedBox(width: 10),
                      Text(
                        'Admin access',
                        style: TextStyle(
                          color: _A.text,
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Enter the Admin PIN to open Command Center.',
                    style: TextStyle(color: _A.muted),
                  ),
                  const SizedBox(height: 16),
                  _DarkField(
                    controller: pin,
                    label: 'PIN',
                    obscure: true,
                    keyboard: TextInputType.number,
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      error!,
                      style: const TextStyle(
                        color: _A.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      final state =
                          Provider.of<AppState>(sheetContext, listen: false);
                      if (state.verifyAdminPin(pin.text)) {
                        Navigator.of(sheetContext).pop(true);
                      } else {
                        setModal(() => error = 'Incorrect PIN');
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _A.lime,
                      foregroundColor: _A.bg,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Unlock',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );

  pin.dispose();
  if (ok != true) return;

  // Let the PIN sheet + keyboard fully dispose before mounting Admin.
  // Pushing in the same frame as pop() triggers InheritedElement asserts
  // (red screen flash) under Profile / Shell.
  await Future<void>.delayed(const Duration(milliseconds: 80));
  if (!nav.mounted) return;
  await WidgetsBinding.instance.endOfFrame;
  if (!nav.mounted) return;
  await WidgetsBinding.instance.endOfFrame;
  if (!nav.mounted) return;

  await nav.push(
    MaterialPageRoute<void>(
      builder: (_) => const AdminPanelScreen(),
    ),
  );
}
