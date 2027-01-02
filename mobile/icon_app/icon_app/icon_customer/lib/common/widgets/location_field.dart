import '../../state/market_state.dart';

/// Selected area + radius returned by the location picker.
class LocationChoice {
  final MarketPlace? place;
  final double radiusKm;
  const LocationChoice(this.place, this.radiusKm);

  /// No distance filter at all.
  static const anywhere = LocationChoice(null, MarketState.defaultRadiusKm);
}
