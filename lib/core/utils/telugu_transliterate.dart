/// Simple Telugu to Roman transliteration helper for search functionality
class TeluguTransliterate {
  // Telugu character to Roman phoneme mapping
  static final Map<String, String> _teluguToRoman = {
    // Vowels
    'అ': 'a',
    'ఆ': 'aa',
    'ఇ': 'i',
    'ఈ': 'ii',
    'ఉ': 'u',
    'ఊ': 'uu',
    'ఋ': 'ri',
    'ౄ': 'rii',
    'ఌ': 'li',
    'ౢ': 'lii',
    'ఎ': 'e',
    'ఏ': 'ee',
    'ఐ': 'ai',
    'ఒ': 'o',
    'ఓ': 'oo',
    'ఔ': 'au',

    // Consonants (with inherent 'a' sound)
    'క': 'ka',
    'ఖ': 'kha',
    'గ': 'ga',
    'ఘ': 'gha',
    'ఙ': 'nga',
    'చ': 'cha',
    'ఛ': 'chha',
    'జ': 'ja',
    'ఝ': 'jha',
    'ఞ': 'nja',
    'ట': 'ta',
    'ఠ': 'tha',
    'డ': 'da',
    'ఢ': 'dha',
    'ణ': 'na',
    'త': 'tha',
    'థ': 'tha',
    'ద': 'da',
    'ధ': 'dha',
    'న': 'na',
    'ప': 'pa',
    'ఫ': 'pha',
    'బ': 'ba',
    'భ': 'bha',
    'మ': 'ma',
    'య': 'ya',
    'ర': 'ra',
    'ల': 'la',
    'వ': 'va',
    'శ': 'sha',
    'ష': 'sha',
    'స': 'sa',
    'హ': 'ha',
    'ళ': 'la',
    'క్ష': 'ksha',

    // Vowel modifiers (diacritics)
    'ా': 'aa',
    'ి': 'i',
    'ీ': 'ii',
    'ు': 'u',
    'ూ': 'uu',
    'ృ': 'ri',
    'ౄ': 'rii',
    'ೃ': 'ri',
    'ೄ': 'rii',
    'ె': 'e',
    'ే': 'ee',
    'ৈ': 'ai',
    'ొ': 'o',
    'ో': 'oo',
    'ौ': 'au',

    // Special characters
    'ం': 'n',
    'ः': 'h',
    '్': '', // virama - no sound
  };

  /// Convert Telugu text to Roman characters for search matching
  static String toRoman(String text) {
    if (text.isEmpty) return '';

    StringBuffer result = StringBuffer();

    for (int i = 0; i < text.length; i++) {
      String char = text[i];

      // Check if it's a Telugu character
      if (_teluguToRoman.containsKey(char)) {
        result.write(_teluguToRoman[char]);
      } else {
        // Keep non-Telugu characters as-is
        result.write(char);
      }
    }

    return result.toString();
  }

  /// Normalize string for case-insensitive comparison
  static String normalize(String text) {
    return toRoman(text).toLowerCase();
  }
}
