# player-kit

The video player of [LocalTube](https://github.com/blanK1402/localtube) and
[Yoru](https://github.com/blanK1402/yoru), as a React component that both apps share.

- Plays one file streamed by an API, with its **audio tracks** (each one a copy of the file with that
  track only) and its **subtitles** (WebVTT, from inside the file or beside it).
- **Find subtitles online**: given a `SubtitleService`, the track menu searches OpenSubtitles, saves
  the chosen one beside the file and shows it at once.
- Mouse and keyboard (space or `k`, arrows, `m`, `f`), and touch: double tap to seek 10 s, hold for
  2x, drag the sides for brightness and volume in full screen, drag the video down.
- A `short` variant for vertical videos: no bar, a tap plays or pauses, a double tap calls `onDoubleTap`.
- Texts in Spanish and English.

It ships its TypeScript source; the app's bundler (Vite) compiles it.

## Install

```sh
pnpm add github:blanK1402/player-kit#v0.1.0
```

Peer dependencies: `react` 19 and `lucide-react`. With Vite, leave it out of the dependency
pre-bundling so its CSS and source are handled as the app's own:

```ts
// vite.config.ts
optimizeDeps: { exclude: ['player-kit'] }
```

## Use

```tsx
import { Player, type PlayerSource, type SubtitleService } from 'player-kit'

const source: PlayerSource = {
  id: `episode-${id}`,
  fileUrl: (audio) => `/api/v1/local-videos/${id}/file${audio ? `?audio=${audio}` : ''}`,
  loadTracks: () => api.get(`/local-videos/${id}/tracks`),
  subtitleUrl: (trackId) => `/api/v1/local-videos/${id}/subtitles/${trackId}`,
}

<Player
  key={source.id}
  source={source}
  language="es"
  subtitles={isAdmin ? subtitleService : undefined}
  videoRef={videoRef}
  onEnded={playNext}
/>
```

Give the player a `key` per file: a new file is a new player.

`SubtitleService` wraps the API's OpenSubtitles routes: `configured()`, `search(languages)`,
`download({ file_id, language, replace })` and `errorCode(error)` (`subtitle_exists` asks whether to
replace; `opensubtitles_limit` says the daily limit was reached).

### What an app can add

| Prop | For |
| --- | --- |
| `videoRef` | The `<video>`, for the app's own work (saving the position). |
| `startAt` | Where to start once the length is known. |
| `takeElement`, `onMounted` | Play a `<video>` the app already has (a mini player, a video fetched ahead) and animate it in. |
| `overlay` | Something over the video that shows with the bar (a title). |
| `corner` | The bottom corner of the bar on phones (a channel, buttons). |
| `swipeDown` | Dragging the video down: where it shrinks into and what happens when it is let go. |

## Look

The player is dark over the video. It takes these CSS variables from the app: `--accent` (progress
and focus), `--text-muted`, `--danger`, and the font sizes `--fs-xs`, `--fs-sm`, `--fs-md`,
`--fs-base`. Its classes start with `local-player` and `track-menu`, so an app can restyle a part.

## Check

```sh
pnpm install
pnpm check
```

## Licence

MIT.
