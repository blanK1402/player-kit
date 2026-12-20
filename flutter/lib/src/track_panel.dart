import 'package:flutter/material.dart';

import 'texts.dart';
import 'theme.dart';
import 'types.dart';

/// One track of the menu.
class TrackChoice {
  const TrackChoice({required this.key, required this.label, required this.selected, required this.choose});

  final String key;
  final String label;
  final bool selected;
  final Future<void> Function() choose;
}

/// The language code in capitals, or '' when the file does not say.
String _code(String language) => language == 'und' || language.isEmpty ? '' : language.toUpperCase();

/// A track's name in the menus, as on the web: `Title · ES`, `ES`, or `Pista 2`.
String trackName(String? title, String language, int number, Translate t) {
  final code = _code(language);
  if (title != null && title.isNotEmpty) return code.isEmpty ? title : '$title · $code';
  return code.isEmpty ? t('player.trackNumber', {'number': number}) : code;
}

String audioLabel(AudioTrackInfo track, Translate t) {
  final name = trackName(track.title, track.language, track.index + 1, t);
  return track.channels != null && track.channels! > 2 ? '$name · ${track.channels} ch' : name;
}

String subtitleLabel(SubtitleTrackInfo track, int position, Translate t) {
  final name = trackName(track.title, track.language, position + 1, t);
  return track.source == 'file' ? '$name · ${track.format.toUpperCase()}' : name;
}

/// The web kit's track menu (`TrackMenu.tsx`): a dark panel over the bottom right of the video with
/// the audio tracks, the subtitles and, when the account may, the search of subtitles online.
class TrackPanel extends StatefulWidget {
  const TrackPanel({
    super.key,
    required this.t,
    required this.theme,
    required this.audio,
    required this.subtitles,
    required this.subtitlesOff,
    required this.onSubtitlesOff,
    required this.language,
    required this.maxHeight,
    required this.onClose,
    required this.onSaved,
    this.service,
  });

  final Translate t;
  final PlayerKitTheme theme;
  final List<TrackChoice> audio;
  final List<TrackChoice> subtitles;
  final bool subtitlesOff;
  final Future<void> Function() onSubtitlesOff;
  final SubtitleService? service;
  final PlayerLanguage language;
  final double maxHeight;
  final VoidCallback onClose;
  final VoidCallback onSaved;

  @override
  State<TrackPanel> createState() => _TrackPanelState();
}

class _TrackPanelState extends State<TrackPanel> {
  bool _search = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final width = MediaQuery.sizeOf(context).width;
    final hasChoices = widget.audio.length > 1 || widget.subtitles.isNotEmpty;
    return Material(
      color: const Color(0xF2141414),
      borderRadius: BorderRadius.circular(10),
      elevation: 12,
      shadowColor: Colors.black,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: 200,
          maxWidth: _search ? (width * 0.92).clamp(200, 380) : width * 0.8,
          maxHeight: widget.maxHeight,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(10),
          child: _search && widget.service != null
              ? SizedBox(
                  width: (width * 0.92).clamp(200, 380) - 20,
                  child: _SearchView(
                    t: t,
                    theme: widget.theme,
                    service: widget.service!,
                    language: widget.language,
                    onBack: () => setState(() => _search = false),
                    onSaved: widget.onSaved,
                  ),
                )
              : IntrinsicWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!hasChoices) _Empty(t('player.noTracks'), widget.theme),
                      if (widget.audio.length > 1) ...[
                        _GroupTitle(t('player.audio')),
                        for (final choice in widget.audio) _Option(label: choice.label, selected: choice.selected, onTap: () => _pick(choice.choose)),
                        const SizedBox(height: 12),
                      ],
                      if (widget.subtitles.isNotEmpty) ...[
                        _GroupTitle(t('player.subtitles')),
                        _Option(label: t('player.subtitlesOff'), selected: widget.subtitlesOff, onTap: () => _pick(widget.onSubtitlesOff)),
                        for (final choice in widget.subtitles) _Option(label: choice.label, selected: choice.selected, onTap: () => _pick(choice.choose)),
                      ],
                      if (widget.service != null) ...[
                        const SizedBox(height: 6),
                        const Divider(height: 1, color: Color(0x24FFFFFF)),
                        _Option(label: t('player.findSubtitles'), icon: Icons.search, onTap: () => setState(() => _search = true)),
                      ],
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Future<void> _pick(Future<void> Function() choose) async {
    widget.onClose();
    await choose();
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
        child: Text(text.toUpperCase(),
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: Colors.white.withValues(alpha: 0.7))),
      );
}

class _Option extends StatelessWidget {
  const _Option({required this.label, required this.onTap, this.selected = false, this.icon});

  final String label;
  final bool selected;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              SizedBox(
                width: 16,
                child: icon != null ? Icon(icon, size: 16, color: Colors.white) : (selected ? const Icon(Icons.check, size: 16, color: Colors.white) : null),
              ),
              const SizedBox(width: 8),
              Flexible(child: Text(label, style: TextStyle(fontSize: 14, fontWeight: selected ? FontWeight.w600 : FontWeight.w400))),
            ],
          ),
        ),
      );
}

class _Empty extends StatelessWidget {
  const _Empty(this.text, this.theme);

  final String text;
  final PlayerKitTheme theme;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 240),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(text, style: TextStyle(fontSize: 13, height: 1.4, color: theme.muted)),
        ),
      );
}

/// The language last searched in, for this run of the app (the web keeps it on the device).
String? _rememberedLanguage;

/// The web kit's `SubtitleSearchPanel`: looks up the subtitles of the file on OpenSubtitles and
/// saves the chosen one beside it, synced to it, so it shows in the menu at once.
class _SearchView extends StatefulWidget {
  const _SearchView({required this.t, required this.theme, required this.service, required this.language, required this.onBack, required this.onSaved});

  final Translate t;
  final PlayerKitTheme theme;
  final SubtitleService service;
  final PlayerLanguage language;
  final VoidCallback onBack;
  final VoidCallback onSaved;

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  late String _language = _rememberedLanguage ?? widget.language.name;
  bool? _configured;
  List<SubtitleResult>? _results;
  bool _searching = false;
  int? _busy;
  ({bool ok, String text, SubtitleResult? replace})? _note;

  @override
  void initState() {
    super.initState();
    widget.service.configured().then((value) {
      if (mounted) setState(() => _configured = value);
    }).catchError((_) {
      if (mounted) setState(() => _configured = false);
    });
  }

  Future<void> _search() async {
    setState(() {
      _searching = true;
      _note = null;
    });
    try {
      final results = await widget.service.search(_language);
      if (mounted) setState(() => _results = results);
    } catch (_) {
      if (mounted) {
        setState(() {
          _results = null;
          _note = (ok: false, text: widget.t('subtitles.searchFailed'), replace: null);
        });
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _save(SubtitleResult result, bool replace) async {
    final t = widget.t;
    setState(() {
      _busy = result.fileId;
      _note = null;
    });
    try {
      final saved = await widget.service.download(fileId: result.fileId, language: result.language, replace: replace);
      final remaining = saved.remaining == null ? '' : ' ${t('subtitles.remaining', {'count': saved.remaining!})}';
      final unsynced = saved.synced ? '' : ' ${t('subtitles.notSynced')}';
      if (mounted) setState(() => _note = (ok: true, text: '${t('subtitles.saved', {'name': saved.fileName})}$remaining$unsynced', replace: null));
      widget.onSaved();
    } catch (error) {
      final code = widget.service.errorCode(error);
      final note = switch (code) {
        'subtitle_exists' => (ok: false, text: t('subtitles.exists', {'name': result.language}), replace: result),
        'opensubtitles_limit' => (ok: false, text: t('subtitles.limit'), replace: null),
        _ => (ok: false, text: t('subtitles.downloadFailed'), replace: null),
      };
      if (mounted) setState(() => _note = note);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final theme = widget.theme;
    final note = _note;
    final results = _results;
    final action = TextButton.styleFrom(
      backgroundColor: theme.accent,
      foregroundColor: theme.onAccent,
      disabledBackgroundColor: theme.accent.withValues(alpha: 0.4),
      textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      minimumSize: const Size(0, 36),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: widget.onBack,
            style: TextButton.styleFrom(foregroundColor: Colors.white, textStyle: const TextStyle(fontWeight: FontWeight.w600)),
            icon: const Icon(Icons.arrow_back, size: 16),
            label: Text(t('player.findSubtitles')),
          ),
        ),
        if (_configured == false) _Empty(t('subtitles.notConfigured'), theme),
        if (_configured != false) ...[
          _GroupTitle(t('subtitles.languages')),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(6)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _language,
                      isExpanded: true,
                      dropdownColor: const Color(0xFF1E1E1E),
                      iconEnabledColor: Colors.white,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      items: [for (final (code, label) in subtitleLanguages) DropdownMenuItem(value: code, child: Text(label))],
                      onChanged: (value) => setState(() {
                        _language = value ?? _language;
                        _rememberedLanguage = _language;
                      }),
                    ),
                  ),
                ),
              ),
              TextButton(
                onPressed: _searching || _configured == null ? null : _search,
                style: action,
                child: Text(_searching ? t('subtitles.searching') : t('subtitles.search')),
              ),
            ],
          ),
        ],
        if (note != null)
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (note.ok ? Colors.white : theme.danger).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              spacing: 8,
              children: [
                Expanded(child: Text(note.text, style: TextStyle(fontSize: 13, color: note.ok ? Colors.white : theme.danger))),
                if (note.replace != null)
                  TextButton(onPressed: _busy != null ? null : () => _save(note.replace!, true), style: action, child: Text(t('subtitles.replace'))),
              ],
            ),
          ),
        if (results != null && results.isEmpty) _Empty(t('subtitles.noResults'), theme),
        if (results != null)
          for (final result in results)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                SizedBox(
                  width: 44,
                  child: Text(result.language.toUpperCase(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.accent)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(result.release ?? result.fileName ?? '', style: const TextStyle(fontSize: 13)),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          if (result.moviehashMatch) _Tag(t('subtitles.hashMatch'), color: theme.accent, ink: theme.onAccent),
                          if (result.fromTrusted) _Tag(t('subtitles.trusted')),
                          if (result.hearingImpaired) _Tag(t('subtitles.hearing')),
                          if (result.machineTranslated) _Tag(t('subtitles.machine')),
                          _Tag(t('subtitles.downloads', {'count': result.downloads})),
                        ],
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _busy != null ? null : () => _save(result, false),
                  style: action,
                  child: Text(_busy == result.fileId ? t('subtitles.searching') : t('subtitles.download')),
                ),
              ],
            ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, {this.color, this.ink});

  final String text;
  final Color? color;
  final Color? ink;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(color: color ?? Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)),
        child: Text(text, style: TextStyle(fontSize: 11, color: ink ?? Colors.white.withValues(alpha: 0.85))),
      );
}
