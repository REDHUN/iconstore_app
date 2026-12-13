import 'package:flutter_test/flutter_test.dart';
import 'package:icon_customer/common/widgets/marketplace_widgets.dart';

/// The link behind the Directions button on a marketplace card.
///
/// It replaced a button labelled "Chat" that opened the listing — the same
/// thing the button beside it did, under a name for a feature the app does
/// not have.
void main() {
  group('directions to a listing', () {
    test('coordinates are used when the listing carries them', () {
      final uri = marketplaceDirectionsUri({
        'lat': 9.4981,
        'lng': 76.3388,
        'city': 'Alapuzha',
      });

      expect(uri, isNotNull);
      expect(uri!.host, 'www.google.com');
      expect(uri.path, '/maps/dir/');
      expect(uri.queryParameters['api'], '1');
      // Coordinates beat the town name: they are the more precise of the two.
      expect(uri.queryParameters['destination'], '9.4981,76.3388');
      // No origin, so the maps app starts from wherever the buyer is and the
      // app never has to ask for their location to offer this.
      expect(uri.queryParameters.containsKey('origin'), isFalse);
    });

    test('the town is the fallback when there are no coordinates', () {
      final uri = marketplaceDirectionsUri({'city': 'Alapuzha'});
      expect(uri?.queryParameters['destination'], 'Alapuzha');
    });

    test('a town with a space survives the round trip', () {
      final uri = marketplaceDirectionsUri({'city': 'New Delhi'});
      expect(uri?.queryParameters['destination'], 'New Delhi');
      // Form-encoded, which is what a query string takes and what Maps reads.
      expect(uri.toString(), contains('destination=New+Delhi'));
    });

    test('a listing with no place at all gets no link', () {
      // The card drops the button rather than showing a dead one.
      expect(marketplaceDirectionsUri({'city': ''}), isNull);
      expect(marketplaceDirectionsUri({}), isNull);
      expect(marketplaceDirectionsUri({'lat': 9.4981}), isNull);
    });
  });
}
