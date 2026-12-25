import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/domain/entities/recitation.dart';

/// Reciters served by quran.com's `/chapter_recitations/{id}`, grouped by
/// what timing data the API has for them. Every id and tier was checked by
/// scanning ids 1–400 against Al-Baqarah (2026-10-08). Left out on purpose:
/// non-Hafs riwayat (the text shown is Hafs), recordings interleaved with a
/// translation, kids-repeat editions, multi-imam Makkah/Madinah collections,
/// and duplicates of a reciter already listed.
const reciterCatalog = <Reciter>[
  // ── Word-by-word timings ──────────────────────────────────────────────
  Reciter(id: 7, name: 'Mishary Alafasy', arabicName: 'مشاري راشد العفاسي'),
  Reciter(
    id: 3,
    name: 'Abdur-Rahman as-Sudais',
    arabicName: 'عبد الرحمن السديس',
  ),
  Reciter(id: 97, name: 'Yasser Al-Dosari', arabicName: 'ياسر الدوسري'),
  Reciter(
    id: 2,
    name: 'AbdulBaset AbdulSamad',
    arabicName: 'عبد الباسط عبد الصمد',
    style: 'Murattal',
  ),
  Reciter(
    id: 1,
    name: 'AbdulBaset AbdulSamad',
    arabicName: 'عبد الباسط عبد الصمد',
    style: 'Mujawwad',
  ),
  Reciter(
    id: 9,
    name: 'Mohamed Siddiq al-Minshawi',
    arabicName: 'محمد صديق المنشاوي',
    style: 'Murattal',
  ),
  Reciter(
    id: 6,
    name: 'Mahmoud Khalil Al-Husary',
    arabicName: 'محمود خليل الحصري',
  ),
  Reciter(
    id: 12,
    name: 'Mahmoud Khalil Al-Husary',
    arabicName: 'محمود خليل الحصري',
    style: 'Muallim',
  ),
  Reciter(id: 10, name: "Sa'ud ash-Shuraym", arabicName: 'سعود الشريم'),
  Reciter(id: 4, name: 'Abu Bakr al-Shatri', arabicName: 'أبو بكر الشاطري'),
  Reciter(id: 5, name: 'Hani ar-Rifai', arabicName: 'هاني الرفاعي'),
  Reciter(id: 170, name: 'Khalid al-Jalil', arabicName: 'خالد الجليل'),
  Reciter(id: 161, name: 'Khalifah Al-Tunaiji', arabicName: 'خليفة الطنيجي'),
  Reciter(id: 172, name: 'Hadi Toure', arabicName: 'هادي توري'),

  // ── Verse timings (words placed by length) ────────────────────────────
  Reciter(
    id: 13,
    name: "Sa'ad al-Ghamdi",
    arabicName: 'سعد الغامدي',
    sync: SyncQuality.words,
  ),
  Reciter(
    id: 104,
    name: 'Nasser al-Qatami',
    arabicName: 'ناصر القطامي',
    sync: SyncQuality.verses,
  ),
  Reciter(
    id: 19,
    name: 'Ahmed al-Ajmy',
    arabicName: 'أحمد بن علي العجمي',
    sync: SyncQuality.verses,
  ),
  Reciter(
    id: 14,
    name: 'Fares Abbad',
    arabicName: 'فارس عباد',
    sync: SyncQuality.words,
  ),
  Reciter(
    id: 11,
    name: 'Abdul Muhsin al-Qasim',
    arabicName: 'عبد المحسن القاسم',
    sync: SyncQuality.verses,
  ),
  Reciter(
    id: 160,
    name: 'Bandar Baleela',
    arabicName: 'بندر بليلة',
    sync: SyncQuality.verses,
  ),
  Reciter(
    id: 162,
    name: 'Abdullah al-Juhany',
    arabicName: 'عبد الله عواد الجهني',
    sync: SyncQuality.verses,
  ),
  Reciter(
    id: 158,
    name: 'Ali Jaber',
    arabicName: 'علي جابر',
    sync: SyncQuality.verses,
  ),
  Reciter(
    id: 169,
    name: 'Muhammad Jibreel',
    arabicName: 'محمد جبريل',
    sync: SyncQuality.verses,
  ),
  Reciter(
    id: 43,
    name: 'Salah Budair',
    arabicName: 'صلاح البدير',
    sync: SyncQuality.verses,
  ),
  Reciter(
    id: 18,
    name: 'Salah Bukhatir',
    arabicName: 'صلاح بو خاطر',
    sync: SyncQuality.verses,
  ),
  Reciter(
    id: 17,
    name: 'Sahl Yassin',
    arabicName: 'سهل ياسين',
    sync: SyncQuality.verses,
  ),
  Reciter(
    id: 44,
    name: 'Aziz Alili',
    arabicName: 'عزيز عليلي',
    sync: SyncQuality.verses,
  ),
  Reciter(
    id: 127,
    name: 'Akram al-Alaqmi',
    arabicName: 'أكرم العلاقمي',
    sync: SyncQuality.verses,
  ),
  Reciter(
    id: 128,
    name: 'Ali Hajjaj al-Souasi',
    arabicName: 'علي حجاج السويسي',
    sync: SyncQuality.verses,
  ),
  Reciter(
    id: 88,
    name: 'Mostafa Ismail',
    arabicName: 'مصطفى إسماعيل',
    sync: SyncQuality.verses,
  ),
  Reciter(
    id: 91,
    name: 'Mohamed al-Tablawi',
    arabicName: 'محمد محمود الطبلاوي',
    sync: SyncQuality.verses,
  ),
  Reciter(
    id: 129,
    name: 'Mahmoud Ali al-Banna',
    arabicName: 'محمود علي البنا',
    sync: SyncQuality.words,
  ),
  Reciter(
    id: 126,
    name: 'Ahmad Nauina',
    arabicName: 'أحمد نعينع',
    sync: SyncQuality.verses,
  ),

  // ── No timings (verses placed by length across the audio) ─────────────
  Reciter(
    id: 124,
    name: 'Abdullah al-Matroud',
    arabicName: 'عبد الله المطرود',
    sync: SyncQuality.verses,
  ),
  Reciter(
    id: 159,
    name: 'Maher al-Muaiqly',
    arabicName: 'ماهر المعيقلي',
    sync: SyncQuality.words,
  ),
  Reciter(
    id: 8,
    name: 'Mohamed Siddiq al-Minshawi',
    arabicName: 'محمد صديق المنشاوي',
    style: 'Mujawwad',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 122,
    name: 'Mahmoud Khalil Al-Husary',
    arabicName: 'محمود خليل الحصري',
    style: 'Radio',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 163,
    name: 'Abdullah Basfar',
    arabicName: 'عبد الله بصفر',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 134,
    name: 'Fatih Seferagic',
    arabicName: 'فاتح سيفرجيك',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 167,
    name: 'Ali al-Huthaify',
    arabicName: 'علي الحذيفي',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 26,
    name: 'Muhammad al-Muhaisni',
    arabicName: 'محمد المحيسني',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 15,
    name: 'Muhammad al-Thubaity',
    arabicName: 'محمد الثبيتي',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 107,
    name: 'Muhammad Ayyub',
    arabicName: 'محمد أيوب',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 81,
    name: 'Adel al-Kalbani',
    arabicName: 'عادل الكلباني',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 166,
    name: 'Khalid al-Qahtani',
    arabicName: 'خالد القحطاني',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 116,
    name: 'Idrees Abkar',
    arabicName: 'إدريس أبكر',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 21,
    name: 'Abdulaziz al-Ahmad',
    arabicName: 'عبد العزيز الأحمد',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 23,
    name: 'Tawfeeq as-Sawaigh',
    arabicName: 'توفيق الصايغ',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 72,
    name: 'Abdullah Khayyat',
    arabicName: 'عبد الله خياط',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 103,
    name: 'Ibrahim al-Akhdar',
    arabicName: 'إبراهيم الأخضر',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 64,
    name: 'Hamad Sinan',
    arabicName: 'حمد سنان',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 80,
    name: 'Salah al-Hashim',
    arabicName: 'صلاح الهاشم',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 93,
    name: 'Imad Zuhair Hafez',
    arabicName: 'عماد زهير حافظ',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 106,
    name: 'Abdulkareem al-Hazmi',
    arabicName: 'عبد الكريم الحازمي',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 108,
    name: "Abdulmun'im Abdulmubdi",
    arabicName: 'عبد المنعم عبد المبدي',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 136,
    name: 'Abdallah Abdal',
    arabicName: 'عبد الله عبدل',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 40,
    name: 'Abdulwadood Haneef',
    arabicName: 'عبد الودود حنيف',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 165,
    name: 'Nabil ar-Rifai',
    arabicName: 'نبيل الرفاعي',
    sync: SyncQuality.none,
  ),
  Reciter(
    id: 155,
    name: 'Noreen Muhammad Siddiq',
    arabicName: 'نورين محمد صديق',
    sync: SyncQuality.none,
  ),
];

/// Reciters whose quran.com timings were made for a different recording
/// than the one quran.com serves for them, mapped to the recording the
/// timings actually fit. Maher al-Muaiqly (159) is timed against his
/// `maher_256` recording (65): surah 2 has 6478 s of timings, 8076 s of
/// 159's audio and 6466 s of 65's; 67, 36, 18, 112 match 65 within 2 s.
/// 65 lacks surah 5, which falls back to 159's own audio.
const audioSubstitutes = <int, int>{159: 65};

/// Reciters with word timings on Tarteel QUL but only verse timings on
/// quran.com (checked on surahs 2 and 67, every verse, 2026-10-09).
const qulWordTimed = <int>{13, 14, 129, 159};

/// Of those, the ones whose first word starts at 0 with the basmala inside
/// it: Fares Abbad's and al-Banna's, in all 20 surahs checked (2026-12-23;
/// "قل" of 112 lasts 6.3 s). Maher's verse 1 starts after it, and Ghamdi's
/// recording has none.
const qulFoldsBasmala = <int>{14, 129};

/// Single surahs, as (reciter, surah), whose quran.com timings don't follow
/// the voice while QUL's do: found by comparing the two verse by verse over
/// all 114 surahs of the word-timed reciters, then checking which one's
/// verses start on a pause in the sound (2026-12-25, documents/timing).
/// Without QUL they play as audio only: no text is better than wrong text.
const qulWordTimedSurahs = <(int, int)>{
  (2, 2), // AbdulBaset, murattal
  (3, 3), (3, 4), (3, 5), (3, 28), (3, 29), // Sudais
  (4, 10), (4, 17), (4, 59), // Shatri
  (7, 37), (7, 78), (7, 82), // Alafasy
  (9, 13), // Minshawi, murattal
  (161, 10), (161, 13), (161, 14), (161, 72), // Tunaiji
};

/// Reciters whose timings, on quran.com and QUL alike, belong to another
/// recording: Basfar's run past the end of his audio in most surahs, and
/// Husary's radio recording drifts away from his partway through all but
/// the shortest (checked against the sound, 2026-12-25). Only their audio
/// is used. Minshawi's mujawwad is one of them: of the surahs checked, only
/// al-Fatihah fits.
const wrongTimings = <int>{8, 122, 163};

/// The same, for single surahs of reciters whose others fit.
const wrongSurahTimings = <(int, int)>{
  (19, 67), (19, 74), // Ajmy
  (88, 74), // Mostafa Ismail
  (97, 50), (97, 92), // Dosari
  (104, 23), (104, 102), // Qatami
  (162, 4), // Juhany
  (169, 8), (169, 9), (169, 10), // Jibreel
};

/// Recordings quran.com still lists but whose files are gone, with where
/// the same reciter's are: Minshawi's mujawwad (all 114 files answered 404
/// on 2026-12-25).
const audioFolders = <int, String>{
  8: 'https://download.quranicaudio.com/quran/minshawi_mujawwad/',
};
