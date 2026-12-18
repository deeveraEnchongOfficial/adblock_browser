import '../adblock/filter_rule.dart';

/// Guesses the [ContentType] of a request from its URL's file extension.
/// Android's WebResourceRequest doesn't expose a resource type, so this is a
/// best-effort heuristic used for `$type` filter options.
ContentType guessContentType(Uri url) {
  final path = url.path.toLowerCase();
  final dot = path.lastIndexOf('.');
  if (dot < 0 || dot == path.length - 1) return ContentType.other;
  final ext = path.substring(dot + 1);
  return switch (ext) {
    'js' || 'mjs' => ContentType.script,
    'png' || 'jpg' || 'jpeg' || 'gif' || 'webp' || 'svg' || 'ico' || 'avif' =>
      ContentType.image,
    'css' => ContentType.stylesheet,
    'woff' || 'woff2' || 'ttf' || 'otf' || 'eot' => ContentType.font,
    'mp4' || 'webm' || 'mp3' || 'ogg' || 'wav' || 'm3u8' || 'ts' =>
      ContentType.media,
    'json' || 'xml' => ContentType.xhr,
    'html' || 'htm' => ContentType.document,
    _ => ContentType.other,
  };
}
