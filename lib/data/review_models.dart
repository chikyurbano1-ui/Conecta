class Review {
  const Review(this.bookingId, this.authorId, this.author, this.rating, this.comment);
  final String bookingId;
  final String authorId;
  final String author;
  final int rating;
  final String comment;
}

class Photo {
  const Photo(this.id, this.url);
  final String id;
  final String url;
}

String stars(num rating) => '★' * rating.round() + '☆' * (5 - rating.round());
