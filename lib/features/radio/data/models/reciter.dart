/// One reciter from the mp3quran API.
class Reciter {
  const Reciter({required this.id, required this.name, this.letter = ''});

  factory Reciter.fromJson(Map<String, dynamic> json) {
    return Reciter(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      letter: (json['letter'] ?? '').toString(),
    );
  }

  final int id;
  final String name;
  final String letter;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'letter': letter};

  @override
  bool operator ==(Object other) =>
      other is Reciter && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);

  @override
  String toString() => 'Reciter($id, $name)';
}
