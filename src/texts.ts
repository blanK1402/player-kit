/** The languages the player speaks. */
export type PlayerLanguage = 'es' | 'en'

const ES = {
  'player.audio': 'Audio',
  'player.exitFullscreen': 'Salir de pantalla completa',
  'player.findSubtitles': 'Buscar subtítulos en línea',
  'player.fullscreen': 'Pantalla completa',
  'player.mute': 'Silenciar',
  'player.noTracks': 'Este archivo tiene una sola pista de audio y no tiene subtítulos',
  'player.pause': 'Pausar',
  'player.play': 'Reproducir',
  'player.seek': 'Buscar en el video',
  'player.subtitles': 'Subtítulos',
  'player.subtitlesOff': 'Sin subtítulos',
  'player.trackNumber': 'Pista {number}',
  'player.tracks': 'Audio y subtítulos',
  'player.unmute': 'Activar sonido',
  'player.volume': 'Volumen',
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
}

export type PlayerTextKey = keyof typeof ES

const EN: Record<PlayerTextKey, string> = {
  'player.audio': 'Audio',
  'player.exitFullscreen': 'Exit full screen',
  'player.findSubtitles': 'Find subtitles online',
  'player.fullscreen': 'Full screen',
  'player.mute': 'Mute',
  'player.noTracks': 'This file has one audio track and no subtitles',
  'player.pause': 'Pause',
  'player.play': 'Play',
  'player.seek': 'Seek',
  'player.subtitles': 'Subtitles',
  'player.subtitlesOff': 'No subtitles',
  'player.trackNumber': 'Track {number}',
  'player.tracks': 'Audio and subtitles',
  'player.unmute': 'Unmute',
  'player.volume': 'Volume',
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
}

export type Translate = (key: PlayerTextKey, params?: Record<string, string | number>) => string

/** The player's texts in `language`; `{name}` in a text takes the value of that name. */
export function translator(language: PlayerLanguage): Translate {
  const texts = language === 'en' ? EN : ES
  return (key, params) =>
    texts[key].replace(/\{(\w+)\}/g, (whole, name: string) => (params && name in params ? String(params[name]) : whole))
}
