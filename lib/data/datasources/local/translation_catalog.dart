import 'package:tilawa/domain/entities/quran.dart';

/// The meanings offered under the verse: one or two well-regarded
/// translations per widely read language (quran.com resource ids), and
/// Tafsir al-Muyassar (a short, plain tafsir) for Arabic readers.
const translationCatalog = <TranslationSource>[
  TranslationSource(
    id: 16,
    language: 'العربية',
    name: 'التفسير الميسر',
    rtl: true,
    tafsir: true,
  ),
  TranslationSource(id: 20, language: 'English', name: 'Saheeh International'),
  TranslationSource(id: 85, language: 'English', name: 'M.A.S. Abdel Haleem'),
  TranslationSource(
    id: 54,
    language: 'اردو',
    name: 'Muhammad Junagarhi',
    rtl: true,
  ),
  TranslationSource(
    id: 33,
    language: 'Bahasa Indonesia',
    name: 'Kementerian Agama',
  ),
  TranslationSource(id: 77, language: 'Türkçe', name: 'Diyanet İşleri'),
  TranslationSource(id: 31, language: 'Français', name: 'Muhammad Hamidullah'),
  TranslationSource(id: 161, language: 'বাংলা', name: 'Taisirul Quran'),
  TranslationSource(
    id: 39,
    language: 'Bahasa Melayu',
    name: 'Abdullah Basmeih',
  ),
  TranslationSource(id: 83, language: 'Español', name: 'Isa García'),
  TranslationSource(id: 27, language: 'Deutsch', name: 'Bubenheim & Elyas'),
  TranslationSource(id: 45, language: 'Русский', name: 'Эльмир Кулиев'),
  TranslationSource(
    id: 29,
    language: 'فارسی',
    name: 'Hussein Taji Kal Dari',
    rtl: true,
  ),
];
