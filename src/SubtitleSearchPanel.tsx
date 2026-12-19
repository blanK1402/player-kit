import { useEffect, useState, type FormEvent } from 'react'
import { ArrowLeft } from 'lucide-react'

import { SUBTITLE_LANGUAGES, useSubtitleLanguage } from './subtitleLanguages'
import { useTexts } from './textsContext'
import type { SubtitleResult, SubtitleService } from './types'

interface SubtitleSearchPanelProps {
  /** The search of the file the subtitles are for. */
  service: SubtitleService
  /** The player's language, the first one looked up in. */
  language: string
  /** A subtitle was saved beside the video: the player reads its tracks again. */
  onSaved: () => void
  /** Back to the audio and subtitle choices. */
  onBack: () => void
}

/** The text of a note under the form: a refusal, or a saved file. `replace` is the result to save over the old file. */
interface Note {
  ok: boolean
  text: string
  replace?: SubtitleResult
}

/**
 * Inside the player's track menu: looks up the subtitles of the file on OpenSubtitles and saves the
 * chosen one beside it, synced to it, so it shows up in the menu at once.
 */
function SubtitleSearchPanel({ service, language: playerLanguage, onSaved, onBack }: SubtitleSearchPanelProps) {
  const t = useTexts()
  // The language is chosen from the shared list, and is remembered on this device.
  const [language, setLanguage] = useSubtitleLanguage(playerLanguage)
  const [configured, setConfigured] = useState<boolean | null>(null)
  const [results, setResults] = useState<SubtitleResult[] | null>(null)
  const [searching, setSearching] = useState(false)
  const [busyFile, setBusyFile] = useState<number | null>(null)
  const [note, setNote] = useState<Note | null>(null)

  useEffect(() => {
    let cancelled = false
    service
      .configured()
      .then((configured) => !cancelled && setConfigured(configured))
      .catch(() => !cancelled && setConfigured(false))
    return () => {
      cancelled = true
    }
  }, [service])

  const search = async (event: FormEvent) => {
    event.preventDefault()
    setSearching(true)
    setNote(null)
    try {
      setResults(await service.search(language))
    } catch {
      setResults(null)
      setNote({ ok: false, text: t('subtitles.searchFailed') })
    } finally {
      setSearching(false)
    }
  }

  const save = async (result: SubtitleResult, replace: boolean) => {
    setBusyFile(result.file_id)
    setNote(null)
    try {
      const saved = await service.download({ file_id: result.file_id, language: result.language, replace })
      const remaining = saved.remaining === null ? '' : ` ${t('subtitles.remaining', { count: saved.remaining })}`
      const unsynced = saved.synced ? '' : ` ${t('subtitles.notSynced')}`
      setNote({ ok: true, text: `${t('subtitles.saved', { name: saved.file_name })}${remaining}${unsynced}` })
      onSaved()
    } catch (reason) {
      const code = service.errorCode(reason)
      if (code === 'subtitle_exists') {
        setNote({ ok: false, text: t('subtitles.exists', { name: result.language }), replace: result })
      } else if (code === 'opensubtitles_limit') {
        setNote({ ok: false, text: t('subtitles.limit') })
      } else {
        setNote({ ok: false, text: t('subtitles.downloadFailed') })
      }
    } finally {
      setBusyFile(null)
    }
  }

  return (
    <div className="track-search">
      <button type="button" className="track-search__back" onClick={onBack}>
        <ArrowLeft size={16} aria-hidden="true" />
        {t('player.findSubtitles')}
      </button>

      {configured === false && <p className="track-menu__empty">{t('subtitles.notConfigured')}</p>}

      {configured !== false && (
        <form className="track-search__form" onSubmit={(event) => void search(event)}>
          <span className="track-search__label" aria-hidden="true">
            {t('subtitles.languages')}
          </span>
          <div className="track-search__row">
            <select
              className="track-search__select"
              value={language}
              aria-label={t('subtitles.languages')}
              onChange={(event) => setLanguage(event.target.value)}
            >
              {SUBTITLE_LANGUAGES.map((option) => (
                <option key={option.code} value={option.code}>
                  {option.label}
                </option>
              ))}
            </select>
            <button type="submit" className="track-search__action" disabled={searching || configured === null}>
              {searching ? t('subtitles.searching') : t('subtitles.search')}
            </button>
          </div>
        </form>
      )}

      {note && (
        <div className={note.ok ? 'track-search__note' : 'track-search__note track-search__note--error'} role="status">
          <span>{note.text}</span>
          {note.replace && (
            <button
              type="button"
              className="track-search__action"
              disabled={busyFile !== null}
              onClick={() => void save(note.replace as SubtitleResult, true)}
            >
              {t('subtitles.replace')}
            </button>
          )}
        </div>
      )}

      {results !== null && results.length === 0 && <p className="track-menu__empty">{t('subtitles.noResults')}</p>}

      {results !== null && results.length > 0 && (
        <ul className="track-search__results">
          {results.map((result) => (
            <li key={result.file_id} className="track-search__result">
              <span className="track-search__language">{result.language}</span>
              <span className="track-search__release">
                {result.release ?? result.file_name ?? ''}
                <span className="track-search__tags">
                  {result.moviehash_match && <span className="track-search__badge">{t('subtitles.hashMatch')}</span>}
                  {result.from_trusted && <span className="track-search__tag">{t('subtitles.trusted')}</span>}
                  {result.hearing_impaired && <span className="track-search__tag">{t('subtitles.hearing')}</span>}
                  {result.machine_translated && <span className="track-search__tag">{t('subtitles.machine')}</span>}
                  <span className="track-search__tag">{t('subtitles.downloads', { count: result.downloads })}</span>
                </span>
              </span>
              <button
                type="button"
                className="track-search__action"
                disabled={busyFile !== null}
                onClick={() => void save(result, false)}
              >
                {busyFile === result.file_id ? t('subtitles.searching') : t('subtitles.download')}
              </button>
            </li>
          ))}
        </ul>
      )}
    </div>
  )
}

export default SubtitleSearchPanel
