import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/ride_model.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_feedback.dart';
import '../voice/floating_voice_bridge.dart';
import '../widgets/account_settings_sheets.dart';
import '../widgets/govt_id_verification_sheet.dart';
import '../widgets/rc_verification_sheet.dart';
import '../widgets/selfie_verification_sheet.dart';
import '../widgets/work_email_sheet.dart';
import 'admin_panel_screen.dart';
import 'backend_connection_screen.dart';
import 'voice_control_hub_screen.dart';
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
              '${state.profileName} · ${state.profileBadge}\n${state.profileBio}\n\nMembers see your rating, verified badges, and reviews before booking.',
          primaryLabel: 'Edit details',
          onPrimary: () => _handleAction('Edit personal details'),
        );
        return;
      case 'Add profile picture':
        _showProfilePhotoSheet();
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
        showGovtIdVerificationSheet(context).then((_) {
          if (!mounted) return;
          if (context.read<AppState>().verifiedGovtId) {
            showAppSnack(context, 'Govt ID verified · trust updated');
          }
        });
        return;
      case 'Confirm email':
        showWorkEmailVerificationSheet(context).then((_) {
          if (!mounted) return;
          if (context.read<AppState>().verifiedWorkEmail) {
            showAppSnack(context, 'Work/college email verified');
          }
        });
        return;
      case 'Confirm phone':
        showSelfieVerificationSheet(context).then((_) {
          if (!mounted) return;
          if (context.read<AppState>().verifiedPhoneSelfie) {
            showAppSnack(context, 'Phone & live selfie verified');
          }
        });
        return;
      case 'Verify RC':
        showRcVerificationSheet(context).then((_) {
          if (!mounted) return;
          if (context.read<AppState>().verifiedRc) {
            showAppSnack(context, 'RC verified · trust updated');
          }
        });
        return;
      case 'Redeem vouchers':
        showFuelVoucherSheet(context);
        return;
      case 'Refer & Earn':
      case 'Copy referral':
        Clipboard.setData(ClipboardData(text: state.referralCode));
        showAppSnack(
          context,
          'Referral code ${state.referralCode} copied!',
        );
        return;
      case 'Invite friends':
        showInviteShareSheet(context);
        return;
      case 'SOS contacts':
        _showSosContactsSheet();
        return;
      case 'Saved routes':
        showSavedRoutesSheet(context);
        return;
      case 'Help support':
        showSupportSheet(context);
        return;
      case 'Admin Command Center':
        showAdminPinGate(context);
        return;
      case 'Terms':
        showAppSheet(
          context: context,
          title: 'Terms & Privacy',
          body:
              'RideSaathi carpooling safety guidelines\n\n'
              '• Verify IDs before sharing rides\n'
              '• Use masked calling for privacy\n'
              '• Share live trip with SOS contacts\n'
              '• Zero-commission fuel-share pricing\n\n'
              'Privacy: we store only what you need for booking & safety. '
              'You can export or delete your data anytime.\n\n'
              'Last updated Dec 2026.',
          primaryLabel: 'Got it',
        );
        return;
      case 'Open wallet':
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const WalletScreen()),
        );
        return;
      case 'Payment methods':
        showPaymentMethodsSheet(context);
        return;
      case 'Ride receipts':
        showRideReceiptsSheet(context);
        return;
      case 'Ride alerts':
        _showAlertsSheet();
        return;
      case 'Notifications':
        showNotificationsSheet(context);
        return;
      case 'Language':
        showLanguageSheet(context);
        return;
      case 'About':
        showAppSheet(
          context: context,
          title: 'About RideSaathi',
          body:
              'Version 1.0.0\n\n'
              'Gen-Z carpooling for India — Car & Bike, Instant Book, '
              'zero-commission fuel-share.\n\n'
              'Built for safer, cheaper everyday rides.',
          primaryLabel: 'Explore rides',
          onPrimary: () => state.setShellIndex(0),
        );
        return;
      case 'Signed out (demo)':
      case 'Log out':
        showAppSheet(
          context: context,
          title: 'Log out?',
          body: 'You can sign back in anytime. Bookings stay on this device.',
          primaryLabel: 'Log out',
          onPrimary: () {
            state.setShellIndex(0);
            showAppSnack(context, 'Logged out');
          },
          secondaryLabel: 'Stay signed in',
        );
        return;
      case 'Close account':
        showAppSheet(
          context: context,
          title: 'Close account?',
          body:
              'This clears all saved profile, wallet, garage, and preference data on this device.',
          primaryLabel: 'Keep account',
          secondaryLabel: 'Close account',
          onSecondary: () {
            final navigatorContext = context;
            state.clearAllPersistedUserData().then((_) {
              if (!navigatorContext.mounted) return;
              showAppSnack(navigatorContext, 'Account data cleared');
              state.setShellIndex(0);
            });
          },
        );
        return;
      case 'Enable floating voice':
        _toggleFloatingVoice(true);
        return;
      case 'Disable floating voice':
        _toggleFloatingVoice(false);
        return;
      case 'Open voice control hub':
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const VoiceControlHubScreen(),
          ),
        );
        return;
      case 'Open backend connection':
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const BackendConnectionScreen(),
          ),
        );
        return;
      default:
        showAppSnack(context, action);
    }
  }

  Future<void> _toggleFloatingVoice(bool enable) async {
    if (!mounted) return;
    final state = context.read<AppState>();
    if (!enable) {
      await FloatingVoiceBridge.stopBubble();
      state.setFloatingVoiceEnabled(false);
      if (!mounted) return;
      showAppSnack(context, 'Floating AI Voice off · in-app mic restored');
      return;
    }

    if (!Platform.isAndroid) {
      showAppSnack(context, 'Floating bubble is Android-only');
      return;
    }

    final canDraw = await FloatingVoiceBridge.canDrawOverlays();
    if (!canDraw) {
      if (!mounted) return;
      showAppSheet(
        context: context,
        title: 'Allow display over other apps',
        body:
            'RideSaathi needs overlay permission for the floating mic bubble. '
            'Enable it, then come back and turn the toggle on again.\n\n'
            'For filling search boxes in other apps, also enable '
            'RideSaathi in Accessibility settings.',
        primaryLabel: 'Open settings',
        onPrimary: () {
          FloatingVoiceBridge.requestOverlayPermission();
          FloatingVoiceBridge.openAccessibilitySettings();
        },
        secondaryLabel: 'Cancel',
      );
      return;
    }

    final started = await FloatingVoiceBridge.startBubble();
    if (!mounted) return;
    if (!started) {
      showAppSnack(context, 'Could not start floating bubble');
      return;
    }
    state.setFloatingVoiceEnabled(true);
    showAppSnack(context, 'Floating AI Voice on');
  }

  Future<void> _showProfilePhotoSheet() async {
    if (!mounted) return;
    final hostContext = context;
    await showModalBottomSheet<void>(
      context: hostContext,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final bottom = MediaQuery.paddingOf(ctx).bottom;
        return Container(
          margin: const EdgeInsets.all(12),
          padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + bottom),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadii.xxl),
            boxShadow: AppShadows.lift,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.softGray,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Add profile picture',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Upload a clear face photo. Profiles with photos get booked ~3× more often.',
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                      height: 1.45,
                    ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _pickProfileImage(ImageSource.camera);
                    });
                  },
                  icon: const Icon(Icons.photo_camera_rounded, size: 18),
                  label: const Text('Take a Photo'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.charcoal,
                    foregroundColor: AppColors.lime,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _pickProfileImage(ImageSource.gallery);
                    });
                  },
                  icon: const Icon(Icons.photo_library_rounded, size: 18),
                  label: const Text('Choose from Gallery'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.charcoal,
                    side: BorderSide(color: AppColors.softGray),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Maybe later'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickProfileImage(ImageSource source) async {
    if (!mounted) return;
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      final ok =
          await context.read<AppState>().setProfileImageFromPath(file.path);
      if (!mounted) return;
      if (ok) {
        showAppSnack(context, 'Profile photo updated');
      } else {
        showAppSnack(context, 'Could not save profile photo');
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      final denied = e.code.toLowerCase().contains('permission') ||
          (e.message?.toLowerCase().contains('permission') ?? false);
      showAppSnack(
        context,
        denied
            ? 'Camera or photos permission denied'
            : 'Could not open camera or gallery',
      );
    } catch (_) {
      if (!mounted) return;
      showAppSnack(context, 'Could not open camera or gallery');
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
    final nameCtrl = TextEditingController(text: state.userName);
    final bioCtrl = TextEditingController(text: state.userBio);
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
                  'Edit bio',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Name + short vibe — shown on your public profile card.',
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Display name',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: bioCtrl,
                  maxLines: 4,
                  maxLength: 140,
                  decoration: const InputDecoration(
                    labelText: 'Mini bio',
                    hintText: 'e.g. Mumbai ↔ Pune regular · AC + chai stops',
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      state.updateProfile(
                        name: nameCtrl.text,
                        bio: bioCtrl.text,
                      );
                      Navigator.of(ctx).pop();
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!hostContext.mounted) return;
                        showAppSnack(hostContext, 'Profile updated');
                      });
                    },
                    child: const Text('Save'),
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
                    Material(
                      type: MaterialType.transparency,
                      child: Column(
                        children: [
                          for (final c in contacts)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.contact_emergency_rounded,
                              ),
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
                        ],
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
                          final digits = phoneCtrl.text
                              .replaceAll(RegExp(r'\D'), '');
                          if (nameCtrl.text.trim().isEmpty ||
                              digits.length < 10) {
                            showAppSnack(
                              hostContext,
                              'Enter name + 10-digit phone',
                            );
                            return;
                          }
                          state.addSosContact(nameCtrl.text, phoneCtrl.text);
                          nameCtrl.clear();
                          phoneCtrl.clear();
                          setModal(() {});
                          if (!hostContext.mounted) return;
                          showAppSnack(hostContext, 'SOS contact added');
                        },
                        child: const Text('+ Add Contact'),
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
                Material(
                  type: MaterialType.transparency,
                  child: Column(
                    children: [
                      for (final a in alerts)
                        ListTile(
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
                    ],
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
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.backgroundWarm,
              AppColors.background,
              AppColors.scaffoldGlow,
            ],
            stops: const [0.0, 0.4, 1.0],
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
                                color: AppColors.text,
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

class _ProfileAvatarImage extends StatelessWidget {
  const _ProfileAvatarImage({this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    final imagePath = path;
    if (imagePath != null &&
        imagePath.isNotEmpty &&
        File(imagePath).existsSync()) {
      return ClipOval(
        child: Image.file(
          File(imagePath),
          width: 72,
          height: 72,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Icon(
            Icons.person_rounded,
            size: 36,
            color: AppColors.mutedSoft,
          ),
        ),
      );
    }
    return Icon(
      Icons.person_rounded,
      size: 36,
      color: AppColors.mutedSoft,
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
                      clipBehavior: Clip.antiAlias,
                      child: _ProfileAvatarImage(path: state.profileImagePath),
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
                        child: Icon(Icons.edit_rounded,
                            size: 12, color: AppColors.text),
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
                'Trust Score ${state.trustScore}/100',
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
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: items[i].$2 ? null : () => onAction(items[i].$3),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      Icon(
                        items[i].$4,
                        size: 20,
                        color: items[i].$2
                            ? AppColors.success
                            : AppColors.muted,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          items[i].$1,
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.text,
                                  ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: items[i].$2
                              ? AppColors.success.withValues(alpha: 0.15)
                              : AppColors.softGray,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          items[i].$2 ? 'Verified' : 'Verify',
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: items[i].$2
                                        ? AppColors.success
                                        : AppColors.text,
                                  ),
                        ),
                      ),
                    ],
                  ),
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
    'Quiet Ride',
    'Women-Friendly',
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
          final on = state.selectedVibes.contains(o);
          return FilterChip(
            label: Text(o),
            selected: on,
            onSelected: (_) => state.toggleTravelPreference(o),
            selectedColor: AppColors.lime,
            checkmarkColor: AppColors.charcoal,
            labelStyle: const TextStyle(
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
  static const _communitySuggestions = [
    'Cyber Hub',
    'DU North Campus',
    'Infosys Noida',
    'Women-Only Pink Pool',
    'Green Corridor',
  ];

  Future<void> _showJoinCommunitySheet(BuildContext context) async {
    final state = context.read<AppState>();
    final customCtrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final bottom = MediaQuery.viewInsetsOf(ctx).bottom +
            MediaQuery.paddingOf(ctx).bottom;
        final joined = state.joinedCommunities.map((e) => e.toLowerCase()).toSet();
        final suggestions = _communitySuggestions
            .where((c) => !joined.contains(c.toLowerCase()))
            .toList();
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
                  'Join a community',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 12),
                if (suggestions.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: suggestions
                        .map(
                          (c) => ActionChip(
                            label: Text(c),
                            onPressed: () {
                              state.joinCommunity(c);
                              Navigator.of(ctx).pop();
                              showAppSnack(context, 'Joined $c');
                            },
                          ),
                        )
                        .toList(),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: customCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Or type a workplace / campus',
                    hintText: 'e.g. TCS Gurgaon',
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final name = customCtrl.text.trim();
                      if (name.isEmpty) return;
                      state.joinCommunity(name);
                      Navigator.of(ctx).pop();
                      showAppSnack(context, 'Joined $name');
                    },
                    child: const Text('Join'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    customCtrl.dispose();
  }

  void _showReviewsSheet(BuildContext context, {required bool received}) {
    final state = context.read<AppState>();
    final list = state.reviews.where((r) => r.isReceived == received).toList();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final bottom = MediaQuery.paddingOf(ctx).bottom;
        return Container(
          margin: const EdgeInsets.all(12),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
          ),
          padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + bottom),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadii.xxl),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                received ? 'Reviews received' : 'Reviews given',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: list.isEmpty
                    ? Center(
                        child: Text(
                          received
                              ? 'No reviews received yet.'
                              : 'No reviews given yet.',
                          style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                                color: AppColors.muted,
                              ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: list.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final r = list[i];
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        r.author,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '★ ${r.rating.toStringAsFixed(1)}',
                                      style: TextStyle(
                                        color: AppColors.muted,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                if (r.comment.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(r.comment),
                                ],
                                const SizedBox(height: 4),
                                Text(
                                  r.whenLabel,
                                  style: TextStyle(
                                    color: AppColors.mutedSoft,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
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
    final s = context.watch<AppState>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BentoBlock(
          title: 'Commute Buddies',
          subtitle: 'Favorite co-riders',
          child: s.commuteBuddies.isEmpty
              ? Text(
                  'No commute buddies yet · Complete a ride to connect',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                )
              : SizedBox(
                  height: 96,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: s.commuteBuddies.length,
                    separatorBuilder: (c, i) => const SizedBox(width: 10),
                    itemBuilder: (context, i) {
                      final b = s.commuteBuddies[i];
                      return Container(
                        width: 156,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    b.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () {
                                    context
                                        .read<AppState>()
                                        .removeCommuteBuddy(b.driverId);
                                    showAppSnack(
                                      context,
                                      'Removed ${b.name}',
                                    );
                                  },
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '★ ${b.rating}',
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              b.routeLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.mutedSoft,
                                fontSize: 11,
                              ),
                            ),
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
          trailing: TextButton(
            onPressed: () => _showJoinCommunitySheet(context),
            child: const Text('+ Join'),
          ),
          child: s.joinedCommunities.isEmpty
              ? Text(
                  'No communities joined yet · + Join',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                )
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: s.joinedCommunities
                      .map(
                        (c) => Chip(
                          avatar: const Icon(Icons.groups_rounded, size: 16),
                          label: Text(c),
                          backgroundColor: AppColors.background,
                          deleteIcon: const Icon(Icons.close_rounded, size: 16),
                          onDeleted: () {
                            context.read<AppState>().leaveCommunity(c);
                            showAppSnack(context, 'Left $c');
                          },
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
                  value: '${s.ratingsReceivedCount}',
                  color: AppColors.lime,
                  onTap: () => _showReviewsSheet(context, received: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ReviewPill(
                  label: 'Given',
                  value: '${s.ratingsGivenCount}',
                  color: AppColors.verified,
                  onTap: () => _showReviewsSheet(context, received: false),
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
    this.onTap,
  });
  final String label;
  final String value;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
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
              icon: Icons.shield_moon_rounded,
              accent: AppColors.lime,
              title: 'Admin Command Center',
              subtitle: 'PIN-gated ops desk',
              onTap: () => onAction('Admin Command Center'),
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
          onTap: () => onAction('Log out'),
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
    final s = context.watch<AppState>();
    final code = s.referralCode;
    return Container(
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
            child: GestureDetector(
              onTap: () => onAction('Copy referral'),
              behavior: HitTestBehavior.opaque,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Refer & Earn ₹${s.referralRewardInr}',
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
          ),
          Material(
            color: AppColors.lime,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: () => onAction('Invite friends'),
              borderRadius: BorderRadius.circular(12),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Text(
                  'Invite',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: AppColors.charcoal,
                  ),
                ),
              ),
            ),
          ),
        ],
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
            leading: Icon(Icons.contact_emergency_rounded, color: AppColors.muted),
            title: Text(
              'Emergency SOS Contacts',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            subtitle: Text('${s.sosContacts.length} trusted contacts'),
            trailing: Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            onTap: () => onAction('SOS contacts'),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Masked Calling',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            subtitle: const Text('Hide phone number on calls'),
            value: s.maskedCalling,
            activeThumbColor: AppColors.charcoal,
            activeTrackColor: AppColors.lime,
            onChanged: (v) => s.setMaskedCalling(v),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Women-Only / Same-Gender Default',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            value: s.womenOnlyDefault,
            activeThumbColor: AppColors.charcoal,
            activeTrackColor: AppColors.lime,
            onChanged: (v) => s.setWomenOnlyDefault(v),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Auto-Share Live Trip',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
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
            leading: Icon(Icons.notifications_none_rounded, color: AppColors.muted),
            title: Text(
              'Notifications',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            subtitle: Text(
              [
                if (s.notifyPush) 'Push',
                if (s.notifyEmail) 'Email',
                if (s.notifySms) 'SMS',
              ].isEmpty
                  ? 'All off'
                  : [
                      if (s.notifyPush) 'Push',
                      if (s.notifyEmail) 'Email',
                      if (s.notifySms) 'SMS',
                    ].join(' · '),
            ),
            trailing: Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            onTap: () => onAction('Notifications'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.language_rounded, color: AppColors.muted),
            title: Text(
              'Language',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            subtitle: Text(s.appLanguage),
            trailing: Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            onTap: () => onAction('Language'),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            secondary: Icon(Icons.dark_mode_outlined, color: AppColors.muted),
            title: Text(
              'Dark / Light Mode',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            subtitle: Text(s.darkMode ? 'Dark' : 'Light'),
            value: s.darkMode,
            activeThumbColor: AppColors.charcoal,
            activeTrackColor: AppColors.lime,
            onChanged: (v) {
              FocusManager.instance.primaryFocus?.unfocus();
              s.setDarkMode(v);
            },
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            secondary: Icon(Icons.mic_external_on_rounded, color: AppColors.muted),
            title: Text(
              'AI Voice Assistant (Floating Bubble)',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            subtitle: Text(
              s.floatingVoiceEnabled
                  ? 'System bubble on · works outside RideSaathi'
                  : 'In-app mic only',
            ),
            value: s.floatingVoiceEnabled,
            activeThumbColor: AppColors.charcoal,
            activeTrackColor: AppColors.lime,
            onChanged: (v) async {
              FocusManager.instance.primaryFocus?.unfocus();
              onAction(v ? 'Enable floating voice' : 'Disable floating voice');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.hub_rounded, color: AppColors.muted),
            title: Text(
              'AI Voice Control Hub',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            subtitle: const Text(
              'Permissions · bubble · in-app SDK demo',
            ),
            trailing: Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            onTap: () {
              FocusManager.instance.primaryFocus?.unfocus();
              onAction('Open voice control hub');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.cloud_sync_rounded, color: AppColors.muted),
            title: Text(
              'Backend Connection',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            subtitle: const Text('Node API · PostgreSQL · sign in'),
            trailing: Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            onTap: () {
              FocusManager.instance.primaryFocus?.unfocus();
              onAction('Open backend connection');
            },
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
        border: dark
            ? null
            : Border.all(color: AppColors.border),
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
                            color: dark ? Colors.white : AppColors.text,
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
          // ListTile/SwitchListTile ink paints on nearest Material; a colored
          // Container ancestor hides it and throws a debug red-screen flash.
          Material(
            type: MaterialType.transparency,
            child: child,
          ),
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
                color: AppColors.text,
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
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 68),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: items[i].onTap,
                    borderRadius: BorderRadius.vertical(
                      top: i == 0
                          ? const Radius.circular(AppRadii.xl)
                          : Radius.zero,
                      bottom: i == items.length - 1
                          ? const Radius.circular(AppRadii.xl)
                          : Radius.zero,
                    ),
                    splashFactory: NoSplash.splashFactory,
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
                            child: Icon(
                              items[i].icon,
                              size: 20,
                              color: items[i].accent,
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
                                        color: AppColors.text,
                                      ),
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
                          Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.mutedSoft,
                          ),
                        ],
                      ),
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
