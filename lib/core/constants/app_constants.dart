class AppConstants {
  // Spor türleri
  static const List<String> sportTypes = [
    'Futbol',
    'Basketbol',
    'Tenis',
    'Voleybol',
    'Yüzme',
    'Koşu',
    'Bisiklet',
    'Badminton',
    'Masa Tenisi',
    'Fitness',
    'Yoga',
    'Pilates',
    'Dağcılık',
    'Kaya Tırmanışı',
    'Diğer',
  ];

  // Seviye seçenekleri
  static const List<String> skillLevels = [
    'Başlangıç',
    'Orta',
    'İleri',
    'Profesyonel',
  ];

  // Cinsiyet seçenekleri
  static const List<String> genders = [
    'Erkek',
    'Kadın',
    'Karma',
  ];

  // Mesafe filtreleri (km)
  static const List<int> distanceFilters = [
    1,
    5,
    10,
    25,
    50,
    100,
  ];

  // Varsayılan değerler
  static const int defaultMaxDistance = 10; // km
  static const int defaultMaxParticipants = 10;
  static const int minParticipants = 2;
}
