import 'dart:async';

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Fast visit stamp for enroute, onsite, and start day.
///
/// A best-accuracy GPS fix plus an unbounded address lookup is what makes
/// "Fetching location" sit on screen. A recent phone fix is used immediately,
/// a new fix is capped, and the address lookup is capped too.
class VisitLocation {
  static const _freshFix = Duration(seconds: 90);
  static const _fixLimit = Duration(seconds: 5);
  static const _addressLimit = Duration(seconds: 3);

  static Future<({String? location, String? address})> fetch() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      return (location: null, address: null);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return (location: null, address: null);
    }

    final position = await _position();
    if (position == null) {
      return (location: null, address: null);
    }

    final location =
        'Latitude: ${position.latitude}, Longitude: ${position.longitude}';
    final address = await _address(position) ?? location;
    return (location: location, address: address);
  }

  static Future<Position?> _position() async {
    Position? last;
    try {
      last = await Geolocator.getLastKnownPosition();
    } catch (_) {}

    if (last != null && _isFresh(last)) {
      return last;
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: _fixLimit,
        ),
      );
    } on TimeoutException {
      return last;
    } catch (_) {
      return last;
    }
  }

  static bool _isFresh(Position position) {
    final age = DateTime.now().difference(position.timestamp);
    return !age.isNegative &&
        age <= _freshFix &&
        position.accuracy > 0 &&
        position.accuracy <= 300;
  }

  static Future<String?> _address(Position position) async {
    try {
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      ).timeout(_addressLimit);
      if (placemarks.isEmpty) return null;
      final place = placemarks.first;
      final parts = <String>[
        if (place.street?.trim().isNotEmpty == true) place.street!.trim(),
        if (place.subLocality?.trim().isNotEmpty == true)
          place.subLocality!.trim(),
        if (place.locality?.trim().isNotEmpty == true) place.locality!.trim(),
        if (place.postalCode?.trim().isNotEmpty == true)
          place.postalCode!.trim(),
        if (place.country?.trim().isNotEmpty == true) place.country!.trim(),
      ];
      if (parts.isEmpty) return null;
      return parts.join(', ');
    } catch (_) {
      return null;
    }
  }
}
