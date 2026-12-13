import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/mock_rides.dart';
import '../models/ride_model.dart';

class AppState extends ChangeNotifier {
  AppState() {
    _rides = createMockRides();
    _seedInbox();
    _seedWallet();
    _seedDemoBooking();
  }

  final _uuid = const Uuid();
  final _rng = Random();

  late List<RideModel> _rides;
  final List<BookedPass> _passes = [];
  final List<RideAlert> _alerts = [];
  final List<ChatThread> _threads = [];
  final List<WalletTxn> _walletTxns = [];
  final List<RideRequest> _rideRequests = [];
  final Set<String> _favoriteDriverIds = {};
  final List<CommuteBuddy> _commuteBuddies = [
    const CommuteBuddy(
      driverId: 'ride_01',
      name: 'Aarav Mehta',
      initials: 'AM',
      company: 'Infosys',
      rating: 4.9,
      routeLabel: 'Dwarka → Noida',
    ),
    const CommuteBuddy(
      driverId: 'bike_01',
      name: 'Vikram Yadav',
      initials: 'VY',
      company: 'Infosys',
      rating: 4.86,
      routeLabel: 'Hauz Khas → Cyber Hub',
    ),
  ];

  String? searchFrom;
  String? searchTo;
  DateTime? searchDate;
  int searchPassengers = 1;
  /// 'all' | 'car' | 'bike' | 'cab'
  String vehicleFilter = 'all';
  /// 'commute' | 'intercity'
  String tripMode = 'commute';
  String? communityFilter;
  bool autoMatchEnabled = false;

  /// Shell bottom-nav tab index (0 Explore … 4 Profile).
  int shellIndex = 0;

  // Profile · About you
  String profileName = 'Rahul';
  String profileBio = 'Delhi NCR · weekend trips · playlist > silence';
  String profileCompany = 'Infosys';
  int trustScore = 96;
  String profileBadge = 'Verified Pro';
  Set<String> travelPreferences = {
    'Music',
    'Chattiness',
    'No Smoking',
    'AC On',
  };
  bool verifiedGovtId = false;
  bool verifiedWorkEmail = true;
  bool verifiedPhoneSelfie = false;
  bool verifiedRc = false;
  int reviewsReceived = 12;
  int reviewsGiven = 8;
  final List<String> joinedCommunities = [
    'Cyber Hub',
    'DU North Campus',
    'Infosys Noida',
  ];
  final List<GarageVehicle> _garage = [
    const GarageVehicle(
      id: 'gv1',
      type: 'car',
      model: 'Swift Dzire',
      color: 'Pearl White',
      plate: 'DL 8C AA 2190',
    ),
    const GarageVehicle(
      id: 'gv2',
      type: 'bike',
      model: 'Royal Enfield Classic 350',
      color: 'Desert Storm',
      plate: 'DL 6S BK 2145',
      helmetProvided: true,
    ),
  ];

  // Commute shortcuts
  String homeLabel = 'Home · Dwarka Sec 21';
  String homeCity = 'Delhi';
  String officeLabel = 'Office · Infosys Noida';
  String officeCity = 'Noida';

  // Profile · Vehicle (legacy single + garage)
  String? vehicleModel = 'Swift Dzire';
  String? vehicleColor = 'Pearl White';
  String? vehiclePlate = 'DL 8C AA 2190';

  // Account · safety & prefs
  bool maskedCalling = true;
  bool womenOnlyDefault = false;
  bool autoShareLiveTrip = true;
  bool darkMode = false;
  String referralCode = 'SAATHI100';
  final List<SosContact> _sosContacts = [
    const SosContact(id: 's1', name: 'Mom', phone: '+91 98XXXX2101'),
    const SosContact(id: 's2', name: 'Bestie Priya', phone: '+91 98XXXX8842'),
  ];

  // Wallet
  int walletBalanceInr = 1250;
  int get walletPoints => walletBalanceInr;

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

  static const communityPools = [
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

  bool get hasVehicle =>
      _garage.isNotEmpty ||
      ((vehicleModel?.isNotEmpty ?? false) &&
          (vehiclePlate?.isNotEmpty ?? false));

  List<GarageVehicle> get garage => List.unmodifiable(_garage);
  List<SosContact> get sosContacts => List.unmodifiable(_sosContacts);
  List<WalletTxn> get walletTxns => List.unmodifiable(_walletTxns);
  List<RideRequest> get rideRequests => List.unmodifiable(_rideRequests);
  List<CommuteBuddy> get commuteBuddies => List.unmodifiable(_commuteBuddies);
  Set<String> get favoriteDriverIds => Set.unmodifiable(_favoriteDriverIds);

  int get verificationCount =>
      [verifiedGovtId, verifiedWorkEmail, verifiedPhoneSelfie, verifiedRc]
          .where((v) => v)
          .length;

  void setShellIndex(int index) {
    if (index < 0 || index > 4 || shellIndex == index) return;
    shellIndex = index;
    notifyListeners();
  }

  void updateProfile({String? name, String? bio}) {
    if (name != null) profileName = name.trim().isEmpty ? profileName : name.trim();
    if (bio != null) profileBio = bio.trim();
    notifyListeners();
  }

  void setTravelPreferences(Set<String> prefs) {
    travelPreferences = Set<String>.from(prefs);
    notifyListeners();
  }

  void toggleTravelPreference(String pref) {
    if (travelPreferences.contains(pref)) {
      travelPreferences.remove(pref);
    } else {
      travelPreferences.add(pref);
    }
    notifyListeners();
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
    notifyListeners();
  }

  void addGarageVehicle(GarageVehicle vehicle) {
    _garage.add(vehicle);
    vehicleModel = vehicle.model;
    vehicleColor = vehicle.color;
    vehiclePlate = vehicle.plate;
    notifyListeners();
  }

  void removeGarageVehicle(String id) {
    _garage.removeWhere((v) => v.id == id);
    if (_garage.isEmpty) {
      vehicleModel = null;
      vehicleColor = null;
      vehiclePlate = null;
    } else {
      final last = _garage.last;
      vehicleModel = last.model;
      vehicleColor = last.color;
      vehiclePlate = last.plate;
    }
    notifyListeners();
  }

  void clearVehicle() {
    _garage.clear();
    vehicleModel = null;
    vehicleColor = null;
    vehiclePlate = null;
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
    trustScore = (70 + verificationCount * 7).clamp(70, 99);
    if (verificationCount >= 3) profileBadge = 'Ambassador';
    notifyListeners();
  }

  void setMaskedCalling(bool v) {
    maskedCalling = v;
    notifyListeners();
  }

  void setWomenOnlyDefault(bool v) {
    womenOnlyDefault = v;
    notifyListeners();
  }

  void setAutoShareLiveTrip(bool v) {
    autoShareLiveTrip = v;
    notifyListeners();
  }

  void setDarkMode(bool v) {
    darkMode = v;
    notifyListeners();
  }

  void addSosContact(String name, String phone) {
    if (name.trim().isEmpty || phone.trim().isEmpty) return;
    _sosContacts.add(
      SosContact(
        id: _uuid.v4().substring(0, 6),
        name: name.trim(),
        phone: phone.trim(),
      ),
    );
    notifyListeners();
  }

  void removeSosContact(String id) {
    _sosContacts.removeWhere((c) => c.id == id);
    notifyListeners();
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
      .where((p) => p.asPassenger && !p.isUpcoming)
      .toList();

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
        filter != 'cab') {
      return;
    }
    if (vehicleFilter == filter) return;
    vehicleFilter = filter;
    notifyListeners();
  }

  void setTripMode(String mode) {
    if (mode != 'commute' && mode != 'intercity') return;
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
    notifyListeners();
  }

  void postRideRequest({
    required String fromCity,
    required String toCity,
    required DateTime when,
    required int seats,
    String note = '',
  }) {
    _rideRequests.insert(
      0,
      RideRequest(
        id: _uuid.v4().substring(0, 8),
        fromCity: fromCity,
        toCity: toCity,
        when: when,
        seats: seats,
        note: note,
        createdAt: DateTime.now(),
      ),
    );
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
    var results = _rides.where((ride) {
      final fromOk = from == null ||
          from.isEmpty ||
          ride.fromCity.toLowerCase().contains(from.toLowerCase());
      final toOk = to == null ||
          to.isEmpty ||
          ride.toCity.toLowerCase().contains(to.toLowerCase());
      final verifiedOk = !verifiedOnly || ride.isVerified;
      final womenOk = !womenOnly || ride.womenOnly;
      final instantOk = !instantBook || ride.instantBook;
      final companyOk = !sameCompany ||
          (ride.corporateVerified &&
              (ride.companyName?.toLowerCase() ==
                  profileCompany.toLowerCase()));
      final seatsOk = ride.seatsAvailable >= passengers;
      final typeOk = typeFilter == 'all' || ride.vehicleType == typeFilter;
      final modeOk = ride.tripMode == modeFilter ||
          (modeFilter == 'commute' && ride.distanceKm <= 80) ||
          (modeFilter == 'intercity' && ride.distanceKm > 80);
      final communityOk = pool == null ||
          pool.isEmpty ||
          ride.communityPool == pool ||
          (pool == 'pink' && ride.womenOnly) ||
          (pool == 'it_park' && ride.corporateVerified);
      final dateOk = date == null ||
          (ride.departureTime.year == date.year &&
              ride.departureTime.month == date.month &&
              ride.departureTime.day == date.day) ||
          ride.departureTime.isAfter(date.subtract(const Duration(hours: 12)));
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

  BookedPass bookRide(RideModel ride, int seats) {
    final index = _rides.indexWhere((r) => r.id == ride.id);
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

    final pin = (1000 + _rng.nextInt(9000)).toString();
    final pass = BookedPass(
      bookingId: _uuid.v4().substring(0, 8).toUpperCase(),
      ride: isInstant ? _rides[index] : current,
      seatsBooked: seats,
      totalInr: current.priceInr * seats,
      pickupPin: pin,
      bookedAt: DateTime.now(),
      status: isInstant ? BookingStatus.confirmed : BookingStatus.pending,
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

  void cancelBooking(String bookingId) {
    final i = _passes.indexWhere((p) => p.bookingId == bookingId);
    if (i == -1) return;
    final pass = _passes[i];
    if (pass.status == BookingStatus.cancelled) return;

    if (pass.status == BookingStatus.confirmed) {
      final ri = _rides.indexWhere((r) => r.id == pass.ride.id);
      if (ri != -1) {
        _rides[ri] = _rides[ri].copyWith(
          seatsAvailable: _rides[ri].seatsAvailable + pass.seatsBooked,
        );
      }
    }

    _passes[i] = pass.copyWith(status: BookingStatus.cancelled);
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
    final isBike = vehicleType == 'bike';
    final seats = isBike ? 1 : seatsTotal;
    final dist = distanceKm ?? (priceInr * (isBike ? 0.35 : 0.55)).roundToDouble();
    final mode = dist <= 80 ? 'commute' : 'intercity';
    final ride = RideModel(
      id: 'ride_${_uuid.v4().substring(0, 6)}',
      driverName: 'You',
      driverInitials: 'YO',
      rating: 5.0,
      tripsCompleted: 1,
      carModel: carModel,
      carColor: carColor,
      plateNumber: 'NEW · PENDING',
      fromCity: fromCity,
      toCity: toCity,
      fromPoint: fromPoint,
      toPoint: toPoint,
      departureTime: departureTime,
      priceInr: priceInr,
      seatsAvailable: seats,
      seatsTotal: seats,
      vibeTags: vibeTags,
      isVerified: true,
      womenOnly: womenOnly,
      instantBook: instantBook,
      durationLabel: '~${(dist / (isBike ? 35 : 55)).clamp(0.5, 12).toStringAsFixed(1)}h',
      distanceKm: dist,
      driverNote: driverNote,
      publishedByMe: true,
      vehicleType: isBike ? 'bike' : (vehicleType == 'cab' ? 'cab' : 'car'),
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
    notifyListeners();
  }

  void removeAlert(String id) {
    _alerts.removeWhere((a) => a.id == id);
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
    searchFrom = from;
    searchTo = to;
    if (date != null) searchDate = date;
    if (passengers != null) searchPassengers = passengers;
    notifyListeners();
  }
}
