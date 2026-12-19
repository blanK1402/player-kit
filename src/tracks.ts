import { useEffect, useState } from 'react'

import type { Translate } from './texts'
import type { AudioTrack, MediaTracks, PlayerSource, SubtitleTrack } from './types'

/** Whether the menu has anything to choose: more than one audio track, or any subtitles. */
export function hasChoices(tracks: MediaTracks): boolean {
  return tracks.audio.length > 1 || tracks.subtitles.length > 0
}

/** The language code in capitals, or '' when the file does not say. */
function languageCode(language: string): string {
  return language === 'und' ? '' : language.toUpperCase()
}

function trackName(title: string | null, language: string, number: number, t: Translate): string {
  const code = languageCode(language)
  if (title) {
    return code ? `${title} · ${code}` : title
  }
  return code || t('player.trackNumber', { number })
}

/** What an audio track is called in the menus. */
export function audioLabel(track: AudioTrack, t: Translate): string {
  const name = trackName(track.title, track.language, track.index + 1, t)
  return track.channels !== null && track.channels > 2 ? `${name} · ${track.channels} ch` : name
}

/** What a subtitle track is called in the menus. `position` is its place in the list. */
export function subtitleLabel(track: SubtitleTrack, position: number, t: Translate): string {
  const name = trackName(track.title, track.language, position + 1, t)
  return track.source === 'file' ? `${name} · ${track.format.toUpperCase()}` : name
}

/**
 * The tracks of the source, read when it changes. `tracks` is null while they are not known, or when
 * the server cannot say (then the player shows no menu). `reload` reads them again, after a subtitle
 * was saved beside the file.
 */
export function useTracks(source: PlayerSource, enabled: boolean): { tracks: MediaTracks | null; reload: () => void } {
  const [tracks, setTracks] = useState<MediaTracks | null>(null)
  const [round, setRound] = useState(0)
  const { id, loadTracks } = source

  useEffect(() => {
    if (!enabled) return
    let cancelled = false
    loadTracks()
      .then((value) => !cancelled && setTracks(value))
      .catch(() => !cancelled && setTracks(null))
    return () => {
      cancelled = true
    }
    // The source's functions may be new on every render: the file is named by its id.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [id, enabled, round])

  return { tracks: enabled ? tracks : null, reload: () => setRound((value) => value + 1) }
}
