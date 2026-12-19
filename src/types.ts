import type { ReactNode } from 'react'

import type { PlayerLanguage } from './texts'
import type { ShrinkPath } from './shared'

/** An audio track of a file. `index` is the one `PlayerSource.fileUrl` takes. */
export interface AudioTrack {
  index: number
  language: string
  title: string | null
  channels: number | null
}

/** A subtitle track of a file. `id` is the one `PlayerSource.subtitleUrl` takes; the subtitles are WebVTT. */
export interface SubtitleTrack {
  id: string
  language: string
  title: string | null
  /** `embedded`: a text track inside the file. `file`: an SRT or VTT file beside it. */
  source: 'embedded' | 'file'
  /** The codec inside the file, or the extension of the file. */
  format: string
}

/** What `GET .../tracks` answers in LocalTube and Yoru (subs-kit's `tracks_of`). */
export interface MediaTracks {
  audio: AudioTrack[]
  subtitles: SubtitleTrack[]
}

/** Where the player reads a file and its tracks from. */
export interface PlayerSource {
  /** Names the file: when it changes, the tracks are read again. */
  id: string
  /** The whole file (`audio` 0), or a copy of it with only its audio track `audio`. */
  fileUrl: (audio: number) => string
  /** The audio and subtitle tracks of the file. */
  loadTracks: () => Promise<MediaTracks>
  /** A subtitle track as WebVTT. */
  subtitleUrl: (trackId: string) => string
}

/** One subtitle an OpenSubtitles search found. */
export interface SubtitleResult {
  file_id: number
  language: string
  release: string | null
  file_name: string | null
  downloads: number
  rating: number | null
  hearing_impaired: boolean
  from_trusted: boolean
  machine_translated: boolean
  /** Made for this exact file: the same release. */
  moviehash_match: boolean
}

/** What a subtitle download saved beside the file. */
export interface SubtitleDownload {
  file_name: string
  language: string
  remaining: number | null
  /** False when the subtitle could not be moved to the video's timing; the file is the original. */
  synced: boolean
}

/**
 * The OpenSubtitles search of the file (the API's `/opensubtitles/...` routes). Given to the player,
 * its track menu offers "find subtitles online"; leave it out for accounts that may not use it.
 */
export interface SubtitleService {
  /** Whether the server has an OpenSubtitles key and account. */
  configured: () => Promise<boolean>
  /** The subtitles of the file in these languages (comma separated: `es,en`). */
  search: (languages: string) => Promise<SubtitleResult[]>
  /** Saves one beside the file, over the one of its language when `replace` is set. */
  download: (choice: { file_id: number; language: string; replace: boolean }) => Promise<SubtitleDownload>
  /** The code of a refused call (`subtitle_exists`, `opensubtitles_limit`), or null for any other failure. */
  errorCode: (error: unknown) => string | null
}

/** Dragging the video down, as LocalTube does to send it to its mini player. */
export interface SwipeDown {
  /** Where the video shrinks into while it is dragged, or null to only follow the finger. */
  target: () => DOMRect | null
  /** While it shrinks toward the target: how far along it is, from 0 to 1. */
  onShrink?: (progress: number) => void
  /**
   * The finger let go after a long enough drag. `path` and `progress` say where the video is on its
   * way (`path` is null without a target). Return true when the video was taken away: the player
   * then leaves it alone; false puts it back in place.
   */
  onRelease: (release: {
    element: HTMLVideoElement
    frame: HTMLDivElement
    time: number
    path: ShrinkPath | null
    progress: number
  }) => boolean
  /** The drag ended with the video in place. */
  onCancel?: () => void
}

export interface PlayerProps {
  source: PlayerSource
  /** The language of the player's own texts. */
  language: PlayerLanguage
  /** Read the tracks (false while the file is not ready, or for a Short). Default true. */
  tracks?: boolean
  /** The OpenSubtitles search, when the account may use it. */
  subtitles?: SubtitleService
  onEnded?: () => void
  /** The file could not be played. */
  onError?: () => void
  /** On each time update, with the position and the length in seconds. */
  onProgress?: (time: number, duration: number) => void
  /** Starts again from the beginning when it ends, instead of calling `onEnded`. */
  loop?: boolean
  /**
   * `full`: the control bar and every gesture. `short`: a vertical video with no bar, only a thin
   * progress line; a tap plays or pauses it and a double tap calls `onDoubleTap`.
   */
  variant?: 'full' | 'short'
  /** `short`: a double tap, which likes or unlikes it. */
  onDoubleTap?: () => void
  /** `short`: whether it is liked now, for the icon a double tap shows. */
  liked?: boolean
  /** Filled with the <video> while the player is on the page (watch progress, mini player). */
  videoRef?: { current: HTMLVideoElement | null }
  /** A <video> to play instead of a new one (the mini player's, a Short fetched ahead); null for a new one. */
  takeElement?: () => HTMLVideoElement | null
  /** Once, when the <video> is first in the frame, with the frame (to animate it into place). */
  onMounted?: (frame: HTMLDivElement, element: HTMLVideoElement, taken: boolean) => void
  /** Where to start once the file's length is known, or null for its saved or first position. */
  startAt?: () => number | null
  /** Drawn over the video (the title, the channel); `visible` follows the control bar. */
  overlay?: (state: { visible: boolean }) => ReactNode
  /** The phone's bottom corner of the control bar (channel, subscribe, reactions). */
  corner?: (state: { fullscreen: boolean; landscape: boolean }) => ReactNode
  /** Dragging the video down. */
  swipeDown?: SwipeDown
}
