/// Groups the inconsistent API `origin` values into the seven UI regions.
String wilayahOf(String? origin) {
  final value = origin?.trim().toLowerCase() ?? '';
  if (value.isEmpty) return 'Tanpa daerah khusus';

  const sumatera = <String>[
    'sumatera',
    'sumatra',
    'aceh',
    'medan',
    'nias',
    'riau',
    'jambi',
    'palembang',
    'sumatera selatan',
    'sumatera barat',
    'sumatera utara',
    'sumatera tengah',
    'bengkulu',
    'lampung',
    'bangka',
    'belitung',
  ];
  const jawa = <String>[
    'jawa',
    'jakarta',
    'betawi',
    'banten',
    'sunda',
    'bandung',
    'bogor',
    'cirebon',
    'semarang',
    'jogja',
    'yogyakarta',
    'solo',
    'surakarta',
    'surabaya',
    'madura',
    'malang',
    'tuban',
  ];
  const baliNusa = <String>[
    'bali',
    'lombok',
    'sumbawa',
    'flores',
    'kupang',
    'ntb',
    'ntt',
    'nusa tenggara',
    'timor',
  ];
  const sulawesi = <String>[
    'sulawesi',
    'makassar',
    'manado',
    'gorontalo',
    'bugis',
    'minahasa',
    'toraja',
  ];
  const kalimantan = <String>[
    'kalimantan',
    'banjar',
    'pontianak',
    'samarinda',
    'bengkayang',
  ];
  const malukuPapua = <String>[
    'maluku',
    'ambon',
    'papua',
    'jayapura',
    'biak',
    'ternate',
    'tidore',
  ];

  if (sumatera.any(value.contains)) return 'Sumatera';
  if (jawa.any(value.contains)) return 'Jawa';
  if (baliNusa.any(value.contains)) return 'Bali & Nusa Tenggara';
  if (sulawesi.any(value.contains)) return 'Sulawesi';
  if (kalimantan.any(value.contains)) return 'Kalimantan';
  if (malukuPapua.any(value.contains)) return 'Maluku & Papua';
  return 'Tanpa daerah khusus';
}
