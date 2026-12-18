class Review {
  final String id, productId, authorId, author, text;
  final DateTime createdAt;
  final Uri? avatar;
  final int stars, helpful;
  final List<Uri> photos;
  final bool verified;
  Review({
    required this.id,
    required this.productId,
    required this.authorId,
    required this.author,
    required this.text,
    required this.createdAt,
    required this.stars,
    required this.verified,
    this.avatar,
    this.helpful = 0,
    Iterable<Uri> photos = const [],
  }) : photos = List.unmodifiable(photos) {
    if (stars < 1 || stars > 5 || helpful < 0 || text.trim().isEmpty) {
      throw ArgumentError('Неверные данные отзыва');
    }
  }
}
