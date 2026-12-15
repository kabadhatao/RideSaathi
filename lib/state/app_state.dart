import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../data/mock_rides.dart';
import '../models/ride_model.dart';
import '../theme/app_theme.dart';

class AppState extends ChangeNotifier {
  AppState() {
    _rides = createMockRides();
    _seedInbox();
    _seedDemoBooking();
    // Marketplace sample requests are seeded once inside [loadRideSession]
    // so Decline / Hide survives app restarts.
    _seedAdminTickets();
    _loadProfileImage();
    loadAdminSettings();
  }

  static const _profileImageKey = 'profileImagePath';
  static const _profileImagePathKey = 'profile_image_path';
  static const _userNameKey = 'user_name';
  static const _userBioKey = 'user_bio';
  static const _verifiedGovtKey = 'verified_govt_id';
  static const _verifiedEmailKey = 'verified_work_email';
  static const _verifiedPhoneKey = 'verified_phone_selfie';
  static const _verifiedRcKey = 'verified_rc';
  static const _garageKey = 'my_garage_vehicles';
  static const _profileDataKey = 'profile_social_data';
  static const _vibePrefsKey = 'my_vibe_preferences';
  static const _accountSettingsKey = 'account_settings_v1';
  static const _adminSettingsKey = 'admin_command_center_v1';
  static const _rideSessionKey = 'ride_session_v1';

  static const _defaultUserName = 'Rahul';
  static const _defaultUserBio =
      'Delhi NCR · weekend trips · playlist > silence';

  static const Set<String> _defaultVibePreferences = {
    'Music',
    'Chattiness',
    'No Smoking',
    'AC On',
  };

  static List<GarageVehicle> get _defaultGarageVehicles => const [
        GarageVehicle(
          id: 'gv1',
          type: 'car',
          model: 'Swift Dzire',
          color: 'Pearl White',
          plate: 'DL 8C AA 2190',
        ),
        GarageVehicle(
          id: 'gv2',
          type: 'bike',
          model: 'Royal Enfield Classic 350',
          color: 'Desert Storm',
          plate: 'DL 6S BK 2145',
          helmetProvided: true,
        ),
      ];

  final _uuid = const Uuid();
  final _rng = Random();

  late List<RideModel> _rides;
  final List<BookedPass> _passes = [];
  final List<RideAlert> _alerts = [];
  final List<ChatThread> _threads = [];
  final List<WalletTxn> _walletTxns = [];
  final List<RideRequest> _rideRequests = [];
  final Set<String> _hiddenRideRequestIds = {};
  final Set<String> _favoriteDriverIds = {};
  final List<CommuteBuddy> _commuteBuddies = [];
  final List<ReviewModel> _reviews = [];

  String? searchFrom;
  String? searchTo;
  DateTime? searchDate;
  int searchPassengers = 1;
  /// 'all' | 'car' | 'bike' | 'instant'
  String vehicleFilter = 'all';
  /// 'commute' | 'onetime'
  String tripMode = 'commute';
  String? communityFilter;
  bool autoMatchEnabled = false;

  /// Shell bottom-nav tab index (0 Explore … 4 Profile).
  int shellIndex = 0;

  // Profile · About you
  String profileName = _defaultUserName;
  String profileBio = _defaultUserBio;
  String profileCompany = 'Infosys';
  /// Local file path for the circular profile avatar (persisted).
  String? profileImagePath;
  /// Cabin vibe chips — seeded once on first launch only.
  Set<String> travelPreferences = {};

  /// Alias for product naming.
  Set<String> get selectedVibes => Set<String>.unmodifiable(travelPreferences);
  String get userName => profileName;
  String get userBio => profileBio;
  bool verifiedGovtId = false;
  bool verifiedWorkEmail = false;
  bool verifiedPhoneSelfie = false;
  bool verifiedRc = false;

  bool get isGovtIdVerified => verifiedGovtId;
  bool get isEmailVerified => verifiedWorkEmail;
  bool get isPhoneSelfieVerified => verifiedPhoneSelfie;
  bool get isRcVerified => verifiedRc;

  /// Dynamic trust score from real profile milestones (0–100).
  int get trustScore {
    var score = 0;
    if (profileImagePath != null && profileImagePath!.trim().isNotEmpty) {
      score += 15;
    }
    if (userBio.trim().isNotEmpty) score += 10;
    if (verifiedGovtId) score += 25;
    if (verifiedWorkEmail) score += 20;
    if (verifiedPhoneSelfie) score += 20;
    if (verifiedRc) score += 10;
    // Optional bonus: +2 per completed passenger ride (capped by clamp).
    score += passengerPast.length * 2;
    return score.clamp(0, 100);
  }

  /// Tier pill under the bio.
  String get profileBadge {
    final s = trustScore;
    if (s >= 70) return 'Trusted Saathi';
    if (s >= 30) return 'Verified Member';
    return 'Newcomer';
  }

  /// Masked / non-PII refs only — never store raw Aadhaar.
  String? verifiedWorkEmailAddress;
  String? verifiedPhoneMasked;
  String? govtIdMaskedRef;
  String? govtIdKind; // 'aadhaar' | 'dl'
  String? rcPlateMasked;
  int ratingsReceivedCount = 0;
  int ratingsGivenCount = 0;
  final List<String> _joinedCommunities = [];
  final List<GarageVehicle> _garage = [];

  int get reviewsReceived => ratingsReceivedCount;
  int get reviewsGiven => ratingsGivenCount;
  List<String> get joinedCommunities =>
      List.unmodifiable(_joinedCommunities);
  List<ReviewModel> get reviews => List.unmodifiable(_reviews);

  // Commute shortcuts
  String homeLabel = 'Home · Dwarka Sec 21';
  String homeCity = 'Delhi';
  String officeLabel = 'Office · Infosys Noida';
  String officeCity = 'Noida';

  // Profile · Vehicle (legacy single + garage)
  String? vehicleModel;
  String? vehicleColor;
  String? vehiclePlate;

  // Account · safety & prefs
  bool maskedCalling = true;
  bool womenOnlyDefault = false;
  bool autoShareLiveTrip = true;
  bool darkMode = false;
  bool floatingVoiceEnabled = false;
  String referralCode = 'SAATHI100';
  int referralRewardInr = 100;
  String appLanguage = 'English (India)';
  bool notifyPush = true;
  bool notifyEmail = true;
  bool notifySms = false;

  /// Your rides · 0 = As passenger, 1 = As driver / Rider (persisted).
  int yourRidesTabIndex = 0;

  // AI Voice bridge (Home / Publish listen via ticket counters — no GlobalKeys).
  int voiceSearchTicket = 0;
  int voicePublishTicket = 0;
  String? voiceOrigin;
  String? voiceDestination;
  String? voiceVehicleType;
  bool voiceInstant = false;
  String? voicePublishOrigin;
  String? voicePublishDestination;
  String? voicePublishVehicle;
  final List<SosContact> _sosContacts = [];
  final List<PaymentMethod> _paymentMethods = [];
  final List<FuelVoucher> _fuelVouchers = [];

  // Admin Command Center
  String adminPin = '2026';
  final Set<String> _boostedRideIds = {};
  final Set<String> _boostedRequestIds = {};
  bool broadcastEnabled = false;
  String broadcastMessage = '';
  final List<AdminSupportTicket> _adminTickets = [];


  // Wallet
  int walletBalanceInr = 500;
  int walletPoints = 500;

  // Eco (seed + live bookings)
  int ecoTotalRides = 18;
  int ecoMoneySavedInr = 6420;
  double ecoCo2SavedKg = 47.5;
  double get ecoTreesSaved => (ecoCo2SavedKg / 21).clamp(0.1, 999);
  String get greenKarmaBadge {
    if (ecoTotalRides >= 50) return 'Forest Guardian';
    if (ecoTotalRides >= 20) return 'Green Karma Pro';
    if (ecoTotalRides >= 5) return 'Eco Starter';
    return 'New Leaf';
  }

  static List<CommunityPool> get _defaultCommunityPools => const [
        CommunityPool(
          id: 'it_park',
          label: 'IT Park',
          subtitle: 'Noida · Gurgaon tech hubs',
          iconKey: 'business',
        ),
        CommunityPool(
          id: 'campus',
          label: 'College Campus',
          subtitle: 'DU · IIT · private unis',
          iconKey: 'school',
        ),
        CommunityPool(
          id: 'cyber_hub',
          label: 'Cyber Hub',
          subtitle: 'Gurugram · DLF Phase 2',
          iconKey: 'business',
        ),
        CommunityPool(
          id: 'du_north',
          label: 'DU North Campus',
          subtitle: 'Delhi University · North',
          iconKey: 'school',
        ),
        CommunityPool(
          id: 'pink',
          label: 'Women-Only Pink Pool',
          subtitle: 'Verified women drivers',
          iconKey: 'favorite',
          womenOnly: true,
        ),
        CommunityPool(
          id: 'eco',
          label: 'Green Corridor',
          subtitle: 'EV & high eco score',
          iconKey: 'park',
        ),
      ];

  final List<CommunityPool> _communityPools = List<CommunityPool>.from(
    _defaultCommunityPools,
  );

  List<CommunityPool> get communityPools =>
      List.unmodifiable(_communityPools);

  bool get hasVehicle =>
      _garage.isNotEmpty ||
      ((vehicleModel?.isNotEmpty ?? false) &&
          (vehiclePlate?.isNotEmpty ?? false));

  List<GarageVehicle> get garage => List.unmodifiable(_garage);

  /// Alias for Publish / Profile consumers.
  List<GarageVehicle> get garageVehicles => garage;

  List<SosContact> get sosContacts => List.unmodifiable(_sosContacts);
  List<WalletTxn> get walletTxns => List.unmodifiable(_walletTxns);
  List<PaymentMethod> get paymentMethods =>
      List.unmodifiable(_paymentMethods);
  List<FuelVoucher> get fuelVouchers => List.unmodifiable(_fuelVouchers);
  List<RideRequest> get rideRequests => List.unmodifiable(_rideRequests);

  /// Active requests visible to drivers/riders (not declined/hidden).
  List<RideRequest> get openPassengerRequests => _rideRequests
      .where((r) => r.isActive && !_hiddenRideRequestIds.contains(r.id))
      .toList(growable: false);

  /// Passenger tab top: pending / accepted / ongoing (not completed/cancelled).
  List<RideRequest> get passengerRideRequests => _rideRequests
      .where((r) => r.postedByMe && r.isOpenForPassenger)
      .toList(growable: false);

  /// Passenger Past: completed requests (OTP hidden).
  List<RideRequest> get passengerCompletedRideRequests => _rideRequests
      .where((r) => r.postedByMe && r.isCompleted)
      .toList(growable: false);

  String get inviteShareMessage =>
      'Join me on RideSaathi for zero-commission car & bike pooling! Use code $referralCode for ₹$referralRewardInr wallet credit.';
  List<CommuteBuddy> get commuteBuddies => List.unmodifiable(_commuteBuddies);
  Set<String> get favoriteDriverIds => Set.unmodifiable(_favoriteDriverIds);

  int get verificationCount =>
      [verifiedGovtId, verifiedWorkEmail, verifiedPhoneSelfie, verifiedRc]
          .where((v) => v)
          .length;

  void setShellIndex(int index) {
    if (index < 0 || index > 4 || shellIndex == index) return;
    shellIndex = index;
    _persistRideSession();
    notifyListeners();
  }

  void setYourRidesTabIndex(int index) {
    final next = index.clamp(0, 1);
    if (yourRidesTabIndex == next) return;
    yourRidesTabIndex = next;
    _persistRideSession();
    notifyListeners();
  }

  Future<void> _loadProfileImage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final path = prefs.getString(_profileImagePathKey) ??
          prefs.getString(_profileImageKey);
      if (path == null || path.isEmpty) return;
      if (!File(path).existsSync()) {
        await prefs.remove(_profileImageKey);
        await prefs.remove(_profileImagePathKey);
        return;
      }
      profileImagePath = path;
      notifyListeners();
    } catch (_) {
      // Ignore persistence errors on first launch / web.
    }
  }

  /// Saves a picked image into app documents and persists the path.
  Future<bool> setProfileImageFromPath(String sourcePath) async {
    try {
      final src = File(sourcePath);
      if (!await src.exists()) return false;
      final docs = await getApplicationDocumentsDirectory();
      final ext = p.extension(sourcePath).isEmpty
          ? '.jpg'
          : p.extension(sourcePath);
      final dest = File(p.join(docs.path, 'profile_avatar$ext'));
      await src.copy(dest.path);
      profileImagePath = dest.path;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_profileImageKey, dest.path);
      await prefs.setString(_profileImagePathKey, dest.path);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> clearProfileImage() async {
    profileImagePath = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_profileImageKey);
      await prefs.remove(_profileImagePathKey);
    } catch (_) {}
    notifyListeners();
  }

  void updateProfile({String? name, String? bio}) {
    if (name != null) {
      final trimmed = name.trim();
      profileName = trimmed.isEmpty ? profileName : trimmed;
    }
    if (bio != null) profileBio = bio.trim();
    _saveIdentity();
    notifyListeners();
  }

  Future<void> _saveIdentity() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userNameKey, profileName);
      await prefs.setString(_userBioKey, profileBio);
    } catch (_) {}
  }

  Future<void> _saveVerificationFlags() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_verifiedGovtKey, verifiedGovtId);
      await prefs.setBool(_verifiedEmailKey, verifiedWorkEmail);
      await prefs.setBool(_verifiedPhoneKey, verifiedPhoneSelfie);
      await prefs.setBool(_verifiedRcKey, verifiedRc);
      if (verifiedWorkEmailAddress != null) {
        await prefs.setString(
          'verified_work_email_address',
          verifiedWorkEmailAddress!,
        );
      }
      if (verifiedPhoneMasked != null) {
        await prefs.setString('verified_phone_masked', verifiedPhoneMasked!);
      }
      if (govtIdMaskedRef != null) {
        await prefs.setString('govt_id_masked_ref', govtIdMaskedRef!);
      }
      if (govtIdKind != null) {
        await prefs.setString('govt_id_kind', govtIdKind!);
      }
      if (rcPlateMasked != null) {
        await prefs.setString('rc_plate_masked', rcPlateMasked!);
      }
    } catch (_) {}
  }

  Future<void> _loadIdentityAndVerification(SharedPreferences prefs) async {
    final name = prefs.getString(_userNameKey);
    if (name != null && name.trim().isNotEmpty) {
      profileName = name.trim();
    } else if (prefs.getString(_userNameKey) == null) {
      // First launch — persist defaults once so edits are tracked after.
      await prefs.setString(_userNameKey, profileName);
    }

    if (prefs.containsKey(_userBioKey)) {
      profileBio = prefs.getString(_userBioKey) ?? '';
    } else {
      await prefs.setString(_userBioKey, profileBio);
    }

    final img = prefs.getString(_profileImagePathKey) ??
        prefs.getString(_profileImageKey);
    if (img != null && img.isNotEmpty && File(img).existsSync()) {
      profileImagePath = img;
    }

    verifiedGovtId = prefs.getBool(_verifiedGovtKey) ?? false;
    verifiedWorkEmail = prefs.getBool(_verifiedEmailKey) ?? false;
    verifiedPhoneSelfie = prefs.getBool(_verifiedPhoneKey) ?? false;
    verifiedRc = prefs.getBool(_verifiedRcKey) ?? false;
    verifiedWorkEmailAddress =
        prefs.getString('verified_work_email_address');
    verifiedPhoneMasked = prefs.getString('verified_phone_masked');
    govtIdMaskedRef = prefs.getString('govt_id_masked_ref');
    govtIdKind = prefs.getString('govt_id_kind');
    rcPlateMasked = prefs.getString('rc_plate_masked');
  }

  void setTravelPreferences(Set<String> prefs) {
    travelPreferences = Set<String>.from(prefs);
    _saveVibePreferences();
    notifyListeners();
  }

  void toggleTravelPreference(String pref) {
    if (travelPreferences.contains(pref)) {
      travelPreferences.remove(pref);
    } else {
      travelPreferences.add(pref);
    }
    _saveVibePreferences();
    notifyListeners();
  }

  Future<void> _saveVibePreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _vibePrefsKey,
        travelPreferences.toList(growable: false),
      );
    } catch (_) {}
  }

  Future<void> _loadVibePreferences(SharedPreferences prefs) async {
    final saved = prefs.getStringList(_vibePrefsKey);
    if (saved == null) {
      // First launch only — seed defaults and persist immediately.
      travelPreferences = Set<String>.from(_defaultVibePreferences);
      await prefs.setStringList(
        _vibePrefsKey,
        travelPreferences.toList(growable: false),
      );
      return;
    }
    // Empty list [] is intentional — user cleared all vibes.
    travelPreferences = saved.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet();
  }

  Future<void> loadGarageVehicles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_garageKey);
      if (raw == null) {
        // First launch only — seed defaults, then persist so empty stays empty later.
        _garage
          ..clear()
          ..addAll(_defaultGarageVehicles);
        await _saveGarageVehicles();
      } else {
        final decoded = jsonDecode(raw);
        final list = decoded is List ? decoded : const <dynamic>[];
        _garage
          ..clear()
          ..addAll(
            list
                .whereType<Map>()
                .map((e) => GarageVehicle.fromJson(
                      Map<String, dynamic>.from(e),
                    ))
                .where((v) => v.id.isNotEmpty && v.model.isNotEmpty),
          );
      }
      _syncLegacyVehicleFromGarage();
      notifyListeners();
    } catch (_) {
      // Keep whatever is in memory; avoid crashing on corrupt prefs.
      if (_garage.isEmpty) {
        _garage.addAll(_defaultGarageVehicles);
        _syncLegacyVehicleFromGarage();
        notifyListeners();
      }
    }
  }

  Future<void> _saveGarageVehicles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload =
          jsonEncode(_garage.map((v) => v.toJson()).toList(growable: false));
      await prefs.setString(_garageKey, payload);
    } catch (_) {
      // Persistence failures should not block UI mutations.
    }
  }

  void _syncLegacyVehicleFromGarage() {
    if (_garage.isEmpty) {
      vehicleModel = null;
      vehicleColor = null;
      vehiclePlate = null;
      return;
    }
    final last = _garage.last;
    vehicleModel = last.model;
    vehicleColor = last.color;
    vehiclePlate = last.plate;
  }

  void setVehicle({
    required String model,
    required String color,
    required String plate,
    String type = 'car',
    bool helmetProvided = false,
  }) {
    vehicleModel = model.trim();
    vehicleColor = color.trim();
    vehiclePlate = plate.trim().toUpperCase();
    _garage.add(
      GarageVehicle(
        id: _uuid.v4().substring(0, 6),
        type: type,
        model: vehicleModel!,
        color: vehicleColor!,
        plate: vehiclePlate!,
        helmetProvided: helmetProvided,
      ),
    );
    _saveGarageVehicles();
    notifyListeners();
  }

  void addGarageVehicle(GarageVehicle vehicle) {
    _garage.add(vehicle);
    vehicleModel = vehicle.model;
    vehicleColor = vehicle.color;
    vehiclePlate = vehicle.plate;
    _saveGarageVehicles();
    notifyListeners();
  }

  void removeGarageVehicle(String id) {
    _garage.removeWhere((v) => v.id == id);
    _syncLegacyVehicleFromGarage();
    _saveGarageVehicles();
    notifyListeners();
  }

  void clearVehicle() {
    _garage.clear();
    vehicleModel = null;
    vehicleColor = null;
    vehiclePlate = null;
    _saveGarageVehicles();
    notifyListeners();
  }

  void setVerification({
    bool? govtId,
    bool? workEmail,
    bool? phoneSelfie,
    bool? rc,
  }) {
    if (govtId != null) verifiedGovtId = govtId;
    if (workEmail != null) verifiedWorkEmail = workEmail;
    if (phoneSelfie != null) verifiedPhoneSelfie = phoneSelfie;
    if (rc != null) verifiedRc = rc;
    _saveVerificationFlags();
    notifyListeners();
  }

  void completeWorkEmailVerification(String email) {
    verifiedWorkEmail = true;
    verifiedWorkEmailAddress = email.trim().toLowerCase();
    _saveVerificationFlags();
    notifyListeners();
  }

  void completePhoneSelfieVerification({required String phoneMasked}) {
    verifiedPhoneSelfie = true;
    verifiedPhoneMasked = phoneMasked;
    _saveVerificationFlags();
    notifyListeners();
  }

  void completeGovtIdVerification({
    required String maskedRef,
    required String idKind,
  }) {
    verifiedGovtId = true;
    govtIdMaskedRef = maskedRef;
    govtIdKind = idKind;
    _saveVerificationFlags();
    notifyListeners();
  }

  void completeRcVerification({required String plateMasked}) {
    verifiedRc = true;
    rcPlateMasked = plateMasked;
    _saveVerificationFlags();
    notifyListeners();
  }

  void setMaskedCalling(bool v) {
    maskedCalling = v;
    _saveAccountSettings();
    notifyListeners();
  }

  void setWomenOnlyDefault(bool v) {
    womenOnlyDefault = v;
    _saveAccountSettings();
    notifyListeners();
  }

  void setAutoShareLiveTrip(bool v) {
    autoShareLiveTrip = v;
    _saveAccountSettings();
    notifyListeners();
  }

  void setDarkMode(bool v) {
    if (darkMode == v) return;
    darkMode = v;
    AppColors.bind(v ? Brightness.dark : Brightness.light);
    _saveAccountSettings();
    notifyListeners();
  }

  void setFloatingVoiceEnabled(bool v) {
    if (floatingVoiceEnabled == v) return;
    floatingVoiceEnabled = v;
    _saveAccountSettings();
    notifyListeners();
  }

  /// Prefill Explore search fields + optional Instant mode, then bump ticket.
  void applyVoiceSearch({
    String? destination,
    String? origin,
    String? vehicleType,
    bool instant = false,
  }) {
    voiceDestination = destination?.trim().isEmpty == true
        ? null
        : destination?.trim();
    voiceOrigin =
        origin?.trim().isEmpty == true ? null : origin?.trim();
    voiceVehicleType = vehicleType;
    voiceInstant = instant;
    if (instant) {
      setVehicleFilter('instant');
    } else if (vehicleType == 'car' ||
        vehicleType == 'bike' ||
        vehicleType == 'all') {
      setVehicleFilter(vehicleType!);
    }
    if (voiceDestination != null || voiceOrigin != null) {
      setSearch(from: voiceOrigin, to: voiceDestination);
    }
    voiceSearchTicket++;
    notifyListeners();
  }

  void applyVoicePublish({
    String? destination,
    String? origin,
    String? vehicleType,
  }) {
    voicePublishDestination = destination?.trim().isEmpty == true
        ? null
        : destination?.trim();
    voicePublishOrigin =
        origin?.trim().isEmpty == true ? null : origin?.trim();
    voicePublishVehicle = vehicleType;
    voicePublishTicket++;
    notifyListeners();
  }

  void setAppLanguage(String language) {
    if (language.trim().isEmpty) return;
    appLanguage = language.trim();
    _saveAccountSettings();
    notifyListeners();
  }

  void setNotificationPrefs({bool? push, bool? email, bool? sms}) {
    if (push != null) notifyPush = push;
    if (email != null) notifyEmail = email;
    if (sms != null) notifySms = sms;
    _saveAccountSettings();
    notifyListeners();
  }

  void setSavedRoutes({
    String? homeLabel,
    String? homeCity,
    String? officeLabel,
    String? officeCity,
  }) {
    if (homeLabel != null && homeLabel.trim().isNotEmpty) {
      this.homeLabel = homeLabel.trim();
    }
    if (homeCity != null && homeCity.trim().isNotEmpty) {
      this.homeCity = homeCity.trim();
    }
    if (officeLabel != null && officeLabel.trim().isNotEmpty) {
      this.officeLabel = officeLabel.trim();
    }
    if (officeCity != null && officeCity.trim().isNotEmpty) {
      this.officeCity = officeCity.trim();
    }
    _saveAccountSettings();
    notifyListeners();
  }

  void addSosContact(String name, String phone) {
    final n = name.trim();
    final p = phone.trim().replaceAll(RegExp(r'\D'), '');
    if (n.isEmpty || p.length < 10) return;
    final digits = p.length > 10 ? p.substring(p.length - 10) : p;
    _sosContacts.add(
      SosContact(
        id: _uuid.v4().substring(0, 6),
        name: n,
        phone: '+91 $digits',
      ),
    );
    _saveAccountSettings();
    notifyListeners();
  }

  void removeSosContact(String id) {
    _sosContacts.removeWhere((c) => c.id == id);
    _saveAccountSettings();
    notifyListeners();
  }

  void addPaymentMethod(String upiId) {
    final label = upiId.trim();
    if (label.isEmpty || !label.contains('@')) return;
    if (_paymentMethods.any((m) => m.label.toLowerCase() == label.toLowerCase())) {
      return;
    }
    _paymentMethods.insert(
      0,
      PaymentMethod(
        id: 'pay_${_uuid.v4().substring(0, 6)}',
        type: 'upi',
        label: label,
        isDefault: _paymentMethods.isEmpty,
      ),
    );
    _saveAccountSettings();
    notifyListeners();
  }

  void removePaymentMethod(String id) {
    _paymentMethods.removeWhere((m) => m.id == id);
    if (_paymentMethods.isNotEmpty &&
        !_paymentMethods.any((m) => m.isDefault)) {
      final first = _paymentMethods.first;
      _paymentMethods[0] = PaymentMethod(
        id: first.id,
        type: first.type,
        label: first.label,
        isDefault: true,
      );
    }
    _saveAccountSettings();
    notifyListeners();
  }

  bool redeemFuelVoucher({required String brand, int points = 500}) {
    if (points <= 0 || walletPoints < points) return false;
    final value = (points / 2).round(); // 500 pts → ₹250
    walletPoints -= points;
    final code =
        '${brand.toUpperCase()}-${_uuid.v4().substring(0, 8).toUpperCase()}';
    _fuelVouchers.insert(
      0,
      FuelVoucher(
        id: 'fv_${_uuid.v4().substring(0, 6)}',
        brand: brand.toUpperCase(),
        code: code,
        pointsSpent: points,
        valueInr: value,
        createdAt: DateTime.now(),
      ),
    );
    _walletTxns.insert(
      0,
      WalletTxn(
        id: _uuid.v4().substring(0, 8),
        title: '$brand fuel voucher · $code',
        amountInr: value,
        at: DateTime.now(),
        isCredit: false,
      ),
    );
    _saveAccountSettings();
    notifyListeners();
    return true;
  }

  List<RideModel> get rides => List.unmodifiable(_rides);
  List<BookedPass> get passes => List.unmodifiable(_passes);
  List<RideAlert> get alerts => List.unmodifiable(_alerts);
  List<ChatThread> get threads => List.unmodifiable(_threads);

  int get unreadInboxCount =>
      _threads.fold(0, (sum, t) => sum + t.unread);

  List<BookedPass> get passengerUpcoming => _passes
      .where((p) => p.asPassenger && p.isUpcoming)
      .toList();

  List<BookedPass> get passengerPast => _passes
      .where(
        (p) => p.asPassenger && p.status == BookingStatus.completed,
      )
      .toList();

  /// Resolve Ride Start OTP for an accepted passenger request (card + pass).
  /// Hidden once the trip is LIVE or completed.
  String? pickupPinForRequest(RideRequest request) {
    if (!request.isAccepted) return null;
    final bookingId = request.acceptedBookingId;
    if (bookingId != null) {
      for (final p in _passes) {
        if (p.bookingId != bookingId) continue;
        if (p.status == BookingStatus.inProgress ||
            p.status == BookingStatus.completed ||
            p.status == BookingStatus.cancelled) {
          return null;
        }
        return p.pickupPin;
      }
    }
    final stored = request.acceptedPickupPin?.trim();
    if (stored != null && stored.isNotEmpty) return stored;
    for (final p in _passes) {
      if (!p.asPassenger || !p.isUpcoming) continue;
      if (p.status != BookingStatus.confirmed &&
          p.status != BookingStatus.pending) {
        continue;
      }
      if (p.ride.fromCity.toLowerCase() != request.fromCity.toLowerCase()) {
        continue;
      }
      if (p.ride.toCity.toLowerCase() != request.toCity.toLowerCase()) {
        continue;
      }
      return p.pickupPin;
    }
    return null;
  }

  int _indexOfRequestForBooking(String bookingId) {
    final byId = _rideRequests.indexWhere(
      (r) => r.acceptedBookingId == bookingId,
    );
    if (byId >= 0) return byId;
    BookedPass? pass;
    for (final p in _passes) {
      if (p.bookingId == bookingId) {
        pass = p;
        break;
      }
    }
    if (pass == null) return -1;
    final matched = pass;
    return _rideRequests.indexWhere(
      (r) =>
          r.postedByMe &&
          !r.isCancelled &&
          !r.isCompleted &&
          (r.isAccepted || r.isOngoing) &&
          r.fromCity.toLowerCase() == matched.ride.fromCity.toLowerCase() &&
          r.toCity.toLowerCase() == matched.ride.toCity.toLowerCase() &&
          (r.acceptedPickupPin == null ||
              r.acceptedPickupPin == matched.pickupPin),
    );
  }

  /// Keep passenger RideRequest in sync with booking PIN / Successful flow.
  void _syncRideRequestWithBooking(String bookingId, String status) {
    final i = _indexOfRequestForBooking(bookingId);
    if (i < 0) return;
    if (_rideRequests[i].status == status) return;
    _rideRequests[i] = _rideRequests[i].copyWith(
      status: status,
      acceptedBookingId: _rideRequests[i].acceptedBookingId ?? bookingId,
    );
    _persistRideSession();
  }

  List<RideModel> get myPublishedRides =>
      _rides.where((r) => r.publishedByMe).toList();

  void _seedInbox() {
    final now = DateTime.now();
    _threads.addAll([
      ChatThread(
        id: 'chat_1',
        peerName: 'Aarav Mehta',
        peerInitials: 'AM',
        rideLabel: 'Delhi → Jaipur',
        bookingId: 'DEMO01',
        unread: 2,
        messages: [
          ChatMessage(
            id: 'm1',
            text: 'Hey! Pickup at Kashmere Gate around 4:30?',
            fromMe: false,
            sentAt: now.subtract(const Duration(hours: 2)),
          ),
          ChatMessage(
            id: 'm2',
            text: 'Yes, I\'ll be near Gate 3.',
            fromMe: false,
            sentAt: now.subtract(const Duration(hours: 1, minutes: 50)),
          ),
        ],
      ),
      ChatThread(
        id: 'chat_2',
        peerName: 'Priya Sharma',
        peerInitials: 'PS',
        rideLabel: 'Mumbai → Pune',
        bookingId: 'DEMO02',
        unread: 1,
        messages: [
          ChatMessage(
            id: 'm3',
            text: 'AC on + soft playlist ready 💚',
            fromMe: false,
            sentAt: now.subtract(const Duration(minutes: 40)),
          ),
        ],
      ),
    ]);
  }

  void setVehicleFilter(String filter) {
    if (filter != 'all' &&
        filter != 'car' &&
        filter != 'bike' &&
        filter != 'instant') {
      return;
    }
    if (vehicleFilter == filter) return;
    vehicleFilter = filter;
    notifyListeners();
  }

  void setTripMode(String mode) {
    if (mode != 'commute' && mode != 'onetime') return;
    if (tripMode == mode) return;
    tripMode = mode;
    notifyListeners();
  }

  void setCommunityFilter(String? poolId) {
    if (communityFilter == poolId) {
      communityFilter = null;
    } else {
      communityFilter = poolId;
    }
    notifyListeners();
  }

  void setAutoMatch(bool enabled) {
    if (autoMatchEnabled == enabled) return;
    autoMatchEnabled = enabled;
    notifyListeners();
  }

  bool isFavoriteDriver(String driverName) =>
      _favoriteDriverIds.contains(driverName);

  void toggleFavoriteDriver(RideModel ride) {
    final key = ride.driverName;
    if (_favoriteDriverIds.contains(key)) {
      _favoriteDriverIds.remove(key);
      _commuteBuddies.removeWhere((b) => b.name == key);
    } else {
      _favoriteDriverIds.add(key);
      if (!_commuteBuddies.any((b) => b.name == key)) {
        _commuteBuddies.insert(
          0,
          CommuteBuddy(
            driverId: ride.id,
            name: ride.driverName,
            initials: ride.driverInitials,
            company: ride.companyName ?? profileCompany,
            rating: ride.rating,
            routeLabel: '${ride.fromCity} → ${ride.toCity}',
          ),
        );
      }
    }
    _saveProfileData();
    notifyListeners();
  }

  void removeCommuteBuddy(String driverId) {
    CommuteBuddy? buddy;
    for (final b in _commuteBuddies) {
      if (b.driverId == driverId) {
        buddy = b;
        break;
      }
    }
    _commuteBuddies.removeWhere((b) => b.driverId == driverId);
    if (buddy != null) {
      _favoriteDriverIds.remove(buddy.name);
    }
    _saveProfileData();
    notifyListeners();
  }

  void joinCommunity(String name) {
    final label = name.trim();
    if (label.isEmpty) return;
    if (_joinedCommunities.any((c) => c.toLowerCase() == label.toLowerCase())) {
      return;
    }
    _joinedCommunities.add(label);
    _saveProfileData();
    notifyListeners();
  }

  void leaveCommunity(String name) {
    _joinedCommunities.removeWhere(
      (c) => c.toLowerCase() == name.trim().toLowerCase(),
    );
    _saveProfileData();
    notifyListeners();
  }

  void addReview({
    required String author,
    required double rating,
    required String comment,
    required bool isReceived,
    String? whenLabel,
  }) {
    final now = DateTime.now();
    _reviews.insert(
      0,
      ReviewModel(
        id: 'rev_${_uuid.v4().substring(0, 8)}',
        author: author.trim().isEmpty ? 'Anonymous' : author.trim(),
        rating: rating.clamp(1, 5),
        comment: comment.trim(),
        whenLabel: whenLabel ?? 'Just now',
        isReceived: isReceived,
        createdAt: now,
      ),
    );
    if (isReceived) {
      ratingsReceivedCount = _reviews.where((r) => r.isReceived).length;
    } else {
      ratingsGivenCount = _reviews.where((r) => !r.isReceived).length;
    }
    _saveProfileData();
    notifyListeners();
  }

  Future<void> loadProfileData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await _loadIdentityAndVerification(prefs);
      await _loadVibePreferences(prefs);
      await loadAccountSettings();
      await loadRideSession();

      final raw = prefs.getString(_profileDataKey);
      if (raw == null || raw.isEmpty) {
        // Fresh install — identity/vibes handled; keep empty social lists.
        notifyListeners();
        return;
      }
      final map = jsonDecode(raw);
      if (map is! Map) {
        notifyListeners();
        return;
      }

      final buddiesRaw = map['commuteBuddies'];
      _commuteBuddies
        ..clear()
        ..addAll(
          (buddiesRaw is List ? buddiesRaw : const [])
              .whereType<Map>()
              .map((e) => CommuteBuddy.fromJson(Map<String, dynamic>.from(e)))
              .where((b) => b.name.isNotEmpty),
        );

      final communitiesRaw = map['joinedCommunities'];
      _joinedCommunities
        ..clear()
        ..addAll(
          (communitiesRaw is List ? communitiesRaw : const [])
              .map((e) => '$e'.trim())
              .where((e) => e.isNotEmpty),
        );

      final reviewsRaw = map['reviews'];
      _reviews
        ..clear()
        ..addAll(
          (reviewsRaw is List ? reviewsRaw : const [])
              .whereType<Map>()
              .map((e) => ReviewModel.fromJson(Map<String, dynamic>.from(e)))
              .where((r) => r.id.isNotEmpty),
        );

      ratingsReceivedCount =
          (map['ratingsReceivedCount'] as num?)?.toInt() ??
              _reviews.where((r) => r.isReceived).length;
      ratingsGivenCount = (map['ratingsGivenCount'] as num?)?.toInt() ??
          _reviews.where((r) => !r.isReceived).length;

      final favs = map['favoriteDriverIds'];
      _favoriteDriverIds
        ..clear()
        ..addAll(
          (favs is List ? favs : const [])
              .map((e) => '$e')
              .where((e) => e.isNotEmpty),
        );

      notifyListeners();
    } catch (_) {
      // Keep empty defaults on corrupt prefs.
    }
  }

  Future<void> _saveProfileData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode({
        'commuteBuddies':
            _commuteBuddies.map((b) => b.toJson()).toList(growable: false),
        'joinedCommunities': List<String>.from(_joinedCommunities),
        'ratingsReceivedCount': ratingsReceivedCount,
        'ratingsGivenCount': ratingsGivenCount,
        'reviews': _reviews.map((r) => r.toJson()).toList(growable: false),
        'favoriteDriverIds': _favoriteDriverIds.toList(growable: false),
      });
      await prefs.setString(_profileDataKey, payload);
    } catch (_) {}
  }

  List<RideRequest> get activeRideRequests =>
      _rideRequests.where((r) => r.isActive).toList(growable: false);

  void addRideRequest({
    required String fromCity,
    required String toCity,
    required DateTime date,
    required int seats,
    String timeWindow = 'flexible',
    String vehiclePref = 'all',
    int? maxBudget,
    String note = '',
  }) {
    final from = fromCity.trim();
    final to = toCity.trim();
    if (from.isEmpty || to.isEmpty) return;
    _rideRequests.insert(
      0,
      RideRequest(
        id: 'req_${_uuid.v4().substring(0, 8)}',
        fromCity: from,
        toCity: to,
        date: DateTime(date.year, date.month, date.day),
        timeWindow: timeWindow,
        seats: seats.clamp(1, 6),
        vehiclePref: vehiclePref,
        maxBudget: maxBudget,
        note: note.trim(),
        status: 'active',
        createdAt: DateTime.now(),
      ),
    );
    _persistRideSession();
    notifyListeners();
  }

  /// Legacy wrapper — prefer [addRideRequest].
  void postRideRequest({
    required String fromCity,
    required String toCity,
    required DateTime when,
    required int seats,
    String note = '',
    String timeWindow = 'flexible',
    String vehiclePref = 'all',
    int? maxBudget,
  }) {
    addRideRequest(
      fromCity: fromCity,
      toCity: toCity,
      date: when,
      seats: seats,
      note: note,
      timeWindow: timeWindow,
      vehiclePref: vehiclePref,
      maxBudget: maxBudget,
    );
  }

  void cancelRideRequest(String id) {
    final i = _rideRequests.indexWhere((r) => r.id == id);
    if (i < 0) return;
    _rideRequests[i] = _rideRequests[i].copyWith(status: 'cancelled');
    _persistRideSession();
    notifyListeners();
  }

  /// Driver/rider declines / hides a passenger request (persisted).
  void hideRideRequest(String id) {
    if (id.isEmpty) return;
    _hiddenRideRequestIds.add(id);
    _persistRideSession();
    notifyListeners();
  }

  /// Seed 1–2 realistic open requests — only on first install (not every launch).
  void _seedRideRequests() {
    if (_rideRequests.any((r) => !r.postedByMe)) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    _rideRequests.addAll([
      RideRequest(
        id: 'req_sample_01',
        fromCity: 'Delhi',
        toCity: 'Gurugram',
        date: today.weekday == DateTime.sunday ? tomorrow : today,
        timeWindow: 'evening',
        seats: 1,
        vehiclePref: 'all',
        maxBudget: 200,
        note: '1 bag',
        status: 'active',
        createdAt: now.subtract(const Duration(minutes: 18)),
        postedByMe: false,
      ),
      RideRequest(
        id: 'req_sample_02',
        fromCity: 'Noida',
        toCity: 'Delhi',
        date: tomorrow,
        timeWindow: 'morning',
        seats: 1,
        vehiclePref: 'bike',
        maxBudget: 120,
        note: 'Office commute · helmet OK',
        status: 'active',
        createdAt: now.subtract(const Duration(hours: 2)),
        postedByMe: false,
      ),
    ]);
  }

  static String defaultPickupLabelForWindow(String timeWindow) =>
      switch (timeWindow) {
        'morning' => '8:00 AM',
        'afternoon' => '2:00 PM',
        'evening' => '6:30 PM',
        _ => '10:00 AM',
      };

  DateTime _departureForRequest(RideRequest req, String timeLabel) {
    final base = DateTime(req.date.year, req.date.month, req.date.day);
    final parsed = _tryParsePickupTime(timeLabel);
    if (parsed != null) {
      return DateTime(
        base.year,
        base.month,
        base.day,
        parsed.$1,
        parsed.$2,
      );
    }
    final hour = switch (req.timeWindow) {
      'morning' => 8,
      'afternoon' => 14,
      'evening' => 18,
      _ => 10,
    };
    return DateTime(base.year, base.month, base.day, hour, 30);
  }

  /// Returns (hour, minute) in 24h, or null.
  static (int, int)? _tryParsePickupTime(String raw) {
    final t = raw.trim().toUpperCase();
    if (t.isEmpty) return null;
    final match = RegExp(
      r'^(\d{1,2})(?::(\d{2}))?\s*(AM|PM)?$',
    ).firstMatch(t);
    if (match == null) return null;
    var hour = int.tryParse(match.group(1) ?? '') ?? -1;
    final minute = int.tryParse(match.group(2) ?? '0') ?? 0;
    final ampm = match.group(3);
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    if (ampm == 'PM' && hour < 12) hour += 12;
    if (ampm == 'AM' && hour == 12) hour = 0;
    return (hour, minute);
  }

  /// Driver/rider accepts an open passenger request → confirmed ride + boarding pass.
  void acceptRideRequest(
    String requestId, {
    required String vehicleName,
    required String vehicleType,
    required int fare,
    required String time,
  }) {
    final i = _rideRequests.indexWhere((r) => r.id == requestId);
    if (i < 0) return;
    final req = _rideRequests[i];
    if (!req.isActive) return;

    final normalizedType =
        vehicleType.trim().toLowerCase() == 'bike' ? 'bike' : 'car';
    final isBike = normalizedType == 'bike';
    final model = vehicleName.trim().isEmpty
        ? (isBike ? 'Bike' : 'Car')
        : vehicleName.trim();
    final seats = isBike ? 1 : req.seats.clamp(1, 6);
    final price = fare.clamp(1, 99999);
    final pickupLabel = time.trim().isEmpty
        ? defaultPickupLabelForWindow(req.timeWindow)
        : time.trim();
    final departure = _departureForRequest(req, pickupLabel);
    final driver = profileName.trim().isEmpty ? 'You' : profileName.trim();
    final initials = driver.length >= 2
        ? driver.substring(0, 2).toUpperCase()
        : driver.toUpperCase().padRight(2, 'Y');

    final pin = (1000 + _rng.nextInt(9000)).toString();
    final bookingId = _uuid.v4().substring(0, 8).toUpperCase();

    _rideRequests[i] = req.copyWith(
      status: 'accepted',
      acceptedVehicleName: model,
      acceptedVehicleType: normalizedType,
      acceptedFare: price,
      acceptedTime: pickupLabel,
      acceptedDriverName: driver,
      acceptedPickupPin: pin,
      acceptedBookingId: bookingId,
    );

    final typeMatches =
        _garage.where((v) => v.type == normalizedType).toList(growable: false);
    final exactMatches = typeMatches
        .where((v) => v.model.toLowerCase() == model.toLowerCase())
        .toList(growable: false);
    final garageMatch =
        exactMatches.isNotEmpty
            ? exactMatches.first
            : (typeMatches.isNotEmpty ? typeMatches.first : null);
    final color = (garageMatch?.color.trim().isNotEmpty ?? false)
        ? garageMatch!.color
        : '—';
    final plate = (garageMatch?.plate.trim().isNotEmpty ?? false)
        ? garageMatch!.plate
        : 'NEW · PENDING';
    final dist =
        (price * (isBike ? 0.35 : 0.55)).roundToDouble().clamp(8.0, 80.0);

    final ride = RideModel(
      id: 'ride_${_uuid.v4().substring(0, 6)}',
      driverName: driver,
      driverInitials: initials,
      rating: 5.0,
      tripsCompleted: 1,
      carModel: model,
      carColor: color,
      plateNumber: plate,
      fromCity: req.fromCity,
      toCity: req.toCity,
      fromPoint: 'Pickup · flexible',
      toPoint: 'Drop · as discussed',
      departureTime: departure,
      priceInr: price,
      seatsAvailable: 0,
      seatsTotal: seats,
      vibeTags: const ['Request accepted'],
      isVerified: true,
      womenOnly: false,
      instantBook: true,
      durationLabel:
          '~${(dist / (isBike ? 35 : 55)).clamp(0.5, 12).toStringAsFixed(1)}h',
      distanceKm: dist,
      driverNote: req.note.isEmpty
          ? 'Accepted from passenger request'
          : 'Passenger note: ${req.note}',
      publishedByMe: true,
      vehicleType: normalizedType,
      helmetProvided: isBike && (garageMatch?.helmetProvided ?? true),
      matchPercent: 100,
      walkingDistanceM: 0,
      companyName: profileCompany,
      corporateVerified: true,
      dlRcVerified: true,
      tripMode: dist <= 80 ? 'commute' : 'onetime',
    );
    _rides.insert(0, ride);

    final pass = BookedPass(
      bookingId: bookingId,
      ride: ride,
      seatsBooked: seats,
      totalInr: price * seats,
      pickupPin: pin,
      bookedAt: DateTime.now(),
      status: BookingStatus.confirmed,
      asPassenger: true,
      passengerName: userName,
    );
    _passes.insert(0, pass);

    _threads.insert(
      0,
      ChatThread(
        id: 'chat_${_uuid.v4().substring(0, 6)}',
        peerName: driver,
        peerInitials: initials,
        rideLabel: '${req.fromCity} → ${req.toCity}',
        bookingId: pass.bookingId,
        unread: 1,
        messages: [
          ChatMessage(
            id: _uuid.v4(),
            text:
                'Ride request accepted · $model · ₹$price/seat · pickup $pickupLabel. '
                'Your Ride Start OTP is $pin — share it with the driver at boarding.',
            fromMe: false,
            sentAt: DateTime.now(),
          ),
        ],
      ),
    );

    _persistRideSession();
    notifyListeners();
  }

  void _seedWallet() {
    final now = DateTime.now();
    _walletTxns.addAll([
      WalletTxn(
        id: 'w1',
        title: 'UPI Add Money · GPay',
        amountInr: 500,
        at: now.subtract(const Duration(days: 1)),
        isCredit: true,
      ),
      WalletTxn(
        id: 'w2',
        title: 'Ride · Delhi → Gurugram',
        amountInr: 149,
        at: now.subtract(const Duration(days: 2)),
        isCredit: false,
      ),
      WalletTxn(
        id: 'w3',
        title: 'UPI Add Money · PhonePe',
        amountInr: 1000,
        at: now.subtract(const Duration(days: 5)),
        isCredit: true,
      ),
      WalletTxn(
        id: 'w4',
        title: 'Ride · Noida → Delhi',
        amountInr: 99,
        at: now.subtract(const Duration(days: 6)),
        isCredit: false,
      ),
    ]);
  }

  void _seedDemoBooking() {
    if (_rides.isEmpty) return;
    final ride = _rides.firstWhere(
      (r) => r.id == 'bike_01',
      orElse: () => _rides.first,
    );
    final pass = BookedPass(
      bookingId: 'ACTIVE01',
      ride: ride,
      seatsBooked: 1,
      totalInr: ride.priceInr,
      pickupPin: '4821',
      bookedAt: DateTime.now().subtract(const Duration(minutes: 25)),
      status: BookingStatus.confirmed,
      passengerName: userName,
    );
    _passes.insert(0, pass);
    _threads.insert(
      0,
      ChatThread(
        id: 'chat_active',
        peerName: ride.driverName,
        peerInitials: ride.driverInitials,
        rideLabel: '${ride.fromCity} → ${ride.toCity}',
        bookingId: pass.bookingId,
        unread: 0,
        messages: [
          ChatMessage(
            id: 'am1',
            text: 'See you at pickup — OTP is ready on your pass.',
            fromMe: false,
            sentAt: DateTime.now().subtract(const Duration(minutes: 20)),
          ),
        ],
      ),
    );
  }

  void addWalletMoney(int amountInr, {String via = 'UPI'}) {
    if (amountInr <= 0) return;
    walletBalanceInr += amountInr;
    walletPoints += amountInr; // 1:1 points credit on top-ups
    _walletTxns.insert(
      0,
      WalletTxn(
        id: _uuid.v4().substring(0, 8),
        title: '$via Add Money',
        amountInr: amountInr,
        at: DateTime.now(),
        isCredit: true,
      ),
    );
    _saveAccountSettings();
    notifyListeners();
  }

  ChatThread? threadForBooking(String bookingId) {
    try {
      return _threads.firstWhere((t) => t.bookingId == bookingId);
    } catch (_) {
      return null;
    }
  }

  ChatThread ensureThreadForPass(BookedPass pass) {
    final existing = threadForBooking(pass.bookingId);
    if (existing != null) return existing;
    final thread = ChatThread(
      id: 'chat_${_uuid.v4().substring(0, 6)}',
      peerName: pass.ride.driverName,
      peerInitials: pass.ride.driverInitials,
      rideLabel: '${pass.ride.fromCity} → ${pass.ride.toCity}',
      bookingId: pass.bookingId,
      messages: const [],
    );
    _threads.insert(0, thread);
    notifyListeners();
    return thread;
  }

  static String _normCity(String? value) => (value ?? '').trim().toLowerCase();

  static bool _sameCalendarDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Last segment after comma often is the city ("Dwarka, New Delhi" → new delhi).
  static String _cityCore(String normalized) {
    final parts = normalized
        .split(RegExp(r'[,/|]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
    return parts.isEmpty ? normalized : parts.last;
  }

  static String _canonCity(String core) {
    const aliases = <String, String>{
      'new delhi': 'delhi',
      'nct of delhi': 'delhi',
      'national capital territory': 'delhi',
      'gurgaon': 'gurugram',
      'bangalore': 'bengaluru',
      'bombay': 'mumbai',
      'madras': 'chennai',
      'calcutta': 'kolkata',
    };
    return aliases[core] ?? core;
  }

  static bool _cityMatches(String rideCity, String? query) {
    final q = _normCity(query);
    if (q.isEmpty) return true;
    final r = _normCity(rideCity);
    if (r.contains(q) || q.contains(r)) return true;
    final qc = _canonCity(_cityCore(q));
    final rc = _canonCity(_cityCore(r));
    if (qc.isEmpty || rc.isEmpty) return false;
    return qc == rc || qc.contains(rc) || rc.contains(qc);
  }

  List<RideModel> searchRides({
    String? from,
    String? to,
    DateTime? date,
    int passengers = 1,
    bool lowestPrice = false,
    bool verifiedOnly = false,
    bool womenOnly = false,
    bool instantBook = false,
    bool sameCompany = false,
    bool sortByMatch = false,
    String? vehicleType,
    String? mode,
    String? community,
  }) {
    final typeFilter = vehicleType ?? vehicleFilter;
    final modeFilter = mode ?? tripMode;
    final pool = community ?? communityFilter;
    final fromQ = _normCity(from);
    final toQ = _normCity(to);
    // Explicit city search should not be blocked by Explore commute/onetime toggle.
    final hasRouteQuery = fromQ.isNotEmpty || toQ.isNotEmpty;

    var results = _rides.where((ride) {
      final isMine = ride.publishedByMe;
      final fromOk = _cityMatches(ride.fromCity, from);
      final toOk = _cityMatches(ride.toCity, to);
      // Chips default OFF — only apply when user toggles them on.
      final verifiedOk = !verifiedOnly || ride.isVerified;
      final womenOk = !womenOnly || ride.womenOnly;
      final instantOk = !instantBook || ride.instantBook;
      final companyOk = !sameCompany ||
          (ride.corporateVerified &&
              (ride.companyName?.toLowerCase() ==
                  profileCompany.toLowerCase()));
      final seatsOk = ride.seatsAvailable >= passengers;
      // Strict vehicle filter: All | Car | Bike | Instant
      final rideType = ride.vehicleType.trim().toLowerCase();
      final filter = typeFilter.trim().toLowerCase();
      final typeOk = switch (filter) {
        'all' => rideType == 'car' || rideType == 'bike',
        'car' => rideType == 'car',
        'bike' => rideType == 'bike',
        'instant' => ride.instantBook,
        _ => true,
      };
      final modeOk = isMine ||
          hasRouteQuery ||
          ride.tripMode == modeFilter ||
          (modeFilter == 'commute' && ride.distanceKm <= 80) ||
          (modeFilter == 'onetime' && ride.distanceKm > 80);
      // Explicit From→To search must not be blocked by a sticky Community Pool chip.
      final communityOk = isMine ||
          hasRouteQuery ||
          pool == null ||
          pool.isEmpty ||
          ride.communityPool == pool ||
          (pool == 'pink' && ride.womenOnly) ||
          (pool == 'it_park' && ride.corporateVerified);
      // Compare calendar day only (ignore time-of-day / formatting).
      // If a date is set, still allow undated/past-midnight skew by matching local Y-M-D.
      final dateOk = date == null || _sameCalendarDay(ride.departureTime, date);
      return fromOk &&
          toOk &&
          verifiedOk &&
          womenOk &&
          instantOk &&
          companyOk &&
          seatsOk &&
          typeOk &&
          modeOk &&
          communityOk &&
          dateOk;
    }).toList();

    if (lowestPrice) {
      results.sort((a, b) => a.priceInr.compareTo(b.priceInr));
    } else if (sortByMatch || autoMatchEnabled) {
      results.sort((a, b) => b.matchPercent.compareTo(a.matchPercent));
    } else {
      results.sort((a, b) => a.departureTime.compareTo(b.departureTime));
    }
    return results;
  }

  /// Auto-match: request top matching instant-book ride (demo).
  BookedPass? autoMatchBestRide({
    String? from,
    String? to,
    DateTime? date,
    int passengers = 1,
  }) {
    final matches = searchRides(
      from: from,
      to: to,
      date: date,
      passengers: passengers,
      sortByMatch: true,
      instantBook: true,
    );
    if (matches.isEmpty) return null;
    return bookRide(matches.first, passengers.clamp(1, matches.first.seatsAvailable));
  }

  /// Prefer the driver's own published twin so PIN verify works in single-user demo.
  RideModel? matchingPublishedRide({
    required String from,
    required String to,
    required int seats,
    DateTime? date,
  }) {
    for (final r in _rides) {
      if (!r.publishedByMe) continue;
      if (r.seatsAvailable < seats) continue;
      if (!_cityMatches(r.fromCity, from) || !_cityMatches(r.toCity, to)) {
        continue;
      }
      if (date != null && !_sameCalendarDay(r.departureTime, date)) continue;
      return r;
    }
    return null;
  }

  /// Remap marketplace bookings onto matching published rides (driver PIN flow).
  void syncBookingsOntoPublishedRides() {
    var changed = false;
    for (var i = 0; i < _passes.length; i++) {
      final pass = _passes[i];
      if (pass.ride.publishedByMe) continue;
      if (pass.status == BookingStatus.cancelled ||
          pass.status == BookingStatus.completed) {
        continue;
      }
      final own = matchingPublishedRide(
            from: pass.ride.fromCity,
            to: pass.ride.toCity,
            seats: pass.seatsBooked,
            date: pass.ride.departureTime,
          ) ??
          matchingPublishedRide(
            from: pass.ride.fromCity,
            to: pass.ride.toCity,
            seats: pass.seatsBooked,
          );
      if (own == null) continue;

      final oldIdx = _rides.indexWhere((r) => r.id == pass.ride.id);
      if (oldIdx != -1 &&
          (pass.status == BookingStatus.confirmed ||
              pass.status == BookingStatus.inProgress)) {
        _rides[oldIdx] = _rides[oldIdx].copyWith(
          seatsAvailable: (_rides[oldIdx].seatsAvailable + pass.seatsBooked)
              .clamp(0, _rides[oldIdx].seatsTotal),
        );
      }

      final newIdx = _rides.indexWhere((r) => r.id == own.id);
      if (newIdx == -1) continue;
      if (_rides[newIdx].seatsAvailable < pass.seatsBooked) continue;

      _rides[newIdx] = _rides[newIdx].copyWith(
        seatsAvailable: _rides[newIdx].seatsAvailable - pass.seatsBooked,
      );
      _passes[i] = pass.copyWith(ride: _rides[newIdx]);

      final ti = _threads.indexWhere((t) => t.bookingId == pass.bookingId);
      if (ti != -1) {
        _threads[ti] = ChatThread(
          id: _threads[ti].id,
          peerName: _rides[newIdx].driverName,
          peerInitials: _rides[newIdx].driverInitials,
          rideLabel: _threads[ti].rideLabel,
          bookingId: _threads[ti].bookingId,
          unread: _threads[ti].unread,
          messages: _threads[ti].messages,
        );
      }
      changed = true;
    }
    if (changed) notifyListeners();
  }

  /// Confirmed / LIVE boardings the driver must PIN-verify or complete.
  List<BookedPass> get driverBoardings => _passes
      .where(
        (p) =>
            p.ride.publishedByMe &&
            (p.status == BookingStatus.confirmed ||
                p.status == BookingStatus.inProgress ||
                p.status == BookingStatus.completed),
      )
      .toList(growable: false);

  BookedPass bookRide(RideModel ride, int seats) {
    // Single-device demo: if I published the same corridor, book onto MY ride
    // so As driver → Verify PIN / LIVE / Successful appears.
    var target = ride;
    if (!ride.publishedByMe) {
      final own = matchingPublishedRide(
            from: ride.fromCity,
            to: ride.toCity,
            seats: seats,
            date: ride.departureTime,
          ) ??
          matchingPublishedRide(
            from: ride.fromCity,
            to: ride.toCity,
            seats: seats,
          );
      if (own != null) target = own;
    }

    final index = _rides.indexWhere((r) => r.id == target.id);
    if (index == -1) throw StateError('Ride not found');
    final current = _rides[index];
    if (seats < 1 || seats > current.seatsAvailable) {
      throw StateError('Invalid seat count');
    }

    final isInstant = current.instantBook;
    if (isInstant) {
      _rides[index] = current.copyWith(
        seatsAvailable: current.seatsAvailable - seats,
      );
    }

    final bookedRide = isInstant ? _rides[index] : current;
    final pin = (1000 + _rng.nextInt(9000)).toString();
    final pass = BookedPass(
      bookingId: _uuid.v4().substring(0, 8).toUpperCase(),
      ride: bookedRide,
      seatsBooked: seats,
      totalInr: current.priceInr * seats,
      pickupPin: pin,
      bookedAt: DateTime.now(),
      status: isInstant ? BookingStatus.confirmed : BookingStatus.pending,
      passengerName: userName,
    );
    _passes.insert(0, pass);

    _threads.insert(
      0,
      ChatThread(
        id: 'chat_${_uuid.v4().substring(0, 6)}',
        peerName: current.driverName,
        peerInitials: current.driverInitials,
        rideLabel: '${current.fromCity} → ${current.toCity}',
        bookingId: pass.bookingId,
        unread: 0,
        messages: [
          ChatMessage(
            id: _uuid.v4(),
            text: isInstant
                ? 'Booking confirmed! Ride Start OTP ${pass.pickupPin}'
                : 'Request sent — waiting for driver approval.',
            fromMe: false,
            sentAt: DateTime.now(),
          ),
        ],
      ),
    );

    if (isInstant) {
      ecoTotalRides += 1;
      ecoMoneySavedInr += (current.priceInr * 0.35).round();
      ecoCo2SavedKg += (current.distanceKm * 0.12).clamp(0.5, 40);
      if (walletBalanceInr >= pass.totalInr) {
        walletBalanceInr -= pass.totalInr;
        _walletTxns.insert(
          0,
          WalletTxn(
            id: _uuid.v4().substring(0, 8),
            title: 'Ride · ${current.fromCity} → ${current.toCity}',
            amountInr: pass.totalInr,
            at: DateTime.now(),
            isCredit: false,
          ),
        );
      }
    }

    notifyListeners();
    return pass;
  }

  void cancelBooking(String bookingId, {String? reason}) {
    final i = _passes.indexWhere((p) => p.bookingId == bookingId);
    if (i == -1) return;
    final pass = _passes[i];
    if (pass.status == BookingStatus.cancelled) return;

    if (pass.status == BookingStatus.confirmed ||
        pass.status == BookingStatus.inProgress) {
      final ri = _rides.indexWhere((r) => r.id == pass.ride.id);
      if (ri != -1) {
        _rides[ri] = _rides[ri].copyWith(
          seatsAvailable: _rides[ri].seatsAvailable + pass.seatsBooked,
        );
      }
    }

    final note = (reason ?? '').trim();
    _passes[i] = pass.copyWith(
      status: BookingStatus.cancelled,
      cancellationReason: note.isEmpty ? null : note,
    );
    _syncRideRequestWithBooking(bookingId, 'cancelled');
    _persistRideSession();
    notifyListeners();
  }

  /// Driver enters passenger's Ride Start OTP at boarding.
  /// Returns null on success, or an error message.
  String? verifyRideStartPin({
    required String bookingId,
    required String pin,
  }) {
    final entered = pin.trim();
    if (entered.length != 4 || int.tryParse(entered) == null) {
      return 'Enter the 4-digit OTP from the passenger';
    }
    final i = _passes.indexWhere((p) => p.bookingId == bookingId);
    if (i == -1) return 'Booking not found';
    final pass = _passes[i];
    if (pass.status == BookingStatus.cancelled) {
      return 'This booking was cancelled';
    }
    if (pass.status == BookingStatus.completed) {
      return 'Trip already marked successful';
    }
    if (pass.status == BookingStatus.pending) {
      return 'Approve the booking before starting';
    }
    if (pass.status == BookingStatus.inProgress) {
      return 'PIN already verified · ride is LIVE';
    }
    if (entered != pass.pickupPin) {
      return 'Incorrect OTP · ask passenger again';
    }
    _passes[i] = pass.copyWith(status: BookingStatus.inProgress);
    _syncRideRequestWithBooking(bookingId, 'ongoing');
    _persistRideSession();
    notifyListeners();
    return null;
  }

  /// Driver marks drop-off done after a LIVE (PIN-verified) trip.
  String? markBookingSuccessful(String bookingId) {
    final i = _passes.indexWhere((p) => p.bookingId == bookingId);
    if (i == -1) return 'Booking not found';
    final pass = _passes[i];
    if (pass.status != BookingStatus.inProgress) {
      return 'Verify PIN first to start the trip';
    }
    _passes[i] = pass.copyWith(status: BookingStatus.completed);
    // Passenger "Your Ride Requests" must leave Accepted + OTP immediately.
    _syncRideRequestWithBooking(bookingId, 'completed');
    _persistRideSession();
    notifyListeners();
    return null;
  }

  bool rideHasLivePassengers(String rideId) => activePassesForRide(rideId)
      .any((p) => p.status == BookingStatus.inProgress);

  bool rideIsFullyCompleted(String rideId) {
    final passes = activePassesForRide(rideId);
    if (passes.isEmpty) return false;
    return passes.every((p) => p.status == BookingStatus.completed);
  }

  /// Active (non-cancelled) passenger bookings for a published ride.
  int activeBookingsForRide(String rideId) =>
      activePassesForRide(rideId).length;

  List<BookedPass> activePassesForRide(String rideId) => _passes
      .where((p) => p.ride.id == rideId && p.status != BookingStatus.cancelled)
      .toList(growable: false);

  /// Driver cancels a published ride: remove from searchable list + driver tab,
  /// and mark related passenger bookings as cancelled with the driver's reason.
  void cancelPublishedRide(String rideId, {required String reason}) {
    final note = reason.trim();
    if (note.isEmpty) return;

    final ri = _rides.indexWhere((r) => r.id == rideId);
    if (ri == -1) return;
    final ride = _rides[ri];
    if (!ride.publishedByMe) return;

    _rides.removeAt(ri);

    for (var i = 0; i < _passes.length; i++) {
      final pass = _passes[i];
      if (pass.ride.id != rideId) continue;
      if (pass.status == BookingStatus.cancelled) continue;
      _passes[i] = pass.copyWith(
        status: BookingStatus.cancelled,
        cancellationReason: 'Driver cancelled · $note',
        ride: ride,
      );
    }

    notifyListeners();
  }

  void approveBooking(String bookingId) {
    final i = _passes.indexWhere((p) => p.bookingId == bookingId);
    if (i == -1) return;
    final pass = _passes[i];
    if (pass.status != BookingStatus.pending) return;

    final ri = _rides.indexWhere((r) => r.id == pass.ride.id);
    if (ri != -1 && _rides[ri].seatsAvailable >= pass.seatsBooked) {
      _rides[ri] = _rides[ri].copyWith(
        seatsAvailable: _rides[ri].seatsAvailable - pass.seatsBooked,
      );
    }
    _passes[i] = pass.copyWith(
      status: BookingStatus.confirmed,
      ride: ri != -1 ? _rides[ri] : pass.ride,
    );
    notifyListeners();
  }

  void publishRide({
    required String fromCity,
    required String toCity,
    required String fromPoint,
    required String toPoint,
    required DateTime departureTime,
    required int priceInr,
    required int seatsTotal,
    required String carModel,
    required String carColor,
    required List<String> vibeTags,
    required bool womenOnly,
    required bool instantBook,
    String driverNote = '',
    String vehicleType = 'car',
    bool helmetProvided = false,
    bool isRecurring = false,
    double? distanceKm,
    List<String> stopovers = const [],
    bool prefersMusic = true,
    bool noSmoking = true,
    bool petsAllowed = false,
    bool acOn = true,
    String luggageSize = 'M',
  }) {
    final normalizedType =
        vehicleType.trim().toLowerCase() == 'bike' ? 'bike' : 'car';
    final isBike = normalizedType == 'bike';
    final seats = isBike ? 1 : seatsTotal.clamp(1, 6);
    final dist =
        distanceKm ?? (priceInr * (isBike ? 0.35 : 0.55)).roundToDouble();
    // Prefer Explore trip-mode when publishing so the ride stays findable
    // under the active Daily Commute / One-Time toggle; fall back to distance.
    final mode = tripMode == 'commute' || tripMode == 'onetime'
        ? tripMode
        : (dist <= 80 ? 'commute' : 'onetime');
    final ride = RideModel(
      id: 'ride_${_uuid.v4().substring(0, 6)}',
      driverName: 'You',
      driverInitials: 'YO',
      rating: 5.0,
      tripsCompleted: 1,
      carModel: carModel.trim().isEmpty ? (isBike ? 'Bike' : 'Car') : carModel.trim(),
      carColor: carColor.trim().isEmpty ? '—' : carColor.trim(),
      plateNumber: 'NEW · PENDING',
      fromCity: fromCity.trim(),
      toCity: toCity.trim(),
      fromPoint: fromPoint.trim().isEmpty ? 'Pickup point' : fromPoint.trim(),
      toPoint: toPoint.trim().isEmpty ? 'Drop point' : toPoint.trim(),
      departureTime: departureTime,
      priceInr: priceInr,
      seatsAvailable: seats,
      seatsTotal: seats,
      vibeTags: vibeTags,
      isVerified: true,
      womenOnly: womenOnly,
      instantBook: instantBook,
      durationLabel:
          '~${(dist / (isBike ? 35 : 55)).clamp(0.5, 12).toStringAsFixed(1)}h',
      distanceKm: dist,
      driverNote: driverNote,
      publishedByMe: true,
      vehicleType: normalizedType,
      helmetProvided: isBike && helmetProvided,
      matchPercent: 100,
      walkingDistanceM: 0,
      companyName: profileCompany,
      corporateVerified: true,
      isRecurring: isRecurring,
      stopovers: List<String>.from(stopovers),
      prefersMusic: prefersMusic,
      noSmoking: noSmoking,
      petsAllowed: petsAllowed,
      acOn: acOn,
      luggageSize: luggageSize,
      dlRcVerified: true,
      tripMode: mode,
    );
    // Central searchable list (Your rides + Explore/search share this).
    _rides.insert(0, ride);

    // Match ride alerts
    for (final alert in _alerts) {
      final fromMatch =
          alert.fromCity.toLowerCase() == fromCity.toLowerCase();
      final toMatch = alert.toCity.toLowerCase() == toCity.toLowerCase();
      if (fromMatch && toMatch) {
        // Alerts stay; UI can show snackbar via caller
      }
    }
    notifyListeners();
  }

  void addRideAlert({
    required String fromCity,
    required String toCity,
    required DateTime date,
    required int passengers,
  }) {
    _alerts.insert(
      0,
      RideAlert(
        id: _uuid.v4().substring(0, 8),
        fromCity: fromCity,
        toCity: toCity,
        date: date,
        passengers: passengers,
        createdAt: DateTime.now(),
      ),
    );
    _saveAccountSettings();
    notifyListeners();
  }

  void removeAlert(String id) {
    _alerts.removeWhere((a) => a.id == id);
    _saveAccountSettings();
    notifyListeners();
  }


  // ── Admin Command Center ─────────────────────────────────────────────────

  Set<String> get boostedRideIds => Set.unmodifiable(_boostedRideIds);
  Set<String> get boostedRequestIds => Set.unmodifiable(_boostedRequestIds);
  List<AdminSupportTicket> get adminTickets =>
      List.unmodifiable(_adminTickets);

  int get adminActiveRideCount =>
      _rides.where((r) => r.departureTime.isAfter(DateTime.now())).length;

  int get adminActiveCarRides => _rides
      .where((r) =>
          r.departureTime.isAfter(DateTime.now()) &&
          r.vehicleType.toLowerCase() == 'car')
      .length;

  int get adminActiveBikeRides => _rides
      .where((r) =>
          r.departureTime.isAfter(DateTime.now()) &&
          r.vehicleType.toLowerCase() == 'bike')
      .length;

  int get adminOpenRequestCount =>
      _rideRequests.where((r) => r.isActive).length;

  int get adminPendingKycCount =>
      [
        verifiedGovtId,
        verifiedWorkEmail,
        verifiedPhoneSelfie,
        verifiedRc,
      ].where((v) => !v).length;

  bool isRideBoosted(String id) => _boostedRideIds.contains(id);
  bool isRequestBoosted(String id) => _boostedRequestIds.contains(id);

  bool verifyAdminPin(String pin) => pin.trim() == adminPin;

  void setAdminPin(String pin) {
    final next = pin.trim();
    if (next.length < 4) return;
    adminPin = next;
    _saveAdminSettings();
    notifyListeners();
  }

  void setReferralCode(String code) {
    final next = code.trim().toUpperCase();
    if (next.isEmpty) return;
    referralCode = next;
    _saveAdminSettings();
    notifyListeners();
  }

  void setReferralRewardInr(int amount) {
    referralRewardInr = amount.clamp(0, 5000);
    _saveAdminSettings();
    notifyListeners();
  }

  /// Single notify for Admin Settings sheet — avoids triple rebuilds mid-pop.
  void saveAdminCommandSettings({
    required String pin,
    required String referralCode,
    required int referralRewardInr,
  }) {
    final nextPin = pin.trim();
    if (nextPin.length >= 4) adminPin = nextPin;
    final nextCode = referralCode.trim().toUpperCase();
    if (nextCode.isNotEmpty) this.referralCode = nextCode;
    this.referralRewardInr = referralRewardInr.clamp(0, 5000);
    _saveAdminSettings();
    notifyListeners();
  }

  void toggleRideBoost(String rideId) {
    if (_boostedRideIds.contains(rideId)) {
      _boostedRideIds.remove(rideId);
    } else {
      _boostedRideIds.add(rideId);
    }
    _saveAdminSettings();
    notifyListeners();
  }

  void toggleRequestBoost(String requestId) {
    if (_boostedRequestIds.contains(requestId)) {
      _boostedRequestIds.remove(requestId);
    } else {
      _boostedRequestIds.add(requestId);
    }
    _saveAdminSettings();
    notifyListeners();
  }

  void adminRemoveRide(String rideId) {
    cancelPublishedRide(rideId, reason: 'Removed by admin');
    _rides.removeWhere((r) => r.id == rideId);
    _boostedRideIds.remove(rideId);
    _saveAdminSettings();
    notifyListeners();
  }

  void adminCancelRideRequest(String id) {
    cancelRideRequest(id);
    _boostedRequestIds.remove(id);
    _saveAdminSettings();
    notifyListeners();
  }

  void adminSetVerification({
    bool? govtId,
    bool? workEmail,
    bool? phoneSelfie,
    bool? rc,
  }) {
    if (govtId == false) {
      verifiedGovtId = false;
      govtIdMaskedRef = null;
      govtIdKind = null;
    } else if (govtId == true) {
      verifiedGovtId = true;
      govtIdMaskedRef ??= 'XXXX-XXXX-2026';
      govtIdKind ??= 'aadhaar';
    }
    if (workEmail == false) {
      verifiedWorkEmail = false;
      verifiedWorkEmailAddress = null;
    } else if (workEmail == true) {
      verifiedWorkEmail = true;
      verifiedWorkEmailAddress ??= 'admin.approved@ridesaathi.app';
    }
    if (phoneSelfie == false) {
      verifiedPhoneSelfie = false;
      verifiedPhoneMasked = null;
    } else if (phoneSelfie == true) {
      verifiedPhoneSelfie = true;
      verifiedPhoneMasked ??= '+91 XXXXX 2026';
    }
    if (rc == false) {
      verifiedRc = false;
      rcPlateMasked = null;
    } else if (rc == true) {
      verifiedRc = true;
      rcPlateMasked ??= 'DL · XXXX';
    }
    _saveVerificationFlags();
    notifyListeners();
  }

  void addOfficialCommunity({
    required String label,
    String subtitle = 'Admin verified community',
    String iconKey = 'business',
    bool womenOnly = false,
  }) {
    final name = label.trim();
    if (name.isEmpty) return;
    if (_communityPools.any((c) => c.label.toLowerCase() == name.toLowerCase())) {
      return;
    }
    _communityPools.add(
      CommunityPool(
        id: 'admin_${_uuid.v4().substring(0, 6)}',
        label: name,
        subtitle: subtitle.trim().isEmpty ? 'Admin verified community' : subtitle.trim(),
        iconKey: iconKey,
        womenOnly: womenOnly,
      ),
    );
    _saveAdminSettings();
    notifyListeners();
  }

  void removeOfficialCommunity(String idOrLabel) {
    final key = idOrLabel.trim().toLowerCase();
    _communityPools.removeWhere(
      (c) => c.id.toLowerCase() == key || c.label.toLowerCase() == key,
    );
    if (_communityPools.isEmpty) {
      _communityPools.addAll(_defaultCommunityPools);
    }
    _saveAdminSettings();
    notifyListeners();
  }

  bool get isBroadcastEnabled => broadcastEnabled;

  static const defaultBroadcastMessage =
      'Zero-commission weekend offer active!';

  void setBroadcast({required bool enabled, String? message}) {
    if (message != null) {
      final trimmed = message.trim();
      if (trimmed.isNotEmpty) {
        broadcastMessage = trimmed;
      }
    }
    if (enabled && broadcastMessage.trim().isEmpty) {
      broadcastMessage = defaultBroadcastMessage;
    }
    broadcastEnabled = enabled && broadcastMessage.trim().isNotEmpty;
    _saveAdminSettings();
    notifyListeners();
  }

  void dismissBroadcast() {
    if (!broadcastEnabled) return;
    broadcastEnabled = false;
    _saveAdminSettings();
    notifyListeners();
  }

  void markFuelVoucherFulfilled(String id) {
    final i = _fuelVouchers.indexWhere((v) => v.id == id);
    if (i < 0) return;
    _fuelVouchers[i] = _fuelVouchers[i].copyWith(fulfilled: true);
    _saveAccountSettings();
    notifyListeners();
  }

  void markAdminTicketResolved(String id) {
    final i = _adminTickets.indexWhere((t) => t.id == id);
    if (i < 0) return;
    _adminTickets[i] = _adminTickets[i].copyWith(resolved: true);
    _saveAdminSettings();
    notifyListeners();
  }

  void _seedAdminTickets() {
    if (_adminTickets.isNotEmpty) return;
    final now = DateTime.now();
    _adminTickets.addAll([
      AdminSupportTicket(
        id: 'tix_01',
        title: 'Payment stuck · Instant Book',
        body: 'User reports wallet debit without boarding pass.',
        kind: 'support',
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      AdminSupportTicket(
        id: 'tix_02',
        title: 'SOS ping · Delhi NCR',
        body: 'Demo SOS from passenger on Noida → Delhi route.',
        kind: 'sos',
        createdAt: now.subtract(const Duration(hours: 1)),
      ),
      AdminSupportTicket(
        id: 'tix_03',
        title: 'KYC review request',
        body: 'Govt ID OCR mismatch — needs manual check.',
        kind: 'support',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ]);
  }

  Future<void> loadAdminSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_adminSettingsKey);
      if (raw == null || raw.isEmpty) {
        _saveAdminSettings();
        return;
      }
      final map = jsonDecode(raw);
      if (map is! Map) return;
      adminPin = (map['adminPin'] as String?)?.trim().isNotEmpty == true
          ? (map['adminPin'] as String).trim()
          : '2026';
      referralCode = (map['referralCode'] as String?)?.trim().isNotEmpty == true
          ? (map['referralCode'] as String).trim().toUpperCase()
          : referralCode;
      referralRewardInr =
          (map['referralRewardInr'] as num?)?.toInt() ?? referralRewardInr;
      broadcastEnabled = map['broadcastEnabled'] as bool? ?? false;
      broadcastMessage = (map['broadcastMessage'] as String?) ?? '';
      _boostedRideIds
        ..clear()
        ..addAll(
          ((map['boostedRideIds'] as List?) ?? const [])
              .whereType<String>()
              .where((e) => e.isNotEmpty),
        );
      _boostedRequestIds
        ..clear()
        ..addAll(
          ((map['boostedRequestIds'] as List?) ?? const [])
              .whereType<String>()
              .where((e) => e.isNotEmpty),
        );
      final pools = ((map['communityPools'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => CommunityPool.fromJson(Map<String, dynamic>.from(e)))
          .where((c) => c.label.isNotEmpty)
          .toList();
      if (pools.isNotEmpty) {
        _communityPools
          ..clear()
          ..addAll(pools);
      }
      final tickets = ((map['adminTickets'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => AdminSupportTicket.fromJson(Map<String, dynamic>.from(e)))
          .where((t) => t.id.isNotEmpty)
          .toList();
      if (tickets.isNotEmpty) {
        _adminTickets
          ..clear()
          ..addAll(tickets);
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveAdminSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _adminSettingsKey,
        jsonEncode({
          'adminPin': adminPin,
          'referralCode': referralCode,
          'referralRewardInr': referralRewardInr,
          'broadcastEnabled': broadcastEnabled,
          'broadcastMessage': broadcastMessage,
          'boostedRideIds': _boostedRideIds.toList(growable: false),
          'boostedRequestIds': _boostedRequestIds.toList(growable: false),
          'communityPools':
              _communityPools.map((c) => c.toJson()).toList(growable: false),
          'adminTickets':
              _adminTickets.map((t) => t.toJson()).toList(growable: false),
        }),
      );
    } catch (_) {}
  }


  Future<void> loadAccountSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_accountSettingsKey);
      if (raw == null) {
        _sosContacts
          ..clear()
          ..addAll(const [
            SosContact(id: 's1', name: 'Mom', phone: '+91 9876542101'),
            SosContact(id: 's2', name: 'Bestie Priya', phone: '+91 9876548842'),
          ]);
        walletBalanceInr = 500;
        walletPoints = 500;
        _seedWallet();
        await _saveAccountSettings();
        notifyListeners();
        return;
      }
      final map = jsonDecode(raw);
      if (map is! Map) return;

      maskedCalling = map['maskedCalling'] as bool? ?? true;
      womenOnlyDefault = map['womenOnlyDefault'] as bool? ?? false;
      autoShareLiveTrip = map['autoShareLiveTrip'] as bool? ?? true;
      darkMode = map['darkMode'] as bool? ?? false;
      floatingVoiceEnabled = map['floatingVoiceEnabled'] as bool? ?? false;
      AppColors.bind(darkMode ? Brightness.dark : Brightness.light);
      appLanguage = (map['appLanguage'] as String?) ?? 'English (India)';
      notifyPush = map['notifyPush'] as bool? ?? true;
      notifyEmail = map['notifyEmail'] as bool? ?? true;
      notifySms = map['notifySms'] as bool? ?? false;
      homeLabel = (map['homeLabel'] as String?) ?? homeLabel;
      homeCity = (map['homeCity'] as String?) ?? homeCity;
      officeLabel = (map['officeLabel'] as String?) ?? officeLabel;
      officeCity = (map['officeCity'] as String?) ?? officeCity;
      walletBalanceInr = (map['walletBalanceInr'] as num?)?.toInt() ?? 500;
      walletPoints = (map['walletPoints'] as num?)?.toInt() ?? walletBalanceInr;

      _sosContacts
        ..clear()
        ..addAll(
          ((map['sosContacts'] as List?) ?? const [])
              .whereType<Map>()
              .map((e) => SosContact.fromJson(Map<String, dynamic>.from(e)))
              .where((c) => c.id.isNotEmpty),
        );
      _paymentMethods
        ..clear()
        ..addAll(
          ((map['paymentMethods'] as List?) ?? const [])
              .whereType<Map>()
              .map((e) => PaymentMethod.fromJson(Map<String, dynamic>.from(e)))
              .where((m) => m.label.isNotEmpty),
        );
      _fuelVouchers
        ..clear()
        ..addAll(
          ((map['fuelVouchers'] as List?) ?? const [])
              .whereType<Map>()
              .map((e) => FuelVoucher.fromJson(Map<String, dynamic>.from(e)))
              .where((v) => v.code.isNotEmpty),
        );
      _walletTxns
        ..clear()
        ..addAll(
          ((map['walletTxns'] as List?) ?? const [])
              .whereType<Map>()
              .map((e) => WalletTxn.fromJson(Map<String, dynamic>.from(e)))
              .where((t) => t.id.isNotEmpty),
        );
      _alerts
        ..clear()
        ..addAll(
          ((map['alerts'] as List?) ?? const [])
              .whereType<Map>()
              .map((e) => RideAlert.fromJson(Map<String, dynamic>.from(e)))
              .where((a) => a.id.isNotEmpty),
        );
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveAccountSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _accountSettingsKey,
        jsonEncode({
          'maskedCalling': maskedCalling,
          'womenOnlyDefault': womenOnlyDefault,
          'autoShareLiveTrip': autoShareLiveTrip,
          'darkMode': darkMode,
          'floatingVoiceEnabled': floatingVoiceEnabled,
          'appLanguage': appLanguage,
          'notifyPush': notifyPush,
          'notifyEmail': notifyEmail,
          'notifySms': notifySms,
          'homeLabel': homeLabel,
          'homeCity': homeCity,
          'officeLabel': officeLabel,
          'officeCity': officeCity,
          'walletBalanceInr': walletBalanceInr,
          'walletPoints': walletPoints,
          'sosContacts':
              _sosContacts.map((c) => c.toJson()).toList(growable: false),
          'paymentMethods':
              _paymentMethods.map((m) => m.toJson()).toList(growable: false),
          'fuelVouchers':
              _fuelVouchers.map((v) => v.toJson()).toList(growable: false),
          'walletTxns':
              _walletTxns.map((t) => t.toJson()).toList(growable: false),
          'alerts': _alerts.map((a) => a.toJson()).toList(growable: false),
        }),
      );
    } catch (_) {}
  }

  /// Clears persisted account + profile prefs (Close account).
  Future<void> clearAllPersistedUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } catch (_) {}
    profileName = _defaultUserName;
    profileBio = _defaultUserBio;
    profileImagePath = null;
    verifiedGovtId = false;
    verifiedWorkEmail = false;
    verifiedPhoneSelfie = false;
    verifiedRc = false;
    travelPreferences = Set<String>.from(_defaultVibePreferences);
    _joinedCommunities.clear();
    _commuteBuddies.clear();
    _reviews.clear();
    ratingsReceivedCount = 0;
    ratingsGivenCount = 0;
    _favoriteDriverIds.clear();
    _garage.clear();
    _sosContacts.clear();
    _paymentMethods.clear();
    _fuelVouchers.clear();
    _walletTxns.clear();
    _alerts.clear();
    maskedCalling = true;
    womenOnlyDefault = false;
    autoShareLiveTrip = true;
    darkMode = false;
    floatingVoiceEnabled = false;
    appLanguage = 'English (India)';
    notifyPush = true;
    notifyEmail = true;
    notifySms = false;
    walletBalanceInr = 500;
    walletPoints = 500;
    homeLabel = 'Home · Dwarka Sec 21';
    homeCity = 'Delhi';
    officeLabel = 'Office · Infosys Noida';
    officeCity = 'Noida';
    shellIndex = 0;
    yourRidesTabIndex = 0;
    _hiddenRideRequestIds.clear();
    _rideRequests.removeWhere((r) => r.postedByMe);
    notifyListeners();
  }

  void sendMessage(String threadId, String text) {
    final i = _threads.indexWhere((t) => t.id == threadId);
    if (i == -1 || text.trim().isEmpty) return;
    final thread = _threads[i];
    final updated = [
      ...thread.messages,
      ChatMessage(
        id: _uuid.v4(),
        text: text.trim(),
        fromMe: true,
        sentAt: DateTime.now(),
      ),
    ];
    _threads[i] = thread.copyWith(messages: updated, unread: 0);
    notifyListeners();
  }

  void markThreadRead(String threadId) {
    final i = _threads.indexWhere((t) => t.id == threadId);
    if (i == -1) return;
    _threads[i] = _threads[i].copyWith(unread: 0);
    notifyListeners();
  }

  void setSearch({
    String? from,
    String? to,
    DateTime? date,
    int? passengers,
  }) {
    final f = from?.trim();
    final t = to?.trim();
    searchFrom = (f == null || f.isEmpty) ? null : f;
    searchTo = (t == null || t.isEmpty) ? null : t;
    if (date != null) {
      searchDate = DateTime(date.year, date.month, date.day);
    }
    if (passengers != null) searchPassengers = passengers;
    notifyListeners();
  }

  /// Persist requests, hides, shell tab, and booking statuses across restarts.
  Future<void> _persistRideSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _rideSessionKey,
        jsonEncode({
          'requests': _rideRequests
              .where((r) => r.postedByMe)
              .map((r) => r.toJson())
              .toList(growable: false),
          'marketplaceRequests': _rideRequests
              .where((r) => !r.postedByMe)
              .map((r) => r.toJson())
              .toList(growable: false),
          'hiddenRequestIds': _hiddenRideRequestIds.toList(growable: false),
          'seededMarketplace': true,
          'shellIndex': shellIndex,
          'yourRidesTabIndex': yourRidesTabIndex,
          'bookingStatus': {
            for (final p in _passes) p.bookingId: p.status.name,
          },
        }),
      );
    } catch (_) {}
  }

  Future<void> loadRideSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_rideSessionKey);

      if (raw == null || raw.isEmpty) {
        // First launch only — show demo open requests once.
        _seedRideRequests();
        await _persistRideSession();
        notifyListeners();
        return;
      }

      final map = jsonDecode(raw);
      if (map is! Map) {
        _seedRideRequests();
        await _persistRideSession();
        notifyListeners();
        return;
      }

      final savedRequests = ((map['requests'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => RideRequest.fromJson(Map<String, dynamic>.from(e)))
          .where((r) => r.id.isNotEmpty && r.postedByMe)
          .toList(growable: false);

      for (final saved in savedRequests) {
        final i = _rideRequests.indexWhere((r) => r.id == saved.id);
        if (i >= 0) {
          _rideRequests[i] = saved;
        } else {
          _rideRequests.insert(0, saved);
        }
      }

      // Restore marketplace (non-mine) requests — never re-seed after first run.
      _rideRequests.removeWhere((r) => !r.postedByMe);
      final market = ((map['marketplaceRequests'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => RideRequest.fromJson(Map<String, dynamic>.from(e)))
          .where((r) => r.id.isNotEmpty)
          .toList(growable: false);
      final seededBefore = map['seededMarketplace'] as bool? ?? false;
      if (market.isNotEmpty) {
        _rideRequests.addAll(market);
      } else if (!seededBefore) {
        _seedRideRequests();
      }

      _hiddenRideRequestIds
        ..clear()
        ..addAll(
          ((map['hiddenRequestIds'] as List?) ?? const [])
              .whereType<String>()
              .where((id) => id.isNotEmpty),
        );

      final savedShell = (map['shellIndex'] as num?)?.toInt();
      if (savedShell != null && savedShell >= 0 && savedShell <= 4) {
        shellIndex = savedShell;
      }
      final savedRidesTab = (map['yourRidesTabIndex'] as num?)?.toInt();
      if (savedRidesTab != null) {
        yourRidesTabIndex = savedRidesTab.clamp(0, 1);
      }

      final statusMap = map['bookingStatus'];
      if (statusMap is Map) {
        for (final entry in statusMap.entries) {
          final bookingId = entry.key.toString();
          final statusName = entry.value?.toString() ?? '';
          BookingStatus? status;
          for (final s in BookingStatus.values) {
            if (s.name == statusName) {
              status = s;
              break;
            }
          }
          if (status == null) continue;
          final pi = _passes.indexWhere((p) => p.bookingId == bookingId);
          if (pi < 0) continue;
          _passes[pi] = _passes[pi].copyWith(status: status);
        }
      }

      // Align request cards with booking lifecycle (OTP hide / Past move).
      for (final p in _passes) {
        if (p.status == BookingStatus.completed) {
          _syncRideRequestWithBooking(p.bookingId, 'completed');
        } else if (p.status == BookingStatus.inProgress) {
          _syncRideRequestWithBooking(p.bookingId, 'ongoing');
        } else if (p.status == BookingStatus.cancelled) {
          _syncRideRequestWithBooking(p.bookingId, 'cancelled');
        }
      }
      await _persistRideSession();
      notifyListeners();
    } catch (_) {
      _seedRideRequests();
      notifyListeners();
    }
  }
}
