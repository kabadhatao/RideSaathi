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
  /// 'car' or 'bike'
  final String vehicleType;
  final bool helmetProvided;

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
  });

  bool get isBike => vehicleType == 'bike';
  bool get isCar => !isBike;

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
