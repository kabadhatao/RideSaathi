enum BookingStatus { confirmed, pending, cancelled }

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
  /// 'car' | 'bike' | 'cab'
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
  /// 'commute' | 'intercity'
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
    this.tripMode = 'intercity',
  });

  bool get isBike => vehicleType == 'bike';
  bool get isCab => vehicleType == 'cab';
  bool get isCar => vehicleType == 'car' || vehicleType == 'cab';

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

  const BookedPass({
    required this.bookingId,
    required this.ride,
    required this.seatsBooked,
    required this.totalInr,
    required this.pickupPin,
    required this.bookedAt,
    this.status = BookingStatus.confirmed,
    this.asPassenger = true,
  });

  /// 4-digit Ride Start OTP (same as pickup PIN).
  String get rideStartOtp => pickupPin;

  BookedPass copyWith({
    BookingStatus? status,
    RideModel? ride,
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
    );
  }

  bool get isUpcoming =>
      status != BookingStatus.cancelled &&
      ride.departureTime.isAfter(DateTime.now().subtract(const Duration(hours: 2)));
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
}

class RideRequest {
  final String id;
  final String fromCity;
  final String toCity;
  final DateTime when;
  final int seats;
  final String note;
  final DateTime createdAt;

  const RideRequest({
    required this.id,
    required this.fromCity,
    required this.toCity,
    required this.when,
    required this.seats,
    required this.note,
    required this.createdAt,
  });
}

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
}
