import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/ride_model.dart';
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
          onPrimary: () {
            state.setVerification(govtId: true);
            showAppSnack(context, 'Govt ID verified (demo)');
          },
          secondaryLabel: 'Not now',
        );
        return;
      case 'Confirm email':
        showAppSheet(
          context: context,
          title: 'Work / College Email',
          body: 'Confirm your Infosys / campus email for Corporate Verified.',
          primaryLabel: 'Verify email',
          onPrimary: () {
            state.setVerification(workEmail: true);
            showAppSnack(context, 'Work email verified');
          },
        );
        return;
      case 'Confirm phone':
        showAppSheet(
          context: context,
          title: 'Phone & Selfie',
          body: 'Add mobile + quick selfie for pickup OTPs and safety.',
          primaryLabel: 'Verify now',
          onPrimary: () {
            state.setVerification(phoneSelfie: true);
            showAppSnack(context, 'Phone & selfie verified (demo)');
          },
        );
        return;
      case 'Verify RC':
        showAppSheet(
          context: context,
          title: 'RC Verified',
          body: 'Upload RC photo for your garage vehicles.',
          primaryLabel: 'Upload RC',
          onPrimary: () {
            state.setVerification(rc: true);
            showAppSnack(context, 'RC verified (demo)');
          },
        );
        return;
      case 'Redeem vouchers':
        showAppSheet(
          context: context,
          title: 'Redeem Fuel Vouchers',
          body:
              'Convert Points to Indian Oil / HPCL e-vouchers. 500 Points = ₹50 voucher (demo).',
          primaryLabel: 'Redeem 500 Points',
          onPrimary: () => showAppSnack(context, 'Fuel voucher added to wallet'),
          secondaryLabel: 'Later',
        );
        return;
      case 'Refer & Earn':
        showAppSheet(
          context: context,
          title: 'Refer & Earn ₹100',
          body:
              'Share code ${state.referralCode}. You + friend both get ₹100 wallet credit after first ride.',
          primaryLabel: 'Copy code',
          onPrimary: () {
            final code = state.referralCode;
            Clipboard.setData(ClipboardData(text: code));
            showAppSnack(context, 'Copied $code');
          },
          secondaryLabel: 'Close',
        );
        return;
      case 'SOS contacts':
        _showSosContactsSheet();
        return;
      case 'Saved routes':
        showAppSheet(
          context: context,
          title: 'Saved Routes',
          body:
              '${state.homeLabel} ↔ ${state.officeLabel}\nTap Home → Office on Explore for 1-tap commute search.',
          primaryLabel: 'Go to Explore',
          onPrimary: () => state.setShellIndex(0),
        );
        return;
      case 'Help support':
        showAppSheet(
          context: context,
          title: '24×7 Help & Safety Support',
          body:
              'Safety line, booking help, and refunds. Chat with us or call the masked safety desk.',
          primaryLabel: 'Open Inbox',
          onPrimary: () => state.setShellIndex(3),
          secondaryLabel: 'Close',
        );
        return;
      case 'Terms':
        showAppSheet(
          context: context,
          title: 'Terms & Privacy',
          body:
              'RideSaathi Terms of Use · Privacy Policy · Community guidelines. Last updated Dec 2026.',
          primaryLabel: 'Got it',
        );
        return;
      case 'Open wallet':
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const WalletScreen()),
        );
        return;
      case 'Payment methods':
        showAppSheet(
          context: context,
          title: 'Payment methods',
          body: 'UPI, cards, and net banking. Default: UPI (₹).',
          primaryLabel: 'Add UPI ID',
          onPrimary: () => showAppSnack(context, 'UPI linked (demo)'),
          secondaryLabel: 'Open wallet',
          onSecondary: () {
            if (!context.mounted) return;
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const WalletScreen()),
            );
          },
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
      'Music',
      'Chattiness',
      'No Smoking',
      'Pets OK',
      'AC On',
      'Quiet Ride',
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
    final modelCtrl = TextEditingController(
      text: editing ? (state.vehicleModel ?? '') : 'Swift Dzire',
    );
    final colorCtrl = TextEditingController(
      text: editing ? (state.vehicleColor ?? '') : 'Pearl White',
    );
    final plateCtrl = TextEditingController(
      text: editing ? (state.vehiclePlate ?? '') : 'DL 8C AA 2190',
    );
    var type = 'car';
    var helmet = true;
    final hostContext = context;

    showModalBottomSheet<void>(
      context: hostContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            final bottom = MediaQuery.viewInsetsOf(ctx).bottom +
                MediaQuery.paddingOf(ctx).bottom;
            final isBike = type == 'bike';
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
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Car'),
                            selected: !isBike,
                            onSelected: (_) => setModal(() => type = 'car'),
                            selectedColor: AppColors.lime,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Bike'),
                            selected: isBike,
                            onSelected: (_) => setModal(() {
                              type = 'bike';
                              if (modelCtrl.text == 'Swift Dzire') {
                                modelCtrl.text = 'Royal Enfield Classic 350';
                              }
                            }),
                            selectedColor: AppColors.lime,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: modelCtrl,
                      decoration: InputDecoration(
                        labelText: isBike ? 'Bike model' : 'Car model',
                      ),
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
                      decoration:
                          const InputDecoration(labelText: 'Plate number'),
                    ),
                    if (isBike)
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Extra Helmet'),
                        value: helmet,
                        activeThumbColor: AppColors.charcoal,
                        activeTrackColor: AppColors.lime,
                        onChanged: (v) => setModal(() => helmet = v),
                      ),
                    const SizedBox(height: 12),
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
                          state.addGarageVehicle(
                            GarageVehicle(
                              id: DateTime.now()
                                  .millisecondsSinceEpoch
                                  .toString(),
                              type: type,
                              model: model,
                              color: color.isEmpty ? '—' : color,
                              plate: plate.toUpperCase(),
                              helmetProvided: isBike && helmet,
                            ),
                          );
                          Navigator.of(ctx).pop();
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!hostContext.mounted) return;
                            showAppSnack(hostContext, 'Vehicle added to garage');
                          });
                        },
                        child: const Text('Save to garage'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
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

  void _showSosContactsSheet() {
    if (!mounted) return;
    final state = context.read<AppState>();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final hostContext = context;

    showModalBottomSheet<void>(
      context: hostContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            final contacts = state.sosContacts;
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
                      'Emergency SOS Contacts',
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 12),
                    ...contacts.map(
                      (c) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.contact_emergency_rounded),
                        title: Text(c.name),
                        subtitle: Text(c.phone),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () {
                            state.removeSosContact(c.id);
                            setModal(() {});
                          },
                        ),
                      ),
                    ),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Name'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Phone'),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          state.addSosContact(nameCtrl.text, phoneCtrl.text);
                          nameCtrl.clear();
                          phoneCtrl.clear();
                          setModal(() {});
                          if (!hostContext.mounted) return;
                          showAppSnack(hostContext, 'SOS contact added');
                        },
                        child: const Text('Add contact'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        nameCtrl.dispose();
        phoneCtrl.dispose();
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

  static const _bottomPad = 110.0;

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        _bottomPad,
      ),
      children: [
        _HeroTrustCard(onAction: onAction)
            .animate()
            .fadeIn(duration: 380.ms)
            .slideY(begin: 0.05),
        const SizedBox(height: AppSpacing.md),
        _VerificationHub(onAction: onAction)
            .animate()
            .fadeIn(delay: 40.ms),
        const SizedBox(height: AppSpacing.md),
        _EcoBentoCard().animate().fadeIn(delay: 70.ms),
        const SizedBox(height: AppSpacing.md),
        _GarageSection(onAction: onAction).animate().fadeIn(delay: 90.ms),
        const SizedBox(height: AppSpacing.md),
        _VibeChipsSection(onAction: onAction).animate().fadeIn(delay: 110.ms),
        const SizedBox(height: AppSpacing.md),
        _BuddiesCommunitiesReviews().animate().fadeIn(delay: 130.ms),
      ],
    );
  }
}

class _HeroTrustCard extends StatelessWidget {
  const _HeroTrustCard({required this.onAction});
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final score = state.trustScore / 100;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.charcoal,
        borderRadius: BorderRadius.circular(AppRadii.xxl),
        boxShadow: AppShadows.lift,
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => onAction('Add profile picture'),
                child: Stack(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.lime, width: 2.5),
                        color: const Color(0xFF334155),
                      ),
                      child: const Icon(Icons.person_rounded,
                          size: 36, color: AppColors.mutedSoft),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: const BoxDecoration(
                          color: AppColors.lime,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.edit_rounded,
                            size: 12, color: AppColors.charcoal),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.profileName,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      state.profileBio,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white70,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.lime.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Text(
                        state.profileBadge,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.lime,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 64,
                height: 64,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: score,
                      strokeWidth: 6,
                      backgroundColor: Colors.white12,
                      color: AppColors.lime,
                    ),
                    Text(
                      '${state.trustScore}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: AppColors.lime,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                'Trust Score / 100',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Colors.white60,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => onAction('Edit mini bio'),
                child: const Text('Edit bio',
                    style: TextStyle(color: AppColors.lime)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VerificationHub extends StatelessWidget {
  const _VerificationHub({required this.onAction});
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final items = [
      (
        'Govt ID (Aadhaar/DL)',
        s.verifiedGovtId,
        'Verify Govt. ID',
        Icons.badge_outlined
      ),
      (
        'Work/College Email',
        s.verifiedWorkEmail,
        'Confirm email',
        Icons.mail_outline_rounded
      ),
      (
        'Phone & Selfie',
        s.verifiedPhoneSelfie,
        'Confirm phone',
        Icons.face_retouching_natural_rounded
      ),
      ('RC Verified', s.verifiedRc, 'Verify RC', Icons.directions_car_outlined),
    ];

    return _BentoBlock(
      title: 'Verification Hub',
      subtitle: '${s.verificationCount}/4 unlocked · RideSaathi trust stack',
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            InkWell(
              onTap: items[i].$2 ? null : () => onAction(items[i].$3),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Icon(items[i].$4,
                        size: 20,
                        color: items[i].$2
                            ? AppColors.success
                            : AppColors.muted),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        items[i].$1,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: items[i].$2
                            ? AppColors.success.withValues(alpha: 0.15)
                            : AppColors.softGray,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Text(
                        items[i].$2 ? 'Verified' : 'Verify',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: items[i].$2
                                  ? AppColors.success
                                  : AppColors.charcoal,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EcoBentoCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return _BentoBlock(
      title: 'Eco-Impact',
      subtitle: 'Green Karma · ${s.greenKarmaBadge}',
      dark: true,
      child: Row(
        children: [
          _MiniStat(label: '₹ Saved', value: '₹${s.ecoMoneySavedInr}'),
          _MiniStat(
              label: 'CO₂ kg', value: s.ecoCo2SavedKg.toStringAsFixed(1)),
          _MiniStat(
              label: 'Trees', value: s.ecoTreesSaved.toStringAsFixed(1)),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.lime,
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.white70,
                ),
          ),
        ],
      ),
    );
  }
}

class _GarageSection extends StatelessWidget {
  const _GarageSection({required this.onAction});
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final garage = context.watch<AppState>().garage;
    return _BentoBlock(
      title: 'My Garage',
      subtitle: 'Car & Bike · publish-ready',
      trailing: TextButton(
        onPressed: () => onAction('Add vehicle'),
        child: const Text('+ Add'),
      ),
      child: Column(
        children: [
          if (garage.isEmpty)
            Text(
              'No vehicles yet — add your Swift or RE Classic.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
            )
          else
            ...garage.map(
              (v) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      v.isBike
                          ? Icons.two_wheeler_rounded
                          : Icons.directions_car_filled_rounded,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            v.model,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${v.color} · ${v.plate}${v.helmetProvided ? ' · Extra Helmet' : ''}',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      onPressed: () {
                        context.read<AppState>().removeGarageVehicle(v.id);
                        showAppSnack(context, 'Removed ${v.model}');
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _VibeChipsSection extends StatelessWidget {
  const _VibeChipsSection({required this.onAction});
  final ValueChanged<String> onAction;

  static const options = [
    'Music',
    'Chattiness',
    'No Smoking',
    'Pets OK',
    'AC On',
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return _BentoBlock(
      title: 'My Vibe',
      subtitle: 'Travel preferences · cabin vibe',
      trailing: TextButton(
        onPressed: () => onAction('Edit travel preferences'),
        child: const Text('Edit'),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: options.map((o) {
          final on = state.travelPreferences.contains(o);
          return FilterChip(
            label: Text(o),
            selected: on,
            onSelected: (_) => state.toggleTravelPreference(o),
            selectedColor: AppColors.lime,
            checkmarkColor: AppColors.charcoal,
            labelStyle: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _BuddiesCommunitiesReviews extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BentoBlock(
          title: 'Commute Buddies',
          subtitle: 'Favorite co-riders',
          child: SizedBox(
            height: 86,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: s.commuteBuddies.length,
              separatorBuilder: (c, i) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final b = s.commuteBuddies[i];
                return Container(
                  width: 140,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text('★ ${b.rating}',
                          style: TextStyle(
                              color: AppColors.muted, fontSize: 12)),
                      Text(b.routeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: AppColors.mutedSoft, fontSize: 11)),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _BentoBlock(
          title: 'Communities',
          subtitle: 'Verified Office & Campus Circles',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: s.joinedCommunities
                .map(
                  (c) => Chip(
                    avatar: const Icon(Icons.groups_rounded, size: 16),
                    label: Text(c),
                    backgroundColor: AppColors.background,
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _BentoBlock(
          title: 'Ratings & Reviews',
          subtitle: 'Received vs Given',
          child: Row(
            children: [
              Expanded(
                child: _ReviewPill(
                  label: 'Received',
                  value: '${s.reviewsReceived}',
                  color: AppColors.lime,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ReviewPill(
                  label: 'Given',
                  value: '${s.reviewsGiven}',
                  color: AppColors.verified,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReviewPill extends StatelessWidget {
  const _ReviewPill({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  )),
          Text(label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w700,
                  )),
        ],
      ),
    );
  }
}

class _AccountTab extends StatelessWidget {
  const _AccountTab({required this.onAction});

  final ValueChanged<String> onAction;
  static const _bottomPad = 110.0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        _bottomPad,
      ),
      children: [
        _ReferCard(onAction: onAction).animate().fadeIn(),
        const SizedBox(height: AppSpacing.md),
        _AccountGroup(
          title: 'Payments & wallet',
          subtitle: 'UPI-first · zero commission fuel-share',
          items: [
            _AccountItem(
              icon: Icons.account_balance_wallet_rounded,
              accent: AppColors.lime,
              title: 'RideSaathi Wallet',
              subtitle:
                  '₹${state.walletBalanceInr} · ${state.walletPoints} Points',
              onTap: () => onAction('Open wallet'),
            ),
            _AccountItem(
              icon: Icons.payment_rounded,
              accent: AppColors.verified,
              title: 'Payment methods',
              subtitle: 'UPI · cards · net banking',
              onTap: () => onAction('Payment methods'),
            ),
            _AccountItem(
              icon: Icons.receipt_long_outlined,
              accent: AppColors.success,
              title: 'Ride receipts',
              subtitle: 'GST invoices',
              onTap: () => onAction('Ride receipts'),
            ),
            _AccountItem(
              icon: Icons.local_gas_station_rounded,
              accent: AppColors.warning,
              title: 'Redeem Fuel Vouchers',
              subtitle: 'Points → IOCL / HPCL',
              onTap: () => onAction('Redeem vouchers'),
            ),
          ],
        ).animate().fadeIn(delay: 40.ms),
        const SizedBox(height: AppSpacing.md),
        _SafetyHub(onAction: onAction).animate().fadeIn(delay: 60.ms),
        const SizedBox(height: AppSpacing.md),
        _AccountGroup(
          title: 'Ride alerts & saved routes',
          subtitle: 'Never miss a seat',
          items: [
            _AccountItem(
              icon: Icons.notifications_active_outlined,
              accent: AppColors.warning,
              title: 'Manage alerts',
              subtitle: state.alerts.isEmpty
                  ? 'No alerts yet'
                  : '${state.alerts.length} active',
              onTap: () => onAction('Ride alerts'),
            ),
            _AccountItem(
              icon: Icons.route_rounded,
              accent: AppColors.charcoal,
              title: 'Saved Routes (Home ↔ Office)',
              subtitle: '${state.homeCity} ↔ ${state.officeCity}',
              onTap: () => onAction('Saved routes'),
            ),
          ],
        ).animate().fadeIn(delay: 80.ms),
        const SizedBox(height: AppSpacing.md),
        _PrefsSection(onAction: onAction).animate().fadeIn(delay: 100.ms),
        const SizedBox(height: AppSpacing.md),
        _AccountGroup(
          title: 'Support & account',
          subtitle: 'We\'ve got you',
          items: [
            _AccountItem(
              icon: Icons.support_agent_rounded,
              accent: AppColors.verified,
              title: '24×7 Help & Safety Support',
              subtitle: 'Chat · safety desk',
              onTap: () => onAction('Help support'),
            ),
            _AccountItem(
              icon: Icons.gavel_rounded,
              accent: AppColors.muted,
              title: 'Terms & Privacy',
              subtitle: 'Policies · guidelines',
              onTap: () => onAction('Terms'),
            ),
            _AccountItem(
              icon: Icons.info_outline_rounded,
              accent: AppColors.mutedSoft,
              title: 'About RideSaathi',
              subtitle: 'Version 1.0.0',
              onTap: () => onAction('About'),
            ),
          ],
        ).animate().fadeIn(delay: 120.ms),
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
                color: Colors.redAccent.withValues(alpha: 0.3),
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
        ),
        Center(
          child: TextButton(
            onPressed: () => onAction('Close account'),
            child: Text(
              'Close account',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.mutedSoft,
                  ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReferCard extends StatelessWidget {
  const _ReferCard({required this.onAction});
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final code = context.watch<AppState>().referralCode;
    return GestureDetector(
      onTap: () => onAction('Refer & Earn'),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.charcoal, Color(0xFF1E293B)],
          ),
          borderRadius: BorderRadius.circular(AppRadii.xl),
          boxShadow: AppShadows.lift,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Refer & Earn ₹100',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.lime,
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Code $code · tap to copy',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white70,
                        ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.lime,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Invite',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: AppColors.charcoal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SafetyHub extends StatelessWidget {
  const _SafetyHub({required this.onAction});
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return _BentoBlock(
      title: 'Safety & Privacy',
      subtitle: 'SOS · Masked calls · Women-only',
      child: Column(
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.contact_emergency_rounded),
            title: const Text('Emergency SOS Contacts',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${s.sosContacts.length} trusted contacts'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => onAction('SOS contacts'),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Masked Calling',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Hide phone number on calls'),
            value: s.maskedCalling,
            activeThumbColor: AppColors.charcoal,
            activeTrackColor: AppColors.lime,
            onChanged: (v) => s.setMaskedCalling(v),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Women-Only / Same-Gender Default',
                style: TextStyle(fontWeight: FontWeight.w700)),
            value: s.womenOnlyDefault,
            activeThumbColor: AppColors.charcoal,
            activeTrackColor: AppColors.lime,
            onChanged: (v) => s.setWomenOnlyDefault(v),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Auto-Share Live Trip',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Share ETA with SOS contacts'),
            value: s.autoShareLiveTrip,
            activeThumbColor: AppColors.charcoal,
            activeTrackColor: AppColors.lime,
            onChanged: (v) => s.setAutoShareLiveTrip(v),
          ),
        ],
      ),
    );
  }
}

class _PrefsSection extends StatelessWidget {
  const _PrefsSection({required this.onAction});
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return _BentoBlock(
      title: 'Preferences',
      subtitle: 'Make it yours',
      child: Column(
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.notifications_none_rounded),
            title: const Text('Notifications',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Push, email & SMS'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => onAction('Notifications'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.language_rounded),
            title: const Text('Language',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('English (India)'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => onAction('Language'),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Dark / Light Mode',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(s.darkMode ? 'Dark' : 'Light'),
            value: s.darkMode,
            activeThumbColor: AppColors.charcoal,
            activeTrackColor: AppColors.lime,
            onChanged: (v) => s.setDarkMode(v),
          ),
        ],
      ),
    );
  }
}

class _BentoBlock extends StatelessWidget {
  const _BentoBlock({
    required this.title,
    required this.subtitle,
    required this.child,
    this.trailing,
    this.dark = false,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Widget? trailing;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dark ? AppColors.charcoal : AppColors.card,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: dark ? null : Border.all(color: AppColors.hairline),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: dark ? Colors.white : AppColors.ink,
                          ),
                    ),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: dark ? Colors.white60 : AppColors.muted,
                          ),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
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
              ),
        ),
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
                        horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: items[i].accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(items[i].icon, size: 20),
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
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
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
                        const Icon(Icons.chevron_right_rounded,
                            color: AppColors.mutedSoft),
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
