/// The app's languages (final.md §16, §19 N17), written once: each named
/// in its own language (never translated) with the short label of the
/// language button. Every picker and `LocaleCubit.supported` follow it.
abstract final class AppLanguages {
  static const all = <({String code, String name, String short})>[
    (code: 'en', name: 'English', short: 'EN'),
    (code: 'bn', name: 'বাংলা', short: 'বাং'),
    (code: 'zh', name: '中文', short: '中文'),
  ];

  /// The language of [code]; English when the app does not have it.
  static ({String code, String name, String short}) of(String code) =>
      all.firstWhere((l) => l.code == code, orElse: () => all.first);
}
