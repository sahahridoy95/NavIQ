import 'package:flutter/foundation.dart';

class Strings {
  const Strings(this.bn);
  final bool bn;

  String _t(String b, String e) => bn ? b : e;

  String get slogan => _t('প্রতিটি পথের সঙ্গী', 'Your companion on every journey');
  String get hint => _t('গন্তব্য বাছতে ম্যাপে চেপে ধরে রাখুন',
      'Long-press the map to pick a destination');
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
}

final appStrings = ValueNotifier<Strings>(const Strings(true));
