/// The rumuz of the Shatibiyya and the Durrah: which words of a bayt's
/// evidence name a reader, by his letter, a group's letter or word, or his
/// name (the user, 2026-12-08: the reader's ramz or name red in the evidence;
/// a reader the evidence does not name reads «من الضد»).
///
/// A word opening with «و» is the poems' separator, never a ramz; a ramz is
/// the first letter of its word.
library;

const _kufiyun = {
  'shubah',
  'hafs',
  'khalaf_hamzah',
  'khallad',
  'abul_harith',
  'duri_kisai',
};
const _nafi = {'qalun', 'warsh'};
const _ibnKathir = {'bazzi', 'qunbul'};
const _abuAmr = {'duri_abuamr', 'susi'};
const _ibnAmir = {'hisham', 'ibn_dhakwan'};
const _asim = {'shubah', 'hafs'};
const _hamzah = {'khalaf_hamzah', 'khallad'};
const _kisai = {'abul_harith', 'duri_kisai'};

/// «أَبْجَدْ هَوَّزْ حُطِّي كَلَمْ نَصَعْ فَضَقْ رَسَتْ» and «ثَخِذْ ظَغِشْ».
const _shatibiyyaLetters = <String, Set<String>>{
  'ا': _nafi,
  'ب': {'qalun'},
  'ج': {'warsh'},
  'د': _ibnKathir,
  'ه': {'bazzi'},
  'ز': {'qunbul'},
  'ح': _abuAmr,
  'ط': {'duri_abuamr'},
  'ي': {'susi'},
  'ك': _ibnAmir,
  'ل': {'hisham'},
  'م': {'ibn_dhakwan'},
  'ن': _asim,
  'ص': {'shubah'},
  'ع': {'hafs'},
  'ف': _hamzah,
  'ض': {'khalaf_hamzah'},
  'ق': {'khallad'},
  'ر': _kisai,
  'س': {'abul_harith'},
  'ت': {'duri_kisai'},
  'ث': _kufiyun,
  'خ': {..._ibnKathir, ..._abuAmr, ..._ibnAmir, ..._kufiyun},
  'ذ': {..._ibnAmir, ..._kufiyun},
  'ظ': {..._ibnKathir, ..._kufiyun},
  'غ': {..._abuAmr, ..._kufiyun},
  'ش': {..._hamzah, ..._kisai},
};

/// The group words, before the letters they open with («عَمَّ» is not Hafs's).
const _shatibiyyaWords = <String, Set<String>>{
  'صحاب': {..._hamzah, ..._kisai, 'hafs'},
  'صحب': {..._hamzah, ..._kisai, 'shubah'},
  'عم': {..._nafi, ..._ibnAmir},
  'سما': {..._nafi, ..._ibnKathir, ..._abuAmr},
  'حق': {..._ibnKathir, ..._abuAmr},
  'نفر': {..._ibnKathir, ..._abuAmr, ..._ibnAmir},
  'حرمي': {..._nafi, ..._ibnKathir},
  'حصن': {..._nafi, ..._kufiyun},
};

const _abuJafar = {'ibn_wardan', 'ibn_jammaz'};
const _yaqub = {'rawh', 'ruways'};
const _khalafAshir = {'idris', 'ishaq'};

/// «أَبْجَدْ حُطِّي فَضَقْ» of the Durrah.
const _durrahLetters = <String, Set<String>>{
  'ا': _abuJafar,
  'ب': {'ibn_wardan'},
  'ج': {'ibn_jammaz'},
  'ح': _yaqub,
  'ط': {'ruways'},
  'ي': {'rawh'},
  'ف': _khalafAshir,
  'ض': {'ishaq'},
  'ق': {'idris'},
};

/// The three of the Durrah read as their asl where it is silent: in the
/// Shatibiyya they are named by their asl's ramz.
const _aslOf = {
  'ibn_wardan': _nafi,
  'ibn_jammaz': _nafi,
  'rawh': _abuAmr,
  'ruways': _abuAmr,
  'idris': _hamzah,
  'ishaq': _hamzah,
};

/// Names, each with the readers it names.
const _names = <String, Set<String>>{
  'قالون': {'qalun'},
  'ورش': {'warsh'},
  'نافع': _nafi,
  'بز': {'bazzi'},
  'قنبل': {'qunbul'},
  'كثير': _ibnKathir,
  'مكي': _ibnKathir,
  'عمرو': _abuAmr,
  'بصري': _abuAmr,
  'دوري': {'duri_abuamr', 'duri_kisai'},
  'سوسي': {'susi'},
  'هشام': {'hisham'},
  'ذكوان': {'ibn_dhakwan'},
  'عامر': _ibnAmir,
  'شام': _ibnAmir,
  // «لِلْكُوفِيِّ» (644; the user, 2026-12-09).
  'كوفي': _kufiyun,
  'شعبة': {'shubah'},
  'حفص': {'hafs'},
  'عاصم': _asim,
  'خلف': {'khalaf_hamzah', ..._khalafAshir},
  'خلاد': {'khallad'},
  'حمزة': _hamzah,
  'كسائي': _kisai,
  'حارث': {'abul_harith'},
  'جعفر': _abuJafar,
  'وردان': {'ibn_wardan'},
  'جماز': {'ibn_jammaz'},
  'يعقوب': _yaqub,
  'رويس': {'ruways'},
  'روح': {'rawh'},
  'اسحاق': {'ishaq'},
  'ادريس': {'idris'},
};

/// Common words of the poems that open with a ramz letter but name no one.
const _notRumuz = {
  'في', 'فيه', 'فيها', 'فيهما', 'فيهم', 'بحيث', 'حيث', 'لدى', 'لدي', //
  'مع', 'معا', 'عن', 'على', 'من', 'ما', 'لا', 'له', 'لها', 'لهم',
  'بها', 'الى', 'اذ', 'اذا', 'ان', 'او', 'ثم', 'قد', 'كل', 'كلا', 'كذا',
  'هنا', 'ها', 'هو', 'هي', 'ذا', 'ذو', 'ذي', 'لم', 'لن', 'بل', 'فى', 'كم',
  'ام', 'اتى', 'اتي', 'ايضا', 'جميعا', 'حرف', 'حرفا', 'حرفه', 'منه',
  'جميعه', 'جميعها', 'هما', 'هم', 'كيف', 'غير', 'غيره', 'غيرهم', 'سوى', 'سوي',
};

/// The words of a description or an instruction (بِكَسْرِ، أَسْكِنْ، مُثَقِّلَا).
final _describing = RegExp(
  '^(ب|ف|ل)?(ال)?(كسر|فتح|ضم|رفع|نصب|خفض|جر|جزم|واو|ياء|نون|تاء|هاء|همز|'
  'بعد|خلف|بين|غير|باقي|وجه|مد|قصر|سكون|اسكان|تحريك|تخفيف|تشديد|ادغام|'
  'اظهار|امال|تذكير|تانيث|خطاب|غيب|جمع|توحيد|حذف|خف|ثقل|ثقيل|خفيف)|'
  '^(اسكن|اكسر|افتح|اضمم|ارفع|انصب|اخفض|اجزم|احذف|ادغم|اظهر|امل|ابدل|'
  'اقصر|امدد|اشمم|اشم|انث|انثو|اول|الاول|اولا|اخرى|اخير|اخر|اضجع|'
  'اخبر|استفهم|اقرا|اثبت|اسقط|اتبع|خفف|ثقل|سكن|حرك|نون|ذكر)|'
  '^(ي|ت)(حذف|ضم|كسر|فتح|مد|قصر|سكن|رفع|نصب|خفض|جزم|ثقل|خفف|شدد|بدل|دغم|ظهر|نون|ذكر|ؤنث|همز|سهل)|'
  '^(ساكن|متحرك|مثقل|موصل|منون|مجموع|مختلس|مسكن|مبدل|مفتوح|مكسور|مضموم|مشدد|مخفف|'
  'ممال|مدغم|مظهر|مسهل|مفرد|موحد|مقصور|ممدود)',
);

/// Words that name readers though the Quran has them too.
const _rumuzInQuran = {'كما', 'عم', 'عما', 'سما', 'حق', 'حقا', 'نفر'};

String _bare(String w) => w
    .replaceAll(RegExp('[ؐ-ًؚ-ٰٟۖ-ۭـ]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll(RegExp('[^ء-ي]'), '');

/// A word of the Quran without its «و، ف، ب، ال» (the build's vocabulary).
String quranBare(String w) {
  var b = _bare(w);
  for (final p in [
    'وبال',
    'فبال',
    'بال',
    'وال',
    'فال',
    'لل',
    'ال',
    'و',
    'ف',
    'ب',
  ]) {
    if (b.startsWith(p) && b.length > p.length + 2) {
      return b.substring(p.length);
    }
  }
  return b;
}

bool _hasName(String bare, String name) {
  if (bare.startsWith(name)) return true;
  for (final p in [
    'ولل',
    // «وَلِنَافِعٍ» (229) (the user, 2026-12-09).
    'ول',
    'فل',
    'فلل',
    'وال',
    'فال',
    'بال',
    'لل',
    'ال',
    'و',
    'ف',
    'ل',
    'ب',
  ]) {
    if (bare.startsWith(p) &&
        bare.length > p.length + 1 &&
        bare.substring(p.length).startsWith(name)) {
      return true;
    }
  }
  return false;
}

Set<String>? _named(String bare) {
  for (final MapEntry(key: name, value: readers) in _names.entries) {
    if (_hasName(bare, name)) return readers;
  }
  return null;
}

/// The readers a word of a bayt names: by a name, a group's word, or the
/// letter it opens with.
Set<String> namedBy(String word, {required bool durrah}) {
  final bare = _bare(word);
  if (bare.isEmpty) return const {};
  final name = _named(bare);
  if (name != null) return name;
  if (!durrah) {
    for (final MapEntry(key: group, value: readers)
        in _shatibiyyaWords.entries) {
      if (bare == group ||
          (bare.startsWith(group) && bare.length <= group.length + 1)) {
        return readers;
      }
    }
  }
  return (durrah ? _durrahLetters : _shatibiyyaLetters)[bare[0]] ?? const {};
}

/// Whether [word], a ramz or name of the bayt, names [reader]; in the
/// Shatibiyya the three of the Durrah are named by their asl's.
bool namesReader(String word, String reader, {required bool durrah}) {
  final named = namedBy(word, durrah: durrah);
  final asl = durrah ? null : _aslOf[reader];
  return asl == null ? named.contains(reader) : named.containsAll(asl);
}

/// The rawi's name told over his ramz (قنبل، رويس).
const rawiNames = {
  'qalun': 'قالون',
  'warsh': 'ورش',
  'bazzi': 'البزي',
  'qunbul': 'قنبل',
  'duri_abuamr': 'الدوري',
  'susi': 'السوسي',
  'hisham': 'هشام',
  'ibn_dhakwan': 'ابن ذكوان',
  'shubah': 'شعبة',
  'hafs': 'حفص',
  'khalaf_hamzah': 'خلف',
  'khallad': 'خلاد',
  'abul_harith': 'أبو الحارث',
  'duri_kisai': 'الدوري',
  'ibn_wardan': 'ابن وردان',
  'ibn_jammaz': 'ابن جماز',
  'rawh': 'روح',
  'ruways': 'رويس',
  'idris': 'إدريس',
  'ishaq': 'إسحاق',
};

/// The words of a bayt that are rumuz or names (for tool/build_rumuz.dart):
/// a name anywhere; a ramz only in the run of rumuz that closes its clause,
/// the clauses parted by «و», never a word of the Quran ([quran], bare) nor
/// of a description.
Set<int> findRumuz(
  List<String> words, {
  required bool durrah,
  required Set<String> quran,
  Set<int> bounds = const {},
}) {
  final bare = [for (final w in words) _bare(w)];
  final found = <int>{
    for (final (i, b) in bare.indexed)
      if (_named(b) != null) i,
  };
  // The clauses: from a «و» word, or from an evidence span's ends.
  final cuts = <int>{
    0,
    words.length,
    for (final c in bounds)
      if (c > 0 && c < words.length) c,
    for (final (i, b) in bare.indexed)
      if (b.startsWith('و')) i,
  }.toList()..sort();
  for (var c = 0; c + 1 < cuts.length; c++) {
    final from = cuts[c], end = cuts[c + 1];
    for (var j = end - 1; j >= from; j--) {
      final b = bare[j];
      if (found.contains(j)) continue;
      // «سَمَا الْعُلَا»: a word with «ال» closing the clause is its praise.
      if (b.startsWith('ال') && j == end - 1) continue;
      if (b.length < 2 ||
          b.startsWith('و') ||
          b.startsWith('ال') ||
          _notRumuz.contains(b) ||
          _describing.hasMatch(b) ||
          (b.length >= 5 &&
              _inQuran(quran, words[j]) &&
              !_rumuzInQuran.contains(b))) {
        break;
      }
      if (namedBy(words[j], durrah: durrah).isNotEmpty) found.add(j);
    }
  }
  return found;
}

/// «يَأْمُرْكُمُو» is the Quran's «يَأۡمُرُكُمۡ».
bool _inQuran(Set<String> quran, String word) {
  final b = quranBare(word);
  return quran.contains(b) ||
      (b.endsWith('و') && quran.contains(b.substring(0, b.length - 1)));
}

const _imams = <String, Set<String>>{
  'نافع': _nafi,
  'ابن كثير': _ibnKathir,
  'أبو عمرو': _abuAmr,
  'ابن عامر': _ibnAmir,
  'عاصم': _asim,
  'حمزة': _hamzah,
  'الكسائي': _kisai,
  'أبو جعفر': _abuJafar,
  'يعقوب': _yaqub,
  'خلف': _khalafAshir,
};

/// Who a ramz names, told over it: «الكوفيون» for the six of Kufa, an
/// imam for both his rawis, else the rawi («الكسائي»، «نافع وابن عامر»).
String readerNames(Set<String> readers) {
  final left = {...readers};
  final names = <String>[];
  if (left.containsAll(_kufiyun)) {
    names.add('الكوفيون');
    left.removeAll(_kufiyun);
  }
  for (final MapEntry(key: name, value: both) in _imams.entries) {
    if (left.containsAll(both)) {
      names.add(name);
      left.removeAll(both);
    }
  }
  for (final r in left) {
    names.add(rawiNames[r] ?? r);
  }
  return names.join(' و');
}

/// How much of a ramz word is the ramz: a name or a group's word whole
/// («قُنْبُلَا»، «سَمَا»), else its first letter with its marks («فَـ» of
/// «فَأَسْجِلَا»; the user, 2026-12-08).
int ramzLength(String word, {required bool durrah}) {
  final bare = _bare(word);
  if (bare.isEmpty || _named(bare) != null) return word.length;
  if (!durrah) {
    for (final group in _shatibiyyaWords.keys) {
      if (bare == group ||
          (bare.startsWith(group) && bare.length <= group.length + 1)) {
        return word.length;
      }
    }
  }
  final mark = RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]');
  var end = 1;
  while (end < word.length && mark.hasMatch(word[end])) {
    end++;
  }
  return end;
}
