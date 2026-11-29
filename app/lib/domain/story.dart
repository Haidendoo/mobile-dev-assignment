import 'puzzle.dart';

class StoryScene {
  StoryScene.fromJson(Map<String, dynamic> json)
    : id = json['scene_id'] as String,
      chapter = json['chapter_id'] as int,
      title = json['title'] as String,
      background = json['background_asset'] as String,
      theme = json['audio_theme_id'] as String,
      lines = (json['lines'] as List)
          .map(
            (line) => (
              speaker: line['speaker'] as String,
              text: line['text'] as String,
            ),
          )
          .toList() {
    if (chapter < 1 ||
        chapter > 3 ||
        lines.isEmpty ||
        lines.any((line) => line.speaker.isEmpty || line.text.isEmpty)) {
      throw const FormatException('Invalid story scene');
    }
  }
  final String id, title, background, theme;
  final int chapter;
  final List<({String speaker, String text})> lines;

  bool available(List<Level> levels, Set<String> completed) {
    if (id.endsWith('I')) return chapterUnlocked(chapter, levels, completed);
    final required = levels.where(
      (level) => id == 'ST-END' || level.chapter == chapter,
    );
    return required.isNotEmpty &&
        required.every((level) => completed.contains(level.key));
  }
}

class StoryCursor {
  const StoryCursor(
    this.scene,
    this.line,
    this.destination, {
    this.replay = false,
  });
  factory StoryCursor.fromJson(Map<String, dynamic> json) => StoryCursor(
    json['scene'] as String,
    json['line'] as int,
    json['destination'] as String,
    replay: json['replay'] == true,
  );
  final String scene, destination;
  final int line;
  final bool replay;
  Map<String, dynamic> toJson() => {
    'scene': scene,
    'line': line,
    'destination': destination,
    'replay': replay,
  };
}
