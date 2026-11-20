enum ReservationStatus {
  pending,
  confirmed,
  cancelled,
  completed;

  String get value => name.toUpperCase();

  static ReservationStatus fromValue(String? v) =>
      ReservationStatus.values.firstWhere(
            (s) => s.value == v,
        orElse: () => ReservationStatus.pending,
      );
}