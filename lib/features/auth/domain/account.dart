enum LoginMethod { email, google, apple, guest }

class Account {
  final String id, displayName;
  final String? email;
  final LoginMethod method;
  const Account({
    required this.id,
    required this.displayName,
    required this.method,
    this.email,
  });
  bool get isGuest => method == LoginMethod.guest;
}

class Session {
  final Account account;
  final DateTime issuedAt, expiresAt;
  const Session({
    required this.account,
    required this.issuedAt,
    required this.expiresAt,
  });
  bool validAt(DateTime time) =>
      !time.isBefore(issuedAt) && time.isBefore(expiresAt);
}
