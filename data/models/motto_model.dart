class MottoModel {
  final String id;
  final DateTime date;
  final String content;
  final String? author;

  MottoModel({
    required this.id,
    required this.date,
    required this.content,
    this.author,
  });

  factory MottoModel.fromJson(Map<String, dynamic> json) {
    return MottoModel(
      id: json['id'] as String,
      date: DateTime.parse(json['tarih'] as String),
      content: json['icerik'] as String,
      author: json['yazar'] as String?,
    );
  }
}
