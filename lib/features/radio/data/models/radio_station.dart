/// One live radio station from the mp3quran API.
class RadioStation {
  const RadioStation({
    required this.id,
    required this.name,
    required this.url,
  });

  factory RadioStation.fromJson(Map<String, dynamic> json) {
    return RadioStation(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      url: (json['url'] ?? '').toString(),
    );
  }

  final int id;
  final String name;
  final String url;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'url': url};

  @override
  bool operator ==(Object other) =>
      other is RadioStation && other.id == id && other.name == name && other.url == url;

  @override
  int get hashCode => Object.hash(id, name, url);

  @override
  String toString() => 'RadioStation($id, $name)';
}
