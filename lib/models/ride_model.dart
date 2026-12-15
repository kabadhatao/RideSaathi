enum BookingStatus { pending, confirmed, inProgress, completed, cancelled }

class RideModel {
  final String id;
  final String driverName;
  final String driverInitials;
  final double rating;
  final int tripsCompleted;
  final String carModel;
  final String carColor;
  final String plateNumber;
  final String fromCity;
  final String toCity;
  final String fromPoint;
  final String toPoint;
  final DateTime departureTime;
  final int priceInr;
  final int seatsAvailable;
  final int seatsTotal;
  final List<String> vibeTags;
  final bool isVerified;
  final bool womenOnly;
  final bool instantBook;
  final String durationLabel;
  final double distanceKm;
  final String driverNote;
  final List<Review> reviews;
  final bool publishedByMe;
  /// 'car' | 'bike'
  final String vehicleType;
  final bool helmetProvided;
  /// Route match percentage (0–100)
  final int matchPercent;
  /// Pickup walking distance in metres
  final int walkingDistanceM;
  final String? companyName;
  final bool corporateVerified;
  final bool isRecurring;
  final List<String> stopovers;
  final bool prefersMusic;
  final bool noSmoking;
  final bool petsAllowed;
  final bool acOn;
  /// 'S' | 'M' | 'L'
  final String luggageSize;
  final bool dlRcVerified;
  final String? communityPool;
  /// 'commute' | 'onetime'
  final String tripMode;

  const RideModel({
    required this.id,
    required this.driverName,
    required this.driverInitials,
    required this.rating,
    required this.tripsCompleted,
    required this.carModel,
    required this.carColor,
    required this.plateNumber,
    required this.fromCity,
    required this.toCity,
    required this.fromPoint,
    required this.toPoint,
    required this.departureTime,
    required this.priceInr,
    required this.seatsAvailable,
    required this.seatsTotal,
    required this.vibeTags,
    required this.isVerified,
    required this.womenOnly,
    required this.instantBook,
    required this.durationLabel,
    required this.distanceKm,
    this.driverNote = '',
    this.reviews = const [],
    this.publishedByMe = false,
    this.vehicleType = 'car',
    this.helmetProvided = false,
    this.matchPercent = 85,
    this.walkingDistanceM = 250,
    this.companyName,
    this.corporateVerified = false,
    this.isRecurring = false,
    this.stopovers = const [],
    this.prefersMusic = true,
    this.noSmoking = true,
    this.petsAllowed = false,
    this.acOn = true,
    this.luggageSize = 'M',
    this.dlRcVerified = true,
    this.communityPool,
    this.tripMode = 'onetime',
  });

  bool get isBike => vehicleType == 'bike';
  bool get isCar => vehicleType == 'car';
  bool get isInstant => instantBook;

  /// Fare shown as ₹ (Points) — 1 point ≈ ₹1 mock.
  int get pricePoints => priceInr;

  String get stopoversLabel =>
      stopovers.isEmpty ? '' : 'Via ${stopovers.join(', ')}';

  RideModel copyWith({
    String? id,
    String? driverName,
    String? driverInitials,
    double? rating,
    int? tripsCompleted,
    String? carModel,
    String? carColor,
    String? plateNumber,
    String? fromCity,
    String? toCity,
    String? fromPoint,
    String? toPoint,
    DateTime? departureTime,
    int? priceInr,
    int? seatsAvailable,
    int? seatsTotal,
    List<String>? vibeTags,
    bool? isVerified,
    bool? womenOnly,
    bool? instantBook,
    String? durationLabel,
    double? distanceKm,
    String? driverNote,
    List<Review>? reviews,
    bool? publishedByMe,
    String? vehicleType,
    bool? helmetProvided,
    int? matchPercent,
    int? walkingDistanceM,
    String? companyName,
    bool? corporateVerified,
    bool? isRecurring,
    List<String>? stopovers,
    bool? prefersMusic,
    bool? noSmoking,
    bool? petsAllowed,
    bool? acOn,
    String? luggageSize,
    bool? dlRcVerified,
    String? communityPool,
    String? tripMode,
  }) {
    return RideModel(
      id: id ?? this.id,
      driverName: driverName ?? this.driverName,
      driverInitials: driverInitials ?? this.driverInitials,
      rating: rating ?? this.rating,
      tripsCompleted: tripsCompleted ?? this.tripsCompleted,
      carModel: carModel ?? this.carModel,
      carColor: carColor ?? this.carColor,
      plateNumber: plateNumber ?? this.plateNumber,
      fromCity: fromCity ?? this.fromCity,
      toCity: toCity ?? this.toCity,
      fromPoint: fromPoint ?? this.fromPoint,
      toPoint: toPoint ?? this.toPoint,
      departureTime: departureTime ?? this.departureTime,
      priceInr: priceInr ?? this.priceInr,
      seatsAvailable: seatsAvailable ?? this.seatsAvailable,
      seatsTotal: seatsTotal ?? this.seatsTotal,
      vibeTags: vibeTags ?? this.vibeTags,
      isVerified: isVerified ?? this.isVerified,
      womenOnly: womenOnly ?? this.womenOnly,
      instantBook: instantBook ?? this.instantBook,
      durationLabel: durationLabel ?? this.durationLabel,
      distanceKm: distanceKm ?? this.distanceKm,
      driverNote: driverNote ?? this.driverNote,
      reviews: reviews ?? this.reviews,
      publishedByMe: publishedByMe ?? this.publishedByMe,
      vehicleType: vehicleType ?? this.vehicleType,
      helmetProvided: helmetProvided ?? this.helmetProvided,
      matchPercent: matchPercent ?? this.matchPercent,
      walkingDistanceM: walkingDistanceM ?? this.walkingDistanceM,
      companyName: companyName ?? this.companyName,
      corporateVerified: corporateVerified ?? this.corporateVerified,
      isRecurring: isRecurring ?? this.isRecurring,
      stopovers: stopovers ?? this.stopovers,
      prefersMusic: prefersMusic ?? this.prefersMusic,
      noSmoking: noSmoking ?? this.noSmoking,
      petsAllowed: petsAllowed ?? this.petsAllowed,
      acOn: acOn ?? this.acOn,
      luggageSize: luggageSize ?? this.luggageSize,
      dlRcVerified: dlRcVerified ?? this.dlRcVerified,
      communityPool: communityPool ?? this.communityPool,
      tripMode: tripMode ?? this.tripMode,
    );
  }
}

class BookedPass {
  final String bookingId;
  final RideModel ride;
  final int seatsBooked;
  final int totalInr;
  final String pickupPin;
  final DateTime bookedAt;
  final BookingStatus status;
  final bool asPassenger;
  /// Passenger display name at booking time (for driver view).
  final String passengerName;
  /// e.g. "Cancelled by driver" — shown on passenger tab when applicable.
  final String? cancellationReason;

  const BookedPass({
    required this.bookingId,
    required this.ride,
    required this.seatsBooked,
    required this.totalInr,
    required this.pickupPin,
    required this.bookedAt,
    this.status = BookingStatus.confirmed,
    this.asPassenger = true,
    this.passengerName = 'Passenger',
    this.cancellationReason,
  });

  /// 4-digit Ride Start OTP (same as pickup PIN).
  String get rideStartOtp => pickupPin;

  BookedPass copyWith({
    BookingStatus? status,
    RideModel? ride,
    String? passengerName,
    String? cancellationReason,
    bool clearCancellationReason = false,
  }) {
    return BookedPass(
      bookingId: bookingId,
      ride: ride ?? this.ride,
      seatsBooked: seatsBooked,
      totalInr: totalInr,
      pickupPin: pickupPin,
      bookedAt: bookedAt,
      status: status ?? this.status,
      asPassenger: asPassenger,
      passengerName: passengerName ?? this.passengerName,
      cancellationReason: clearCancellationReason
          ? null
          : (cancellationReason ?? this.cancellationReason),
    );
  }

  /// Active boardings stay "upcoming" until completed/cancelled — even if the
  /// requested departure window has already passed (common for Morning slots).
  bool get isUpcoming =>
      status == BookingStatus.pending ||
      status == BookingStatus.confirmed ||
      status == BookingStatus.inProgress;

  bool get isLive => status == BookingStatus.inProgress;
  bool get canVerifyPin => status == BookingStatus.confirmed;
  bool get canMarkSuccessful => status == BookingStatus.inProgress;
}

class Review {
  final String author;
  final double rating;
  final String comment;
  final String whenLabel;

  const Review({
    required this.author,
    required this.rating,
    required this.comment,
    required this.whenLabel,
  });
}

/// Profile-owned rating entry (received or given), persisted locally.
class ReviewModel {
  final String id;
  final String author;
  final double rating;
  final String comment;
  final String whenLabel;
  /// true = someone rated me; false = I rated someone.
  final bool isReceived;
  final DateTime createdAt;

  const ReviewModel({
    required this.id,
    required this.author,
    required this.rating,
    required this.comment,
    required this.whenLabel,
    required this.isReceived,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'author': author,
        'rating': rating,
        'comment': comment,
        'whenLabel': whenLabel,
        'isReceived': isReceived,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: (json['id'] as String?) ?? '',
      author: (json['author'] as String?) ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      comment: (json['comment'] as String?) ?? '',
      whenLabel: (json['whenLabel'] as String?) ?? '',
      isReceived: json['isReceived'] as bool? ?? true,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class RideAlert {
  final String id;
  final String fromCity;
  final String toCity;
  final DateTime date;
  final int passengers;
  final DateTime createdAt;

  const RideAlert({
    required this.id,
    required this.fromCity,
    required this.toCity,
    required this.date,
    required this.passengers,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'fromCity': fromCity,
        'toCity': toCity,
        'date': date.toIso8601String(),
        'passengers': passengers,
        'createdAt': createdAt.toIso8601String(),
      };

  factory RideAlert.fromJson(Map<String, dynamic> json) {
    return RideAlert(
      id: (json['id'] as String?) ?? '',
      fromCity: (json['fromCity'] as String?) ?? '',
      toCity: (json['toCity'] as String?) ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      passengers: (json['passengers'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class ChatMessage {
  final String id;
  final String text;
  final bool fromMe;
  final DateTime sentAt;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.fromMe,
    required this.sentAt,
  });
}

class ChatThread {
  final String id;
  final String peerName;
  final String peerInitials;
  final String rideLabel;
  final String bookingId;
  final List<ChatMessage> messages;
  final int unread;

  const ChatThread({
    required this.id,
    required this.peerName,
    required this.peerInitials,
    required this.rideLabel,
    required this.bookingId,
    required this.messages,
    this.unread = 0,
  });

  ChatThread copyWith({
    List<ChatMessage>? messages,
    int? unread,
  }) {
    return ChatThread(
      id: id,
      peerName: peerName,
      peerInitials: peerInitials,
      rideLabel: rideLabel,
      bookingId: bookingId,
      messages: messages ?? this.messages,
      unread: unread ?? this.unread,
    );
  }

  String get lastPreview =>
      messages.isEmpty ? 'Say hi 👋' : messages.last.text;
}

class PopularRoute {
  final String from;
  final String to;
  final String emoji;
  final String label;

  const PopularRoute({
    required this.from,
    required this.to,
    required this.emoji,
    required this.label,
  });
}

class WalletTxn {
  final String id;
  final String title;
  final int amountInr;
  final DateTime at;
  final bool isCredit;

  const WalletTxn({
    required this.id,
    required this.title,
    required this.amountInr,
    required this.at,
    required this.isCredit,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amountInr': amountInr,
        'at': at.toIso8601String(),
        'isCredit': isCredit,
      };

  factory WalletTxn.fromJson(Map<String, dynamic> json) {
    return WalletTxn(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      amountInr: (json['amountInr'] as num?)?.toInt() ?? 0,
      at: DateTime.tryParse(json['at'] as String? ?? '') ?? DateTime.now(),
      isCredit: json['isCredit'] as bool? ?? true,
    );
  }
}

/// Passenger broadcast asking drivers for a seat on a route.
class RideRequest {
  final String id;
  final String fromCity;
  final String toCity;
  final DateTime date;
  /// flexible | morning | afternoon | evening
  final String timeWindow;
  final int seats;
  /// all | car | bike
  final String vehiclePref;
  final int? maxBudget;
  final String note;
  /// active | accepted | ongoing | completed | cancelled
  final String status;
  final DateTime createdAt;
  final String? acceptedVehicleName;
  /// car | bike
  final String? acceptedVehicleType;
  final int? acceptedFare;
  final String? acceptedTime;
  final String? acceptedDriverName;
  /// Ride Start OTP created when a driver accepts (shown to passenger).
  final String? acceptedPickupPin;
  final String? acceptedBookingId;
  /// False for seeded marketplace samples (driver tab only).
  final bool postedByMe;

  const RideRequest({
    required this.id,
    required this.fromCity,
    required this.toCity,
    required this.date,
    this.timeWindow = 'flexible',
    required this.seats,
    this.vehiclePref = 'all',
    this.maxBudget,
    this.note = '',
    this.status = 'active',
    required this.createdAt,
    this.acceptedVehicleName,
    this.acceptedVehicleType,
    this.acceptedFare,
    this.acceptedTime,
    this.acceptedDriverName,
    this.acceptedPickupPin,
    this.acceptedBookingId,
    this.postedByMe = true,
  });

  /// Back-compat alias used by older call sites.
  DateTime get when => date;

  bool get isActive => status == 'active';
  bool get isAccepted => status == 'accepted';
  bool get isOngoing => status == 'ongoing';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';

  /// Still shown under "Your Ride Requests" (with OTP while accepted).
  bool get isOpenForPassenger =>
      isActive || isAccepted || isOngoing;

  String get timeWindowLabel => switch (timeWindow) {
        'morning' => 'Morning (6 AM–12 PM)',
        'afternoon' => 'Afternoon (12–5 PM)',
        'evening' => 'Evening (5–10 PM)',
        _ => 'Flexible',
      };

  String get vehiclePrefLabel => switch (vehiclePref) {
        'car' => 'Car',
        'bike' => 'Bike',
        _ => 'All',
      };

  String get acceptedVehicleTypeLabel =>
      (acceptedVehicleType ?? '').toLowerCase() == 'bike' ? 'Bike' : 'Car';

  RideRequest copyWith({
    String? status,
    String? acceptedVehicleName,
    String? acceptedVehicleType,
    int? acceptedFare,
    String? acceptedTime,
    String? acceptedDriverName,
    String? acceptedPickupPin,
    String? acceptedBookingId,
    bool? postedByMe,
  }) {
    return RideRequest(
      id: id,
      fromCity: fromCity,
      toCity: toCity,
      date: date,
      timeWindow: timeWindow,
      seats: seats,
      vehiclePref: vehiclePref,
      maxBudget: maxBudget,
      note: note,
      status: status ?? this.status,
      createdAt: createdAt,
      acceptedVehicleName: acceptedVehicleName ?? this.acceptedVehicleName,
      acceptedVehicleType: acceptedVehicleType ?? this.acceptedVehicleType,
      acceptedFare: acceptedFare ?? this.acceptedFare,
      acceptedTime: acceptedTime ?? this.acceptedTime,
      acceptedDriverName: acceptedDriverName ?? this.acceptedDriverName,
      acceptedPickupPin: acceptedPickupPin ?? this.acceptedPickupPin,
      acceptedBookingId: acceptedBookingId ?? this.acceptedBookingId,
      postedByMe: postedByMe ?? this.postedByMe,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fromCity': fromCity,
        'toCity': toCity,
        'date': date.toIso8601String(),
        'timeWindow': timeWindow,
        'seats': seats,
        'vehiclePref': vehiclePref,
        'maxBudget': maxBudget,
        'note': note,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
        'acceptedVehicleName': acceptedVehicleName,
        'acceptedVehicleType': acceptedVehicleType,
        'acceptedFare': acceptedFare,
        'acceptedTime': acceptedTime,
        'acceptedDriverName': acceptedDriverName,
        'acceptedPickupPin': acceptedPickupPin,
        'acceptedBookingId': acceptedBookingId,
        'postedByMe': postedByMe,
      };

  factory RideRequest.fromJson(Map<String, dynamic> json) {
    return RideRequest(
      id: (json['id'] as String?) ?? '',
      fromCity: (json['fromCity'] as String?) ?? '',
      toCity: (json['toCity'] as String?) ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      timeWindow: (json['timeWindow'] as String?) ?? 'flexible',
      seats: (json['seats'] as num?)?.toInt() ?? 1,
      vehiclePref: (json['vehiclePref'] as String?) ?? 'all',
      maxBudget: (json['maxBudget'] as num?)?.toInt(),
      note: (json['note'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'active',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      acceptedVehicleName: json['acceptedVehicleName'] as String?,
      acceptedVehicleType: json['acceptedVehicleType'] as String?,
      acceptedFare: (json['acceptedFare'] as num?)?.toInt(),
      acceptedTime: json['acceptedTime'] as String?,
      acceptedDriverName: json['acceptedDriverName'] as String?,
      acceptedPickupPin: json['acceptedPickupPin'] as String?,
      acceptedBookingId: json['acceptedBookingId'] as String?,
      postedByMe: json['postedByMe'] as bool? ?? true,
    );
  }
}

/// Alias matching product naming.
typedef RideRequestModel = RideRequest;

class CommunityPool {
  final String id;
  final String label;
  final String subtitle;
  /// business | school | favorite | park
  final String iconKey;
  final bool womenOnly;

  const CommunityPool({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.iconKey,
    this.womenOnly = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'subtitle': subtitle,
        'iconKey': iconKey,
        'womenOnly': womenOnly,
      };

  factory CommunityPool.fromJson(Map<String, dynamic> json) {
    return CommunityPool(
      id: (json['id'] as String?) ?? '',
      label: (json['label'] as String?) ?? '',
      subtitle: (json['subtitle'] as String?) ?? '',
      iconKey: (json['iconKey'] as String?) ?? 'business',
      womenOnly: json['womenOnly'] as bool? ?? false,
    );
  }
}

class AdminSupportTicket {
  final String id;
  final String title;
  final String body;
  final String kind; // support | sos
  final DateTime createdAt;
  final bool resolved;

  const AdminSupportTicket({
    required this.id,
    required this.title,
    required this.body,
    required this.kind,
    required this.createdAt,
    this.resolved = false,
  });

  AdminSupportTicket copyWith({bool? resolved}) {
    return AdminSupportTicket(
      id: id,
      title: title,
      body: body,
      kind: kind,
      createdAt: createdAt,
      resolved: resolved ?? this.resolved,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'kind': kind,
        'createdAt': createdAt.toIso8601String(),
        'resolved': resolved,
      };

  factory AdminSupportTicket.fromJson(Map<String, dynamic> json) {
    return AdminSupportTicket(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      kind: (json['kind'] as String?) ?? 'support',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      resolved: json['resolved'] as bool? ?? false,
    );
  }
}

class CommuteBuddy {
  final String driverId;
  final String name;
  final String initials;
  final String company;
  final double rating;
  final String routeLabel;

  const CommuteBuddy({
    required this.driverId,
    required this.name,
    required this.initials,
    required this.company,
    required this.rating,
    required this.routeLabel,
  });

  Map<String, dynamic> toJson() => {
        'driverId': driverId,
        'name': name,
        'initials': initials,
        'company': company,
        'rating': rating,
        'routeLabel': routeLabel,
      };

  factory CommuteBuddy.fromJson(Map<String, dynamic> json) {
    return CommuteBuddy(
      driverId: (json['driverId'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      initials: (json['initials'] as String?) ?? '',
      company: (json['company'] as String?) ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      routeLabel: (json['routeLabel'] as String?) ?? '',
    );
  }
}

class GarageVehicle {
  final String id;
  final String type; // car | bike
  final String model;
  final String color;
  final String plate;
  final bool helmetProvided;

  const GarageVehicle({
    required this.id,
    required this.type,
    required this.model,
    required this.color,
    required this.plate,
    this.helmetProvided = false,
  });

  bool get isBike => type == 'bike';

  /// Display name alias used in product copy.
  String get name => model;

  String get plateNumber => plate;

  String get extraInfo => helmetProvided ? 'Extra Helmet' : '';

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'name': model,
        'model': model,
        'color': color,
        'plateNumber': plate,
        'plate': plate,
        'extraInfo': extraInfo,
        'helmetProvided': helmetProvided,
      };

  factory GarageVehicle.fromJson(Map<String, dynamic> json) {
    final extra = (json['extraInfo'] as String?)?.toLowerCase() ?? '';
    return GarageVehicle(
      id: (json['id'] as String?) ?? '',
      type: ((json['type'] as String?) ?? 'car').trim().toLowerCase(),
      model: ((json['name'] ?? json['model'] ?? '') as String).trim(),
      color: ((json['color'] as String?) ?? '').trim(),
      plate: ((json['plateNumber'] ?? json['plate'] ?? '') as String).trim(),
      helmetProvided: json['helmetProvided'] as bool? ??
          extra.contains('helmet'),
    );
  }
}

class SosContact {
  final String id;
  final String name;
  final String phone;

  const SosContact({
    required this.id,
    required this.name,
    required this.phone,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
      };

  factory SosContact.fromJson(Map<String, dynamic> json) {
    return SosContact(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
    );
  }
}

class PaymentMethod {
  final String id;
  final String type; // upi | card | netbanking
  final String label;
  final bool isDefault;

  const PaymentMethod({
    required this.id,
    required this.type,
    required this.label,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'label': label,
        'isDefault': isDefault,
      };

  factory PaymentMethod.fromJson(Map<String, dynamic> json) {
    return PaymentMethod(
      id: (json['id'] as String?) ?? '',
      type: (json['type'] as String?) ?? 'upi',
      label: (json['label'] as String?) ?? '',
      isDefault: json['isDefault'] as bool? ?? false,
    );
  }
}

class FuelVoucher {
  final String id;
  final String brand; // IOCL | HPCL
  final String code;
  final int pointsSpent;
  final int valueInr;
  final DateTime createdAt;
  final bool fulfilled;

  const FuelVoucher({
    required this.id,
    required this.brand,
    required this.code,
    required this.pointsSpent,
    required this.valueInr,
    required this.createdAt,
    this.fulfilled = false,
  });

  FuelVoucher copyWith({bool? fulfilled}) {
    return FuelVoucher(
      id: id,
      brand: brand,
      code: code,
      pointsSpent: pointsSpent,
      valueInr: valueInr,
      createdAt: createdAt,
      fulfilled: fulfilled ?? this.fulfilled,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'brand': brand,
        'code': code,
        'pointsSpent': pointsSpent,
        'valueInr': valueInr,
        'createdAt': createdAt.toIso8601String(),
        'fulfilled': fulfilled,
      };

  factory FuelVoucher.fromJson(Map<String, dynamic> json) {
    return FuelVoucher(
      id: (json['id'] as String?) ?? '',
      brand: (json['brand'] as String?) ?? 'IOCL',
      code: (json['code'] as String?) ?? '',
      pointsSpent: (json['pointsSpent'] as num?)?.toInt() ?? 0,
      valueInr: (json['valueInr'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      fulfilled: json['fulfilled'] as bool? ?? false,
    );
  }
}
