class Drop {
  final String productId;
  final DateTime releaseAt;
  const Drop(this.productId, this.releaseAt);
  Duration remaining(DateTime now) =>
      releaseAt.isAfter(now) ? releaseAt.difference(now) : Duration.zero;
}

class DailyReward {
  final String accountId;
  final int percent;
  final DateTime receivedAt;
  const DailyReward(this.accountId, this.percent, this.receivedAt);
  bool active(DateTime now) {
    final a = receivedAt.toLocal(), b = now.toLocal();
    return !now.isBefore(receivedAt) &&
        a.year == b.year &&
        a.month == b.month &&
        a.day == b.day;
  }
}
