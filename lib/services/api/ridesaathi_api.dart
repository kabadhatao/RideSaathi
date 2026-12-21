import '../../models/ride_model.dart';
import 'api_client.dart';
import 'api_mappers.dart';

/// Typed wrapper over the RideSaathi REST API (see `backend/README.md`).
class RideSaathiApi {
  RideSaathiApi([ApiClient? client]) : _c = client ?? ApiClient.instance;

  /// App-wide shared instance.
  static final RideSaathiApi instance = RideSaathiApi();

  final ApiClient _c;

  ApiClient get client => _c;
  ApiUser? currentUser;

  // ---- health / auth -------------------------------------------------------

  /// Returns true when the server and its database are both up.
  Future<bool> health() async {
    final json = await _c.get('/health');
    return json['status'] == 'ok';
  }

  Future<ApiUser> register({
    required String name,
    required String phone,
    required String password,
    String? email,
  }) async {
    final json = await _c.post('/api/auth/register', body: {
      'name': name,
      'phone': phone,
      'password': password,
      if (email != null && email.isNotEmpty) 'email': email,
    });
    return _storeSession(json);
  }

  Future<ApiUser> login({
    required String phone,
    required String password,
  }) async {
    final json = await _c.post('/api/auth/login', body: {
      'phone': phone,
      'password': password,
    });
    return _storeSession(json);
  }

  Future<ApiUser?> restoreSession() async {
    await _c.load();
    if (!_c.isLoggedIn) return null;
    try {
      final json = await _c.get('/api/auth/me');
      currentUser = ApiUser.fromJson(json['user'] as Map<String, dynamic>);
      return currentUser;
    } on ApiException catch (e) {
      if (e.isUnauthorized) return null;
      rethrow;
    }
  }

  Future<void> logout() async {
    currentUser = null;
    await _c.setToken(null);
  }

  Future<ApiUser> _storeSession(Map<String, dynamic> json) async {
    await _c.setToken(json['token'] as String);
    currentUser = ApiUser.fromJson(json['user'] as Map<String, dynamic>);
    return currentUser!;
  }

  // ---- rides ---------------------------------------------------------------

  Future<List<RideModel>> searchRides({
    String? from,
    String? to,
    DateTime? date,
    int? seats,
    String? vehicleType,
    bool? womenOnly,
    bool? instantBook,
    int? maxPrice,
    String sort = 'time',
  }) async {
    final json = await _c.get('/api/rides', query: {
      'from': from,
      'to': to,
      'date': date == null ? null : _ymd(date),
      'seats': seats,
      'vehicleType': vehicleType == 'all' ? null : vehicleType,
      'womenOnly': womenOnly,
      'instantBook': instantBook,
      'maxPrice': maxPrice,
      'sort': sort,
    });
    return _rides(json['rides']);
  }

  Future<List<RideModel>> myPublishedRides() async {
    final json = await _c.get('/api/rides/mine');
    return _rides(json['rides']);
  }

  Future<RideModel> publishRide({
    required String fromCity,
    required String toCity,
    required DateTime departureTime,
    required int priceInr,
    required int seatsTotal,
    String fromPoint = '',
    String toPoint = '',
    String vehicleType = 'car',
    String carModel = '',
    String carColor = '',
    String plateNumber = '',
    bool helmetProvided = false,
    List<String> vibeTags = const [],
    bool womenOnly = false,
    bool instantBook = false,
    double distanceKm = 0,
    String durationLabel = '',
    String driverNote = '',
  }) async {
    final json = await _c.post('/api/rides', body: {
      'fromCity': fromCity,
      'toCity': toCity,
      'fromPoint': fromPoint,
      'toPoint': toPoint,
      'departureTime': departureTime.toUtc().toIso8601String(),
      'priceInr': priceInr,
      'seatsTotal': seatsTotal,
      'vehicleType': vehicleType,
      'carModel': carModel,
      'carColor': carColor,
      'plateNumber': plateNumber,
      'helmetProvided': helmetProvided,
      'vibeTags': vibeTags,
      'womenOnly': womenOnly,
      'instantBook': instantBook,
      'distanceKm': distanceKm,
      'durationLabel': durationLabel,
      'driverNote': driverNote,
    });
    return rideFromApi(
      json['ride'] as Map<String, dynamic>,
      currentUserId: currentUser?.id,
    );
  }

  /// Driver lifecycle: `live`, `completed` or `cancelled`.
  Future<RideModel> updateRideStatus(String rideId, String status) async {
    final json =
        await _c.patch('/api/rides/$rideId/status', body: {'status': status});
    return rideFromApi(
      json['ride'] as Map<String, dynamic>,
      currentUserId: currentUser?.id,
    );
  }

  // ---- bookings ------------------------------------------------------------

  Future<BookedPass> bookRide(String rideId, {int seats = 1}) async {
    final json = await _c
        .post('/api/bookings', body: {'rideId': rideId, 'seats': seats});
    return bookingFromApi(
      json['booking'] as Map<String, dynamic>,
      asPassenger: true,
      currentUserId: currentUser?.id,
    );
  }

  Future<List<BookedPass>> myBookings() async {
    final json = await _c.get('/api/bookings/mine');
    return _bookings(json['bookings'], asPassenger: true);
  }

  Future<List<BookedPass>> bookingsOnMyRides() async {
    final json = await _c.get('/api/bookings/as-driver');
    return _bookings(json['bookings'], asPassenger: false);
  }

  Future<BookedPass> cancelBooking(String bookingId, {String? reason}) async {
    final json = await _c.post('/api/bookings/$bookingId/cancel', body: {
      if (reason != null && reason.trim().length >= 2) 'reason': reason.trim(),
    });
    return bookingFromApi(
      json['booking'] as Map<String, dynamic>,
      asPassenger: true,
      currentUserId: currentUser?.id,
    );
  }

  /// Driver verifies the passenger's 4-digit pickup PIN.
  Future<BookedPass> verifyPickupPin(String bookingId, String pin) async {
    final json = await _c
        .post('/api/bookings/$bookingId/verify-pin', body: {'pin': pin});
    return bookingFromApi(
      json['booking'] as Map<String, dynamic>,
      asPassenger: false,
      currentUserId: currentUser?.id,
    );
  }

  // ---- passenger ride requests --------------------------------------------

  Future<RideRequest> postRideRequest({
    required String fromCity,
    required String toCity,
    required DateTime date,
    String timeWindow = 'flexible',
    int seats = 1,
    String vehiclePref = 'all',
    int? maxBudget,
    String note = '',
  }) async {
    final json = await _c.post('/api/ride-requests', body: {
      'fromCity': fromCity,
      'toCity': toCity,
      'date': _ymd(date),
      'timeWindow': timeWindow,
      'seats': seats,
      'vehiclePref': vehiclePref == 'all' ? 'any' : vehiclePref,
      'maxBudget': ?maxBudget,
      'note': note,
    });
    return rideRequestFromApi(
      json['request'] as Map<String, dynamic>,
      currentUserId: currentUser?.id,
    );
  }

  Future<List<RideRequest>> openRideRequests({String? from, String? to}) async {
    final json =
        await _c.get('/api/ride-requests/open', query: {'from': from, 'to': to});
    return _requests(json['requests']);
  }

  Future<List<RideRequest>> myRideRequests() async {
    final json = await _c.get('/api/ride-requests/mine');
    return _requests(json['requests']);
  }

  /// Driver accepts [requestId] using one of their own published rides.
  Future<RideRequest> acceptRideRequest(
    String requestId, {
    required String rideId,
  }) async {
    final json = await _c
        .post('/api/ride-requests/$requestId/accept', body: {'rideId': rideId});
    return rideRequestFromApi(
      json['request'] as Map<String, dynamic>,
      currentUserId: currentUser?.id,
    );
  }

  Future<RideRequest> cancelRideRequest(String requestId) async {
    final json = await _c.post('/api/ride-requests/$requestId/cancel');
    return rideRequestFromApi(
      json['request'] as Map<String, dynamic>,
      currentUserId: currentUser?.id,
    );
  }

  // ---- reviews -------------------------------------------------------------

  Future<void> submitReview({
    required String bookingId,
    required int rating,
    String comment = '',
  }) async {
    await _c.post('/api/reviews', body: {
      'bookingId': bookingId,
      'rating': rating,
      'comment': comment,
    });
  }

  // ---- helpers -------------------------------------------------------------

  List<RideModel> _rides(dynamic raw) => ((raw as List?) ?? const [])
      .map((e) => rideFromApi(
            (e as Map).cast<String, dynamic>(),
            currentUserId: currentUser?.id,
          ))
      .toList();

  List<BookedPass> _bookings(dynamic raw, {required bool asPassenger}) =>
      ((raw as List?) ?? const [])
          .map((e) => bookingFromApi(
                (e as Map).cast<String, dynamic>(),
                asPassenger: asPassenger,
                currentUserId: currentUser?.id,
              ))
          .toList();

  List<RideRequest> _requests(dynamic raw) => ((raw as List?) ?? const [])
      .map((e) => rideRequestFromApi(
            (e as Map).cast<String, dynamic>(),
            currentUserId: currentUser?.id,
          ))
      .toList();

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
