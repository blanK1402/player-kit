/// The player's own texts, the same as the web kit's `texts.ts`.
library;

enum PlayerLanguage { es, en }

const _es = {
  'player.audio': 'Audio',
  'player.back': 'Volver',
  'player.exitFullscreen': 'Salir de pantalla completa',
  'player.findSubtitles': 'Buscar subtítulos en línea',
  'player.fullscreen': 'Pantalla completa',
  'player.noTracks': 'Este archivo tiene una sola pista de audio y no tiene subtítulos',
  'player.pause': 'Pausar',
  'player.play': 'Reproducir',
  'player.cannotPlay': 'No se puede reproducir este video.',
  'player.subtitles': 'Subtítulos',
  'player.subtitlesOff': 'Sin subtítulos',
  'player.trackNumber': 'Pista {number}',
  'player.tracks': 'Audio y subtítulos',
  'subtitles.download': 'Descargar',
  'subtitles.downloadFailed': 'No se pudo guardar el subtítulo.',
  'subtitles.downloads': '{count} descargas',
  'subtitles.exists': 'Ya existe un subtítulo de {name}. ¿Quieres reemplazarlo?',
  'subtitles.hashMatch': 'Misma versión',
  'subtitles.hearing': 'Para sordos',
  'subtitles.languages': 'Idioma',
  'subtitles.limit': 'Se alcanzó el límite de descargas de OpenSubtitles por hoy.',
  'subtitles.machine': 'Traducción automática',
  'subtitles.noResults': 'No hay subtítulos en ese idioma.',
  'subtitles.notConfigured': 'OpenSubtitles no está configurado. Añade la clave y la cuenta en Ajustes.',
  'subtitles.notSynced': 'No se pudo sincronizar con el video: quedó el subtítulo original.',
  'subtitles.remaining': 'Descargas que quedan hoy: {count}.',
  'subtitles.replace': 'Reemplazar',
  'subtitles.saved': 'Guardado como {name}.',
  'subtitles.search': 'Buscar',
  'subtitles.searchFailed': 'No se pudo buscar. Revisa la conexión y la cuenta de OpenSubtitles.',
  'subtitles.searching': 'Buscando…',
  'subtitles.trusted': 'Confiable',
};

const _en = {
  'player.audio': 'Audio',
  'player.back': 'Back',
  'player.exitFullscreen': 'Exit full screen',
  'player.findSubtitles': 'Find subtitles online',
  'player.fullscreen': 'Full screen',
  'player.noTracks': 'This file has one audio track and no subtitles',
  'player.pause': 'Pause',
  'player.play': 'Play',
  'player.cannotPlay': 'This video cannot be played.',
  'player.subtitles': 'Subtitles',
  'player.subtitlesOff': 'No subtitles',
  'player.trackNumber': 'Track {number}',
  'player.tracks': 'Audio and subtitles',
  'subtitles.download': 'Download',
  'subtitles.downloadFailed': 'The subtitle could not be saved.',
  'subtitles.downloads': '{count} downloads',
  'subtitles.exists': 'A {name} subtitle already exists. Replace it?',
  'subtitles.hashMatch': 'Same version',
  'subtitles.hearing': 'Hearing impaired',
  'subtitles.languages': 'Language',
  'subtitles.limit': 'The OpenSubtitles download limit for today is reached.',
  'subtitles.machine': 'Machine translated',
  'subtitles.noResults': 'There are no subtitles in that language.',
  'subtitles.notConfigured': 'OpenSubtitles is not set up. Add the key and the account in Settings.',
  'subtitles.notSynced': 'It could not be synced to the video: the original subtitle was kept.',
  'subtitles.remaining': 'Downloads left today: {count}.',
  'subtitles.replace': 'Replace',
  'subtitles.saved': 'Saved as {name}.',
  'subtitles.search': 'Search',
  'subtitles.searchFailed': 'The search failed. Check the connection and the OpenSubtitles account.',
  'subtitles.searching': 'Searching…',
  'subtitles.trusted': 'Trusted',
};

typedef Translate = String Function(String key, [Map<String, Object>? params]);

/// The player's texts in `language`; `{name}` in a text takes the value of that name.
Translate translator(PlayerLanguage language) {
  final texts = language == PlayerLanguage.en ? _en : _es;
  return (key, [params]) => (texts[key] ?? key).replaceAllMapped(
        RegExp(r'\{(\w+)\}'),
        (match) => params != null && params.containsKey(match[1]) ? '${params[match[1]]}' : match[0]!,
      );
}

/// The languages subtitles can be looked up in: the web kit's list, with each language's own name.
const subtitleLanguages = [
  ('es', 'Español'),
  ('en', 'English'),
  ('pt-br', 'Português (Brasil)'),
  ('pt-pt', 'Português (Portugal)'),
  ('fr', 'Français'),
  ('de', 'Deutsch'),
  ('it', 'Italiano'),
  ('ja', '日本語'),
  ('ko', '한국어'),
  ('zh-cn', '中文 (简体)'),
  ('zh-tw', '中文 (繁體)'),
  ('ru', 'Русский'),
  ('ar', 'العربية'),
  ('tr', 'Türkçe'),
  ('pl', 'Polski'),
  ('nl', 'Nederlands'),
];

/// `1:30`, `12:05` or `1:01:01`; '' for nothing.
String formatTime(Duration value) {
  final total = value.inSeconds;
  if (total <= 0) return '';
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = total % 60;
  String pad(int n) => n.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:${pad(minutes)}:${pad(seconds)}' : '$minutes:${pad(seconds)}';
}
