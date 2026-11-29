import 'json_utils.dart';

/// Video dimostrativo associato a un esercizio.
/// `source`: "sample" = video di esempio con licenza libera (segnaposto),
/// "admin" = video caricato o collegato dall'amministratore.
class ExerciseVideo {
  const ExerciseVideo({
    required this.id,
    required this.exerciseId,
    required this.url,
    this.title = '',
    this.source = 'sample',
    this.isDownloadAllowed = false,
    this.sortOrder = 0,
  });

  final String id;
  final String exerciseId;
  final String url;
  final String title;
  final String source;
  final bool isDownloadAllowed;
  final int sortOrder;

  bool get isSample => source == 'sample';

  Map<String, Object?> toMap() => {
    'id': id,
    'exercise_id': exerciseId,
    'url': url,
    'title': title,
    'source': source,
    'is_download_allowed': isDownloadAllowed,
    'sort_order': sortOrder,
  };

  factory ExerciseVideo.fromMap(Map<String, Object?> m) => ExerciseVideo(
    id: m['id'] as String,
    exerciseId: m['exercise_id'] as String,
    url: m['url'] as String? ?? '',
    title: m['title'] as String? ?? '',
    source: m['source'] as String? ?? 'sample',
    isDownloadAllowed: toBool(m['is_download_allowed']),
    sortOrder: toInt(m['sort_order']),
  );
}
