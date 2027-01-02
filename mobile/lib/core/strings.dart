import 'package:flutter/foundation.dart';

class Strings {
  const Strings(this.bn);
  final bool bn;

  String _t(String b, String e) => bn ? b : e;

  String get slogan => _t('প্রতিটি পথের সঙ্গী', 'Your companion on every journey');
  String get hint => _t('চেপে ধরুন', 'Long-press');
  String get radius => _t('কত দূরে থাকতে জাগাব', 'Wake me within');
  String get start => _t('অ্যালার্ম চালু করুন', 'Start alarm');
  String get stop => _t('বন্ধ করুন', 'Stop');
  String get clear => _t('বাতিল', 'Clear');
  String get remaining => _t('বাকি দূরত্ব', 'Distance left');
  String get arrived => _t('গন্তব্য এসে গেছে!', 'You have arrived!');
  String get snooze => _t('২ মিনিট পরে', 'Snooze 2 min');
  String get test => _t('অ্যালার্ম পরীক্ষা', 'Test alarm');
  String get help => _t('ব্যাকগ্রাউন্ডে চালু রাখতে', 'Keep it running');
  String get helpBody => _t(
      'Xiaomi/Redmi ফোনে Settings > Apps > NavIQ-এ যান:\n'
          '১. Autostart চালু\n২. Battery saver: No restrictions\n'
          '৩. Other permissions: Show on Lock screen ও pop-up window অনুমতি\n'
          'যাত্রার সময় Recent apps থেকে NavIQ সরাবেন না।',
      'On Xiaomi/Redmi open Settings > Apps > NavIQ:\n'
          '1. Enable Autostart\n2. Battery saver: No restrictions\n'
          '3. Other permissions: allow Show on Lock screen and pop-ups\n'
          'Do not swipe NavIQ away from Recent apps during a trip.');
  String get locationOff =>
      _t('ফোনের Location চালু করুন', 'Turn on Location');
  String get denied =>
      _t('অবস্থানের অনুমতি দিন', 'Allow location access');
  String get tracking => _t('NavIQ আপনার যাত্রা দেখছে', 'NavIQ is tracking your trip');

  String get search => _t('জায়গা খুঁজুন', 'Search places');
  String get noResults => _t('কিছু পাওয়া যায়নি', 'Nothing found');
  String get savedResults => _t('নেট নেই, আগের সেভ করা ফল', 'Offline: saved results');
  String get networkError => _t('ইন্টারনেট সংযোগ দেখুন', 'Check your connection');
  String get offline => _t('অফলাইন ম্যাপ', 'Offline maps');
  String get downloadArea => _t('স্ক্রিনের এলাকা নামান', 'Download this area');
  String get zoomIn => _t('এলাকা বড়, আরও জুম করুন', 'Area too large, zoom in');
  String get downloaded => _t('নামানো হয়েছে', 'Downloaded');
  String get downloadFailed => _t('হয়নি, আবার চেষ্টা করুন', 'Failed, try again');
  String get noFix => _t('অবস্থান পাওয়া যাচ্ছে না', 'Cannot get your location');

  String get satellite => _t('স্যাটেলাইট ভিউ', 'Satellite view');
  String get emergency => _t('জরুরি নম্বর', 'Emergency numbers');

  String get view3d => _t('থ্রিডি দৃশ্য', '3D view');
  String get live => _t('লাইভ ট্র্যাকিং', 'Live tracking');
  String get kmh => _t('কিমি/ঘণ্টা', 'km/h');
  String get menu => _t('মেনু', 'Menu');
  String get about => _t('অ্যাপ পরিচিতি', 'About');
  String get developer => _t('ডেভেলপার', 'Developer');
  String get checkUpdate => _t('আপডেট দেখুন', 'Check update');
  String get updateReady => _t('নতুন আপডেট', 'New update');
  String get updateNow => _t('আপডেট করুন', 'Update');
  String get install => _t('ইনস্টল করুন', 'Install');
  String get later => _t('পরে', 'Later');
  String get downloading => _t('নামছে…', 'Downloading…');
  String get upToDate => _t('কোনো নতুন আপডেট নেই', 'No new update');
  String get allowInstall => _t(
      'NavIQ-কে অ্যাপ ইনস্টলের অনুমতি দিয়ে ফিরে এসে আবার চাপুন',
      'Allow NavIQ to install apps, then come back and press again');

  String get mapSection => _t('ম্যাপ', 'Map');
  String get toolsSection => _t('টুলস', 'Tools');
  String get destination => _t('গন্তব্য', 'Destination');
  String get saveTrack => _t('ট্র্যাক সেভ', 'Save track');
  String get saved => _t('সেভ হয়েছে', 'Saved');
  String get saveFailed => _t('সেভ হয়নি', 'Could not save');

  String get layers => _t('লেয়ার', 'Layers');
  String get railLayer => _t('রেলপথ', 'Railways');
  String get seaLayer => _t('নৌপথ', 'Waterways');
  String get reportLayer => _t('লাইভ রিপোর্ট', 'Live reports');
  String get report => _t('রিপোর্ট করুন', 'Report');
  String get sent => _t('রিপোর্ট পাঠানো হয়েছে', 'Report sent');
  String get sendFailed => _t('পাঠানো যায়নি', 'Could not send');
  String get street => _t('রাস্তার ছবি', 'Street view');
  String get transit => _t('বাস-ট্রেন (Google Maps)', 'Transit (Google Maps)');
  String get share => _t('শেয়ার', 'Share');

  String get route => _t('রাস্তা দেখুন', 'Directions');
  String get routeFailed => _t('রাস্তা পাওয়া গেল না', 'Could not get a route');

  String weather(String kind) => switch (kind) {
        'clear' => _t('পরিষ্কার আকাশ', 'Clear'),
        'cloud' => _t('মেঘলা', 'Cloudy'),
        'fog' => _t('কুয়াশা', 'Fog'),
        'storm' => _t('ঝড়-বজ্রপাত', 'Thunderstorm'),
        'snow' => _t('তুষারপাত', 'Snow'),
        _ => _t('বৃষ্টি', 'Rain'),
      };

  String get weatherTitle => _t('আবহাওয়া', 'Weather');
  String get liveShare => _t('লাইভ লোকেশন শেয়ার', 'Share live location');
  String get liveOn => _t('লাইভ শেয়ার চলছে', 'Sharing live');
  String get myLocation => _t('আমার অবস্থান', 'My location');
  String get shareFailed => _t('শেয়ার করা গেল না, নেট দেখুন', 'Could not share, check internet');
  String get shareEnded => _t('লাইভ শেয়ার শেষ হয়েছে', 'Live sharing ended');
  String get sosContact => _t('জরুরি যোগাযোগের নম্বর', 'Emergency contact number');

  String category(String key) {
    const names = {
      'hospital': ('হাসপাতাল', 'Hospitals'),
      'pharmacy': ('ফার্মেসি', 'Pharmacies'),
      'police': ('থানা', 'Police'),
      'atm': ('এটিএম', 'ATMs'),
      'bank': ('ব্যাংক', 'Banks'),
      'food': ('রেস্টুরেন্ট', 'Restaurants'),
      'fuel': ('পাম্প', 'Fuel'),
      'shop': ('সুপারশপ', 'Supermarkets'),
      'park': ('পার্ক', 'Parks'),
      'sight': ('দর্শনীয় স্থান', 'Attractions'),
      'station': ('রেল স্টেশন', 'Railway stations'),
      'bus': ('বাস স্ট্যান্ড', 'Bus stations'),
      'launch': ('লঞ্চ ঘাট', 'Launch ghats'),
      'hotel': ('হোটেল', 'Hotels'),
      'prayer': ('উপাসনালয়', 'Places of worship'),
      'school': ('স্কুল', 'Schools'),
      'fire': ('ফায়ার স্টেশন', 'Fire stations'),
      'clinic': ('ক্লিনিক', 'Clinics'),
      'market': ('বাজার', 'Markets'),
      'grocery': ('মুদি দোকান', 'Groceries'),
      'mall': ('শপিং মল', 'Malls'),
      'toilet': ('টয়লেট', 'Toilets'),
      'post': ('ডাকঘর', 'Post offices'),
      'parking': ('পার্কিং', 'Parking'),
    };
    final name = names[key];
    return name == null ? key : _t(name.$1, name.$2);
  }
}

final appStrings = ValueNotifier<Strings>(const Strings(true));
