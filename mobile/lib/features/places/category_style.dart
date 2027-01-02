import 'package:flutter/material.dart';

/// Icon and colour of each place kind, shared by chips, lists and map pins.
const categoryStyle = <String, (IconData, Color)>{
  'hospital': (Icons.local_hospital, Color(0xFFE5484D)),
  'police': (Icons.local_police, Color(0xFF3A5BC7)),
  'fire': (Icons.local_fire_department, Color(0xFFE8590C)),
  'atm': (Icons.atm, Color(0xFF6A5AE0)),
  'bank': (Icons.account_balance, Color(0xFF5746AF)),
  'pharmacy': (Icons.medication, Color(0xFF2E9E5B)),
  'clinic': (Icons.medical_services, Color(0xFF12A594)),
  'food': (Icons.restaurant, Color(0xFFF76B15)),
  'fuel': (Icons.local_gas_station, Color(0xFF47607A)),
  'shop': (Icons.shopping_cart, Color(0xFF978365)),
  'grocery': (Icons.local_grocery_store, Color(0xFF7D8B37)),
  'market': (Icons.storefront, Color(0xFFAD5700)),
  'mall': (Icons.local_mall, Color(0xFFAB4ABA)),
  'sight': (Icons.photo_camera, Color(0xFFD9488F)),
  'park': (Icons.park, Color(0xFF30A46C)),
  'hotel': (Icons.hotel, Color(0xFFD6409F)),
  'bus': (Icons.directions_bus, Color(0xFF0B6E99)),
  'station': (Icons.train, Color(0xFF8E4EC6)),
  'launch': (Icons.directions_boat, Color(0xFF0090FF)),
  'prayer': (Icons.temple_hindu, Color(0xFFC2590A)),
  'school': (Icons.school, Color(0xFF00749E)),
  'toilet': (Icons.wc, Color(0xFF60646C)),
  'post': (Icons.local_post_office, Color(0xFFCE2C31)),
  'parking': (Icons.local_parking, Color(0xFF0D74CE)),
};

(IconData, Color) styleOf(String kind) =>
    categoryStyle[kind] ?? (Icons.place, const Color(0xFF0B6E99));
