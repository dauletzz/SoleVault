class Favorites {
  final String accountId;
  final Set<String> productIds;
  Favorites(this.accountId, Iterable<String> products)
    : productIds = Set.unmodifiable(products);
  Favorites toggle(String id) {
    final next = productIds.toSet();
    if (!next.add(id)) next.remove(id);
    return Favorites(accountId, next);
  }
}
