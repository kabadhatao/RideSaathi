import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_feedback.dart';
import 'wallet_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _handleAction(String action) {
    if (!mounted) return;
    final state = context.read<AppState>();
    switch (action) {
      case 'Open public profile':
        showAppSheet(
          context: context,
          title: 'Public profile',
          body:
              '${state.profileName} · Newcomer\n${state.profileBio}\n\nMembers see your rating, verified badges, and reviews before booking.',
          primaryLabel: 'Edit details',
          onPrimary: () => _handleAction('Edit personal details'),
        );
        return;
      case 'Add profile picture':
        showAppSheet(
          context: context,
          title: 'Add profile picture',
          body:
              'Upload a clear face photo. Profiles with photos get booked ~3× more often.',
          primaryLabel: 'Choose photo',
          onPrimary: () => showAppSnack(context, 'Photo picker ready (demo)'),
          secondaryLabel: 'Maybe later',
        );
        return;
      case 'Edit personal details':
        _showEditDetailsSheet();
        return;
      case 'Edit mini bio':
        _showEditBioSheet();
        return;
      case 'Edit travel preferences':
        _showTravelPreferencesSheet();
        return;
      case 'Add vehicle':
      case 'Edit vehicle':
        _showVehicleSheet(editing: state.hasVehicle);
        return;
      case 'Remove vehicle':
        showAppSheet(
          context: context,
          title: 'Remove vehicle?',
          body: 'You can add it again anytime before publishing a ride.',
          primaryLabel: 'Keep vehicle',
          secondaryLabel: 'Remove',
          onSecondary: () {
            state.clearVehicle();
            showAppSnack(context, 'Vehicle removed');
          },
        );
        return;
      case 'Verify Govt. ID':
        showAppSheet(
          context: context,
          title: 'Verify Govt. ID',
          body:
              'Upload Aadhaar / DL to unlock the Verified badge. Takes about 2 minutes.',
          primaryLabel: 'Start verification',
          onPrimary: () =>
              showAppSnack(context, 'Verification started · check Inbox'),
          secondaryLabel: 'Not now',
        );
        return;
      case 'Confirm email':
        showAppSheet(
          context: context,
          title: 'Confirm email',
          body: 'We\'ll send a code to cwt.npci@gmail.com',
          primaryLabel: 'Send code',
          onPrimary: () => showAppSnack(context, 'Code sent to email'),
        );
        return;
      case 'Confirm phone':
        showAppSheet(
          context: context,
          title: 'Confirm phone number',
          body: 'Add your mobile number for pickup OTPs and safety alerts.',
          primaryLabel: 'Add number',
          onPrimary: () => showAppSnack(context, 'OTP flow opened (demo)'),
        );
        return;
      case 'Payment methods':
      case 'Open wallet':
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const WalletScreen()),
        );
        return;
      case 'Ride receipts':
        showAppSheet(
          context: context,
          title: 'Ride receipts',
          body: state.passes.isEmpty
              ? 'No bookings yet. Receipts appear here after you travel.'
              : '${state.passes.length} receipt(s) ready · GST invoices in PDF.',
          primaryLabel: state.passes.isEmpty ? 'Find a ride' : 'Download latest',
          onPrimary: () {
            if (state.passes.isEmpty) {
              state.setShellIndex(0);
            } else {
              showAppSnack(context, 'Receipt downloaded (demo)');
            }
          },
        );
        return;
      case 'Ride alerts':
        _showAlertsSheet();
        return;
      case 'Notifications':
        showAppSheet(
          context: context,
          title: 'Notifications',
          body: 'Push, email, and SMS for bookings, chats, and ride alerts.',
          primaryLabel: 'Save preferences',
          onPrimary: () => showAppSnack(context, 'Notification prefs saved'),
        );
        return;
      case 'Women-only default':
        showAppSheet(
          context: context,
          title: 'Women-only default',
          body:
              'When enabled, Explore search prefers Women-Only rides first.',
          primaryLabel: 'Enable',
          onPrimary: () =>
              showAppSnack(context, 'Women-only preference enabled'),
          secondaryLabel: 'Keep off',
        );
        return;
      case 'Language':
        showAppSheet(
          context: context,
          title: 'Language',
          body: 'Currently English (India). Hindi coming soon.',
          primaryLabel: 'Keep English',
        );
        return;
      case 'Help centre':
        showAppSheet(
          context: context,
          title: 'Help centre',
          body:
              'FAQs for booking, cancel refunds, and safety. Chat with support anytime.',
          primaryLabel: 'Open Inbox',
          onPrimary: () => state.setShellIndex(3),
          secondaryLabel: 'Close',
        );
        return;
      case 'Privacy':
        showAppSheet(
          context: context,
          title: 'Privacy & data',
          body:
              'Manage what other members see. You can request data export or deletion anytime.',
          primaryLabel: 'Got it',
        );
        return;
      case 'About':
        showAppSheet(
          context: context,
          title: 'About RideSaathi',
          body: 'Version 1.0.0 · Gen-Z carpooling for India · Prices in ₹',
          primaryLabel: 'Explore rides',
          onPrimary: () => state.setShellIndex(0),
        );
        return;
      case 'Signed out (demo)':
        showAppSheet(
          context: context,
          title: 'Log out?',
          body: 'You can sign back in anytime. Bookings stay in Your rides.',
          primaryLabel: 'Log out',
          onPrimary: () => showAppSnack(context, 'Logged out (demo)'),
          secondaryLabel: 'Stay signed in',
        );
        return;
      case 'Close account':
        showAppSheet(
          context: context,
          title: 'Close account',
          body:
              'This permanently deletes your profile. Cancel open bookings first.',
          primaryLabel: 'Keep account',
          secondaryLabel: 'Close account',
          onSecondary: () =>
              showAppSnack(context, 'Account closure requested (demo)'),
        );
        return;
      default:
        showAppSnack(context, action);
    }
  }

  void _showEditDetailsSheet() {
    if (!mounted) return;
    final state = context.read<AppState>();
    final nameCtrl = TextEditingController(text: state.profileName);
    final bioCtrl = TextEditingController(text: state.profileBio);
    final hostContext = context;

    showModalBottomSheet<void>(
      context: hostContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottom = MediaQuery.viewInsetsOf(ctx).bottom +
            MediaQuery.paddingOf(ctx).bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(AppRadii.xxl),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Edit personal details',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Display name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: bioCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Mini bio'),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final name = nameCtrl.text.trim();
                      final bio = bioCtrl.text.trim();
                      state.updateProfile(name: name, bio: bio);
                      Navigator.of(ctx).pop();
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!hostContext.mounted) return;
                        showAppSnack(hostContext, 'Saved · $name');
                      });
                    },
                    child: const Text('Save changes'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        nameCtrl.dispose();
        bioCtrl.dispose();
      });
    });
  }

  void _showEditBioSheet() {
    if (!mounted) return;
    final state = context.read<AppState>();
    final bioCtrl = TextEditingController(text: state.profileBio);
    final hostContext = context;

    showModalBottomSheet<void>(
      context: hostContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottom = MediaQuery.viewInsetsOf(ctx).bottom +
            MediaQuery.paddingOf(ctx).bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(AppRadii.xxl),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mini bio',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Keep it short — city, vibe, travel style.',
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: bioCtrl,
                  maxLines: 4,
                  maxLength: 140,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Mumbai ↔ Pune regular · AC + chai stops',
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      state.updateProfile(bio: bioCtrl.text);
                      Navigator.of(ctx).pop();
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!hostContext.mounted) return;
                        showAppSnack(hostContext, 'Bio updated');
                      });
                    },
                    child: const Text('Save bio'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(() {
      WidgetsBinding.instance.addPostFrameCallback((_) => bioCtrl.dispose());
    });
  }

  void _showTravelPreferencesSheet() {
    if (!mounted) return;
    final state = context.read<AppState>();
    final options = const [
      'AC On',
      'Good Playlist',
      'Quiet Ride',
      'No Smoking',
      'Pet Friendly',
      'Snacks OK',
      'Charging Ports',
      'Women-Friendly',
    ];
    var selected = Set<String>.from(state.travelPreferences);
    final hostContext = context;

    showModalBottomSheet<void>(
      context: hostContext,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final bottom = MediaQuery.paddingOf(ctx).bottom;
            return Container(
              margin: const EdgeInsets.all(12),
              padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + bottom),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(AppRadii.xxl),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Travel preferences',
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Shown on your profile so co-travellers match your vibe.',
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: options.map((opt) {
                      final on = selected.contains(opt);
                      return Material(
                        color: on ? AppColors.lime : AppColors.background,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        child: InkWell(
                          onTap: () {
                            setModalState(() {
                              if (on) {
                                selected.remove(opt);
                              } else {
                                selected.add(opt);
                              }
                            });
                          },
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Text(
                              opt,
                              style: Theme.of(ctx)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        state.setTravelPreferences(selected);
                        Navigator.of(ctx).pop();
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (!hostContext.mounted) return;
                          showAppSnack(hostContext, 'Preferences saved');
                        });
                      },
                      child: const Text('Save preferences'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showVehicleSheet({required bool editing}) {
    if (!mounted) return;
    final state = context.read<AppState>();
    final modelCtrl =
        TextEditingController(text: state.vehicleModel ?? 'Hyundai Creta');
    final colorCtrl =
        TextEditingController(text: state.vehicleColor ?? 'Atlas White');
    final plateCtrl =
        TextEditingController(text: state.vehiclePlate ?? 'DL 01 AB 1234');
    final hostContext = context;

    showModalBottomSheet<void>(
      context: hostContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottom = MediaQuery.viewInsetsOf(ctx).bottom +
            MediaQuery.paddingOf(ctx).bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(AppRadii.xxl),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  editing ? 'Edit vehicle' : 'Add vehicle',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Creta, Nexon, Swift… passengers see this on your rides.',
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: modelCtrl,
                  decoration: const InputDecoration(labelText: 'Car model'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: colorCtrl,
                  decoration: const InputDecoration(labelText: 'Color'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: plateCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Plate number'),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final model = modelCtrl.text.trim();
                      final color = colorCtrl.text.trim();
                      final plate = plateCtrl.text.trim();
                      if (model.isEmpty || plate.isEmpty) {
                        showAppSnack(ctx, 'Model & plate are required');
                        return;
                      }
                      state.setVehicle(
                        model: model,
                        color: color.isEmpty ? '—' : color,
                        plate: plate,
                      );
                      Navigator.of(ctx).pop();
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!hostContext.mounted) return;
                        showAppSnack(
                          hostContext,
                          editing ? 'Vehicle updated' : 'Vehicle added',
                        );
                      });
                    },
                    child: Text(editing ? 'Save vehicle' : 'Add vehicle'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        modelCtrl.dispose();
        colorCtrl.dispose();
        plateCtrl.dispose();
      });
    });
  }

  void _showAlertsSheet() {
    if (!mounted) return;
    final appState = context.read<AppState>();
    final alerts = List.of(appState.alerts);
    final hostContext = context;

    showModalBottomSheet<void>(
      context: hostContext,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadii.xxl),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ride alerts',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 8),
              if (alerts.isEmpty)
                Text(
                  'No alerts yet. On empty search results, tap Create ride alert.',
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                )
              else
                ...alerts.map(
                  (a) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${a.fromCity} → ${a.toCity}'),
                    subtitle: Text('${a.passengers} seat(s)'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () {
                        appState.removeAlert(a.id);
                        Navigator.of(ctx).pop();
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (!hostContext.mounted) return;
                          showAppSnack(hostContext, 'Alert removed');
                        });
                      },
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!hostContext.mounted) return;
                      appState.setShellIndex(0);
                    });
                  },
                  child: const Text('Go to Explore'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.backgroundWarm,
              AppColors.background,
              Color(0xFFEEF0F6),
            ],
            stops: [0.0, 0.4, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Profile',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.7,
                              ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your vibe · your trust score',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _ProfileTabBar(controller: _tabController),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                  _AboutYouTab(onAction: _handleAction),
                  _AccountTab(onAction: _handleAction),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileTabBar extends StatelessWidget {
  const _ProfileTabBar({required this.controller});

  final TabController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadows.soft,
      ),
      child: TabBar(
        controller: controller,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(
          color: AppColors.charcoal,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        labelColor: AppColors.lime,
        unselectedLabelColor: AppColors.muted,
        labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.1,
            ),
        unselectedLabelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
        tabs: const [
          Tab(height: 40, text: 'About you'),
          Tab(height: 40, text: 'Account'),
        ],
      ),
    );
  }
}

class _AboutYouTab extends StatelessWidget {
  const _AboutYouTab({required this.onAction});

  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final passes = state.passes.length;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        120,
      ),
      children: [
        // Identity card
        GestureDetector(
          onTap: () => onAction('Open public profile'),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.charcoal,
              borderRadius: BorderRadius.circular(AppRadii.xxl),
              boxShadow: AppShadows.lift,
            ),
            child: Row(
              children: [
                Stack(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: const Color(0xFF334155),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.lime, width: 2.5),
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        size: 36,
                        color: AppColors.mutedSoft,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: AppColors.lime,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.charcoal,
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          size: 14,
                          color: AppColors.charcoal,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.profileName,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lime.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          'Newcomer',
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: AppColors.lime,
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white.withValues(alpha: 0.45),
                ),
              ],
            ),
          ),
        ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.06),
        const SizedBox(height: AppSpacing.md),

        // Completion card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: Border.all(color: AppColors.hairline),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.lime,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.charcoal,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Complete your profile',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Build trust so members vibe with you on every ride.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                      height: 1.4,
                    ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    '0 / 6',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'complete',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: AppColors.muted,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: List.generate(6, (i) {
                  return Expanded(
                    child: Container(
                      height: 7,
                      margin: EdgeInsets.only(right: i < 5 ? 5 : 0),
                      decoration: BoxDecoration(
                        color: AppColors.softGray,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => onAction('Add profile picture'),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    color: AppColors.charcoal,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Add profile picture',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: AppColors.lime,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 60.ms),
        const SizedBox(height: AppSpacing.sm),

        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => onAction('Edit personal details'),
            icon: const Icon(Icons.edit_rounded, size: 16),
            label: const Text('Edit personal details'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.charcoal,
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
          ),
        ).animate().fadeIn(delay: 90.ms),

        const SizedBox(height: AppSpacing.xl),
        const _EcoImpactCard(),
        const SizedBox(height: AppSpacing.xl),
        _AboutYouSection(onAction: onAction),
        const SizedBox(height: AppSpacing.xl),
        _VehicleSection(onAction: onAction),

        const SizedBox(height: AppSpacing.xl),
        Text(
          'Verify your profile',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          'Unlock trust badges for safer bookings',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: Border.all(color: AppColors.hairline),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            children: [
              _VerifyRow(
                icon: Icons.badge_outlined,
                label: 'Verify your Govt. ID',
                onTap: () => onAction('Verify Govt. ID'),
              ),
              const Divider(height: 1, indent: 68),
              _VerifyRow(
                icon: Icons.mail_outline_rounded,
                label: 'Confirm email cwt.npci@gmail.com',
                onTap: () => onAction('Confirm email'),
              ),
              const Divider(height: 1, indent: 68),
              _VerifyRow(
                icon: Icons.phone_iphone_rounded,
                label: 'Confirm phone number',
                onTap: () => onAction('Confirm phone'),
                isLast: true,
              ),
            ],
          ),
        ).animate().fadeIn(delay: 120.ms),

        const SizedBox(height: AppSpacing.xl),
        Text(
          'Your carpooling reliability',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: Border.all(color: AppColors.hairline),
            boxShadow: AppShadows.card,
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.lime,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: AppShadows.limeGlow,
                ),
                child: const Icon(
                  Icons.handshake_rounded,
                  color: AppColors.charcoal,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      passes == 0 ? 'No rides yet' : '$passes booking(s)',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Show up on time to level up your vibe score.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 160.ms),
      ],
    );
  }
}

class _EcoImpactCard extends StatelessWidget {
  const _EcoImpactCard();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Eco-Impact',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          'Your shared miles, saved money & CO₂',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.charcoal,
                AppColors.charcoal.withValues(alpha: 0.92),
              ],
            ),
            borderRadius: BorderRadius.circular(AppRadii.xl),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.lime.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.eco_rounded, color: AppColors.lime, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Green Karma · ${state.greenKarmaBadge}',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: AppColors.lime,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _EcoStat(
                    label: '₹ Saved',
                    value: '₹${state.ecoMoneySavedInr}',
                  ),
                  _EcoStat(
                    label: 'CO₂ Saved',
                    value: '${state.ecoCo2SavedKg.toStringAsFixed(1)} kg',
                  ),
                  _EcoStat(
                    label: 'Trees eq.',
                    value: state.ecoTreesSaved.toStringAsFixed(1),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${state.ecoTotalRides} shared rides · GreenCar impact',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Colors.white60,
                    ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 80.ms),
        const SizedBox(height: 14),
        Text(
          'My Commute Buddies',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 8),
        ...state.commuteBuddies.map(
          (b) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.lime,
                  foregroundColor: AppColors.charcoal,
                  child: Text(
                    b.initials,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b.name,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      Text(
                        '${b.company} · ${b.routeLabel} · ★ ${b.rating}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.muted,
                            ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.favorite_rounded,
                    color: AppColors.womenOnly, size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EcoStat extends StatelessWidget {
  const _EcoStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.lime,
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _AboutYouSection extends StatelessWidget {
  const _AboutYouSection({required this.onAction});

  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final prefs = state.travelPreferences.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'About you',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          'Mini bio + how you like to travel',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: Border.all(color: AppColors.hairline),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.lime.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: AppColors.charcoal,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Mini bio',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => onAction('Edit mini bio'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.charcoal,
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Edit'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                state.profileBio.isEmpty
                    ? 'Add a short bio so co-travellers know your vibe.'
                    : state.profileBio,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: state.profileBio.isEmpty
                          ? AppColors.mutedSoft
                          : AppColors.ink,
                      height: 1.45,
                      fontStyle: state.profileBio.isEmpty
                          ? FontStyle.italic
                          : FontStyle.normal,
                    ),
              ),
              const SizedBox(height: 18),
              const Divider(height: 1),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Travel preferences',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => onAction('Edit travel preferences'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.charcoal,
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Edit'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (prefs.isEmpty)
                Text(
                  'No preferences yet — tap Edit to set your vibe.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.mutedSoft,
                        fontStyle: FontStyle.italic,
                      ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: prefs
                      .map(
                        (p) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                            border: Border.all(color: AppColors.softGray),
                          ),
                          child: Text(
                            p,
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      )
                      .toList(),
                ),
            ],
          ),
        ).animate().fadeIn(delay: 100.ms),
      ],
    );
  }
}

class _VehicleSection extends StatelessWidget {
  const _VehicleSection({required this.onAction});

  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final hasVehicle = state.hasVehicle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Vehicle',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          'Needed when you publish rides as a driver',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: Border.all(color: AppColors.hairline),
            boxShadow: AppShadows.card,
          ),
          child: hasVehicle
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.charcoal,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.directions_car_filled_rounded,
                            color: AppColors.lime,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.vehicleModel ?? '',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${state.vehicleColor ?? '—'} · ${state.vehiclePlate ?? ''}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => onAction('Edit vehicle'),
                          icon: const Icon(Icons.edit_rounded, size: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => onAction('Remove vehicle'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.redAccent,
                              side: BorderSide(
                                color: Colors.redAccent.withValues(alpha: 0.35),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadii.md),
                              ),
                            ),
                            child: const Text('Remove'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () =>
                                context.read<AppState>().setShellIndex(1),
                            child: const Text('Publish ride'),
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.softGray),
                          ),
                          child: const Icon(
                            Icons.directions_car_outlined,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'No vehicle added yet',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add your Creta / Nexon / Swift so passengers trust your rides.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                            height: 1.4,
                          ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => onAction('Add vehicle'),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add vehicle'),
                      ),
                    ),
                  ],
                ),
        ).animate().fadeIn(delay: 120.ms),
      ],
    );
  }
}

class _AccountTab extends StatelessWidget {
  const _AccountTab({required this.onAction});

  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final alertCount = context.watch<AppState>().alerts.length;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        120,
      ),
      children: [
        _AccountGroup(
          title: 'Payments & wallet',
          subtitle: 'UPI-first · GST ready',
          items: [
            _AccountItem(
              icon: Icons.account_balance_wallet_rounded,
              accent: AppColors.lime,
              title: 'RideSaathi Wallet',
              subtitle:
                  '₹${context.watch<AppState>().walletBalanceInr} · ${context.watch<AppState>().walletPoints} Points',
              onTap: () => onAction('Open wallet'),
            ),
            _AccountItem(
              icon: Icons.account_balance_wallet_outlined,
              accent: AppColors.verified,
              title: 'Payment methods',
              subtitle: 'UPI · cards · net banking',
              onTap: () => onAction('Payment methods'),
            ),
            _AccountItem(
              icon: Icons.receipt_long_outlined,
              accent: AppColors.success,
              title: 'Ride receipts',
              subtitle: 'Download GST invoices',
              onTap: () => onAction('Ride receipts'),
            ),
          ],
        ).animate().fadeIn(),
        const SizedBox(height: AppSpacing.md),
        _AccountGroup(
          title: 'Ride alerts',
          subtitle: 'Never miss a seat',
          items: [
            _AccountItem(
              icon: Icons.notifications_active_outlined,
              accent: AppColors.warning,
              title: 'Manage alerts',
              subtitle: alertCount == 0
                  ? 'No alerts yet · set from search'
                  : '$alertCount active alert(s)',
              onTap: () => onAction('Ride alerts'),
            ),
          ],
        ).animate().fadeIn(delay: 40.ms),
        const SizedBox(height: AppSpacing.md),
        _AccountGroup(
          title: 'Preferences',
          subtitle: 'Make it yours',
          items: [
            _AccountItem(
              icon: Icons.notifications_none_rounded,
              accent: AppColors.verified,
              title: 'Notifications',
              subtitle: 'Push, email & SMS',
              onTap: () => onAction('Notifications'),
            ),
            _AccountItem(
              icon: Icons.favorite_outline_rounded,
              accent: AppColors.womenOnly,
              title: 'Women-only default',
              subtitle: 'Prefer safer rides on search',
              onTap: () => onAction('Women-only default'),
            ),
            _AccountItem(
              icon: Icons.language_rounded,
              accent: AppColors.charcoal,
              title: 'Language',
              subtitle: 'English (India)',
              onTap: () => onAction('Language'),
            ),
          ],
        ).animate().fadeIn(delay: 70.ms),
        const SizedBox(height: AppSpacing.md),
        _AccountGroup(
          title: 'Support',
          subtitle: 'We\'ve got you',
          items: [
            _AccountItem(
              icon: Icons.help_outline_rounded,
              accent: AppColors.verified,
              title: 'Help centre',
              subtitle: 'FAQs · chat with us',
              onTap: () => onAction('Help centre'),
            ),
            _AccountItem(
              icon: Icons.shield_outlined,
              accent: AppColors.success,
              title: 'Privacy & data',
              subtitle: 'Manage your information',
              onTap: () => onAction('Privacy'),
            ),
            _AccountItem(
              icon: Icons.info_outline_rounded,
              accent: AppColors.muted,
              title: 'About RideSaathi',
              subtitle: 'Version 1.0.0',
              onTap: () => onAction('About'),
            ),
          ],
        ).animate().fadeIn(delay: 100.ms),
        const SizedBox(height: AppSpacing.xl),
        GestureDetector(
          onTap: () => onAction('Signed out (demo)'),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(AppRadii.lg),
              border: Border.all(
                color: Colors.redAccent.withValues(alpha: 0.25),
              ),
              boxShadow: AppShadows.soft,
            ),
            alignment: Alignment.center,
            child: Text(
              'Log out',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: Colors.redAccent,
                  ),
            ),
          ),
        ).animate().fadeIn(delay: 130.ms),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: () => onAction('Close account'),
            child: Text(
              'Close account',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.mutedSoft,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ),
      ],
    );
  }
}

class _VerifyRow extends StatelessWidget {
  const _VerifyRow({
    required this.label,
    required this.onTap,
    this.icon = Icons.add_rounded,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.vertical(
        top: isLast ? Radius.zero : const Radius.circular(0),
        bottom: isLast ? const Radius.circular(AppRadii.xl) : Radius.zero,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.lime.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 20, color: AppColors.charcoal),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.1,
                    ),
              ),
            ),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppColors.charcoal,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.add_rounded,
                size: 16,
                color: AppColors.lime,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountItem {
  const _AccountItem({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _AccountGroup extends StatelessWidget {
  const _AccountGroup({
    required this.title,
    required this.subtitle,
    required this.items,
  });

  final String title;
  final String subtitle;
  final List<_AccountItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
              ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: Border.all(color: AppColors.hairline),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 68),
                InkWell(
                  onTap: items[i].onTap,
                  borderRadius: BorderRadius.vertical(
                    top: i == 0
                        ? const Radius.circular(AppRadii.xl)
                        : Radius.zero,
                    bottom: i == items.length - 1
                        ? const Radius.circular(AppRadii.xl)
                        : Radius.zero,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: items[i].accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            items[i].icon,
                            color: items[i].accent == AppColors.lime
                                ? AppColors.charcoal
                                : items[i].accent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                items[i].title,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.1,
                                    ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                items[i].subtitle,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.mutedSoft,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
