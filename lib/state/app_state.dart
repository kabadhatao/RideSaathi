import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/mock_rides.dart';
import '../models/ride_model.dart';

class AppState extends ChangeNotifier {
  AppState() {
    _rides = createMockRides();
    _seedInbox();
  }

  final _uuid = const Uuid();
  final _rng = Random();

  late List<RideModel> _rides;
  final List<BookedPass> _passes = [];
  final List<RideAlert> _alerts = [];
  final List<ChatThread> _threads = [];

  String? searchFrom;
  String? searchTo;
  DateTime? searchDate;
  int searchPassengers = 1;
  /// 'all' | 'car' | 'bike'
  String vehicleFilter = 'all';

  /// Shell bottom-nav tab index (0 Explore … 4 Profile).
  int shellIndex = 0;

  // Profile · About you
  String profileName = 'Rahul';
  String profileBio = 'Delhi NCR · weekend trips · playlist > silence';
  Set<String> travelPreferences = {
    'AC On',
    'Good Playlist',
    'No Smoking',
  };

  // Profile · Vehicle
  String? vehicleModel;
  String? vehicleColor;
  String? vehiclePlate;

  bool get hasVehicle =>
      (vehicleModel?.isNotEmpty ?? false) &&
      (vehiclePlate?.isNotEmpty ?? false);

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
  }) {
    vehicleModel = model.trim();
    vehicleColor = color.trim();
    vehiclePlate = plate.trim().toUpperCase();
    notifyListeners();
  }

  void clearVehicle() {
    vehicleModel = null;
    vehicleColor = null;
    vehiclePlate = null;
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
    if (filter != 'all' && filter != 'car' && filter != 'bike') return;
    if (vehicleFilter == filter) return;
    vehicleFilter = filter;
    notifyListeners();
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
    String? vehicleType,
  }) {
    final typeFilter = vehicleType ?? vehicleFilter;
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
      final seatsOk = ride.seatsAvailable >= passengers;
      final typeOk = typeFilter == 'all' || ride.vehicleType == typeFilter;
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
          seatsOk &&
          typeOk &&
          dateOk;
    }).toList();

    if (lowestPrice) {
      results.sort((a, b) => a.priceInr.compareTo(b.priceInr));
    } else {
      results.sort((a, b) => a.departureTime.compareTo(b.departureTime));
    }
    return results;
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
                ? 'Booking confirmed! Pickup PIN ${pass.pickupPin}'
                : 'Request sent — waiting for driver approval.',
            fromMe: false,
            sentAt: DateTime.now(),
          ),
        ],
      ),
    );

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
  }) {
    final isBike = vehicleType == 'bike';
    final seats = isBike ? 1 : seatsTotal;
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
      durationLabel: '~${(priceInr / (isBike ? 80 : 120)).clamp(1, 10).toStringAsFixed(0)}h',
      distanceKm: (priceInr * (isBike ? 0.35 : 0.55)).roundToDouble(),
      driverNote: driverNote,
      publishedByMe: true,
      vehicleType: isBike ? 'bike' : 'car',
      helmetProvided: isBike && helmetProvided,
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
