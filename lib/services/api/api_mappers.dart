import '../../models/ride_model.dart';

/// JSON (from the Node API) → existing Flutter models.

String _initials(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

DateTime _date(dynamic v) =>
    DateTime.tryParse('${v ?? ''}')?.toLocal() ?? DateTime.now();

int _int(dynamic v, [int fallback = 0]) =>
    v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? fallback;

double _double(dynamic v, [double fallback = 0]) =>
    v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? fallback;

BookingStatus bookingStatusFromApi(String? s) => switch (s) {
      'pending' => BookingStatus.pending,
      'in_progress' => BookingStatus.inProgress,
      'completed' => BookingStatus.completed,
      'cancelled' => BookingStatus.cancelled,
      _ => BookingStatus.confirmed,
    };

RideModel rideFromApi(Map<String, dynamic> j, {String? currentUserId}) {
  final driverName = (j['driverName'] as String?) ?? 'Driver';
  return RideModel(
    id: '${j['id']}',
    driverName: driverName,
    driverInitials: _initials(driverName),
    rating: _double(j['driverRating'], 5),
    tripsCompleted: _int(j['driverTripsCompleted']),
    carModel: (j['carModel'] as String?) ?? '',
    carColor: (j['carColor'] as String?) ?? '',
    plateNumber: (j['plateNumber'] as String?) ?? '',
    fromCity: (j['fromCity'] as String?) ?? '',
    toCity: (j['toCity'] as String?) ?? '',
    fromPoint: (j['fromPoint'] as String?) ?? '',
    toPoint: (j['toPoint'] as String?) ?? '',
    departureTime: _date(j['departureTime']),
    priceInr: _int(j['priceInr']),
    seatsAvailable: _int(j['seatsAvailable']),
    seatsTotal: _int(j['seatsTotal'], 1),
    vibeTags: ((j['vibeTags'] as List?) ?? const []).map((e) => '$e').toList(),
    isVerified: j['driverVerified'] == true,
    womenOnly: j['womenOnly'] == true,
    instantBook: j['instantBook'] == true,
    durationLabel: (j['durationLabel'] as String?) ?? '',
    distanceKm: _double(j['distanceKm']),
    driverNote: (j['driverNote'] as String?) ?? '',
    publishedByMe: currentUserId != null && j['driverId'] == currentUserId,
    vehicleType: (j['vehicleType'] as String?) ?? 'car',
    helmetProvided: j['helmetProvided'] == true,
  );
}

/// [asPassenger] is true for `/bookings/mine`, false for `/bookings/as-driver`.
BookedPass bookingFromApi(
  Map<String, dynamic> j, {
  required bool asPassenger,
  String? currentUserId,
}) {
  final ride = (j['ride'] as Map?)?.cast<String, dynamic>() ?? const {};
  final rideJson = <String, dynamic>{
    ...ride,
    'id': ride['id'] ?? j['rideId'],
    'seatsTotal': j['seats'],
    'seatsAvailable': 0,
    'priceInr': _int(j['seats'], 1) > 0
        ? _int(j['totalInr']) ~/ _int(j['seats'], 1)
        : _int(j['totalInr']),
  };
  return BookedPass(
    bookingId: '${j['id']}',
    ride: rideFromApi(rideJson, currentUserId: currentUserId),
    seatsBooked: _int(j['seats'], 1),
    totalInr: _int(j['totalInr']),
    // Server hides the PIN from drivers.
    pickupPin: (j['pickupPin'] as String?) ?? '',
    bookedAt: _date(j['createdAt']),
    status: bookingStatusFromApi(j['status'] as String?),
    asPassenger: asPassenger,
    passengerName: (j['passengerName'] as String?) ?? 'Passenger',
    cancellationReason: j['cancellationReason'] as String?,
  );
}

RideRequest rideRequestFromApi(
  Map<String, dynamic> j, {
  String? currentUserId,
}) {
  final apiStatus = (j['status'] as String?) ?? 'open';
  final status = switch (apiStatus) {
    'open' => 'active',
    _ => apiStatus, // accepted | completed | cancelled
  };
  final pref = (j['vehiclePref'] as String?) ?? 'any';
  return RideRequest(
    id: '${j['id']}',
    fromCity: (j['fromCity'] as String?) ?? '',
    toCity: (j['toCity'] as String?) ?? '',
    date: _date(j['date']),
    timeWindow: (j['timeWindow'] as String?)?.isNotEmpty == true
        ? j['timeWindow'] as String
        : 'flexible',
    seats: _int(j['seats'], 1),
    vehiclePref: pref == 'any' ? 'all' : pref,
    maxBudget: j['maxBudget'] == null ? null : _int(j['maxBudget']),
    note: (j['note'] as String?) ?? '',
    status: status,
    createdAt: _date(j['createdAt']),
    acceptedDriverName: j['acceptedDriverName'] as String?,
    acceptedPickupPin: j['acceptedPickupPin'] as String?,
    acceptedBookingId: j['acceptedBookingId'] as String?,
    postedByMe: currentUserId == null || j['passengerId'] == currentUserId,
  );
}

class ApiUser {
  const ApiUser({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.rating = 5,
    this.tripsCompleted = 0,
    this.isVerified = false,
    this.role = 'user',
  });

  final String id;
  final String name;
  final String phone;
  final String? email;
  final double rating;
  final int tripsCompleted;
  final bool isVerified;
  final String role;

  factory ApiUser.fromJson(Map<String, dynamic> j) => ApiUser(
        id: '${j['id']}',
        name: (j['name'] as String?) ?? '',
        phone: (j['phone'] as String?) ?? '',
        email: j['email'] as String?,
        rating: _double(j['rating'], 5),
        tripsCompleted: _int(j['tripsCompleted']),
        isVerified: j['isVerified'] == true,
        role: (j['role'] as String?) ?? 'user',
      );
}
