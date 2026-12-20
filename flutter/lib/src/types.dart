/// What the apps give the player, as in the web kit's `types.ts`.
library;

/// An audio track of a file, as the server lists it (`GET .../tracks`).
class AudioTrackInfo {
  const AudioTrackInfo({required this.index, required this.language, this.title, this.channels});

  factory AudioTrackInfo.fromJson(Map<String, dynamic> json) => AudioTrackInfo(
        index: (json['index'] as num?)?.toInt() ?? 0,
        language: json['language'] as String? ?? 'und',
        title: json['title'] as String?,
        channels: (json['channels'] as num?)?.toInt(),
      );

  final int index;
  final String language;
  final String? title;
  final int? channels;
}

/// A subtitle track of a file, as the server lists it. `source` is `embedded` (inside the file) or
/// `file` (an SRT or VTT beside it); `format` is the codec or the extension.
class SubtitleTrackInfo {
  const SubtitleTrackInfo({required this.id, required this.language, required this.source, required this.format, this.title});

  factory SubtitleTrackInfo.fromJson(Map<String, dynamic> json) => SubtitleTrackInfo(
        id: json['id'].toString(),
        language: json['language'] as String? ?? 'und',
        title: json['title'] as String?,
        source: json['source'] as String? ?? 'file',
        format: json['format'] as String? ?? '',
      );

  final String id;
  final String language;
  final String? title;
  final String source;
  final String format;
}

/// What `GET .../tracks` answers in LocalTube and Yoru (subs-kit's `tracks_of`).
class MediaTracks {
  const MediaTracks({this.audio = const [], this.subtitles = const []});

  factory MediaTracks.fromJson(Map<String, dynamic> json) => MediaTracks(
        audio: [for (final item in json['audio'] as List? ?? const []) AudioTrackInfo.fromJson(item as Map<String, dynamic>)],
        subtitles: [for (final item in json['subtitles'] as List? ?? const []) SubtitleTrackInfo.fromJson(item as Map<String, dynamic>)],
      );

  final List<AudioTrackInfo> audio;
  final List<SubtitleTrackInfo> subtitles;
}

/// Where the player reads a file from. `url` is an address on the server, or a path on the phone.
/// With `loadTracks` and `subtitleUrl` (the file is on the server) the menu names the tracks as
/// the server does and offers the subtitle files beside the video; without them (a file kept on the
/// phone) it offers what is inside the file.
class PlayerSource {
  const PlayerSource({required this.id, required this.url, this.loadTracks, this.subtitleUrl});

  /// Names the file: when it changes, the tracks are read again.
  final String id;
  final String url;
  final Future<MediaTracks> Function()? loadTracks;

  /// A subtitle track of the server as WebVTT.
  final String Function(String trackId)? subtitleUrl;
}

/// One subtitle an OpenSubtitles search found.
class SubtitleResult {
  const SubtitleResult({
    required this.fileId,
    required this.language,
    this.release,
    this.fileName,
    this.downloads = 0,
    this.hearingImpaired = false,
    this.fromTrusted = false,
    this.machineTranslated = false,
    this.moviehashMatch = false,
  });

  factory SubtitleResult.fromJson(Map<String, dynamic> json) => SubtitleResult(
        fileId: (json['file_id'] as num).toInt(),
        language: json['language'] as String? ?? '',
        release: json['release'] as String?,
        fileName: json['file_name'] as String?,
        downloads: (json['downloads'] as num?)?.toInt() ?? 0,
        hearingImpaired: json['hearing_impaired'] as bool? ?? false,
        fromTrusted: json['from_trusted'] as bool? ?? false,
        machineTranslated: json['machine_translated'] as bool? ?? false,
        moviehashMatch: json['moviehash_match'] as bool? ?? false,
      );

  final int fileId;
  final String language;
  final String? release;
  final String? fileName;
  final int downloads;
  final bool hearingImpaired;
  final bool fromTrusted;
  final bool machineTranslated;

  /// Made for this exact file: the same release.
  final bool moviehashMatch;
}

/// What a subtitle download saved beside the file.
class SubtitleDownload {
  const SubtitleDownload({required this.fileName, required this.language, this.remaining, this.synced = true});

  factory SubtitleDownload.fromJson(Map<String, dynamic> json) => SubtitleDownload(
        fileName: json['file_name'] as String? ?? '',
        language: json['language'] as String? ?? '',
        remaining: (json['remaining'] as num?)?.toInt(),
        synced: json['synced'] as bool? ?? true,
      );

  final String fileName;
  final String language;
  final int? remaining;

  /// False when it could not be moved to the video's timing; the file is the original.
  final bool synced;
}

/// The OpenSubtitles search of the file (the API's `/opensubtitles/...` routes). Given to the player,
/// its track menu offers "find subtitles online"; leave it out for accounts that may not use it.
class SubtitleService {
  const SubtitleService({required this.configured, required this.search, required this.download, required this.errorCode});

  /// Whether the server has an OpenSubtitles key and account.
  final Future<bool> Function() configured;

  /// The subtitles of the file in these languages (comma separated: `es,en`).
  final Future<List<SubtitleResult>> Function(String languages) search;

  /// Saves one beside the file, over the one of its language when `replace` is set.
  final Future<SubtitleDownload> Function({required int fileId, required String language, required bool replace}) download;

  /// The code of a refused call (`subtitle_exists`, `opensubtitles_limit`), or null for any other failure.
  final String? Function(Object error) errorCode;
}
