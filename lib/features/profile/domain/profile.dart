enum LocaleChoice { ru, kz, en }

enum Currency { kzt, usd, eur }

enum Appearance { system, light, dark }

class Preferences {
  final LocaleChoice language;
  final Currency currency;
  final Appearance appearance;
  final bool dropAlerts;
  const Preferences({
    this.language = LocaleChoice.ru,
    this.currency = Currency.kzt,
    this.appearance = Appearance.system,
    this.dropAlerts = true,
  });
}

enum Tier { member, plus, elite }

class Loyalty {
  final int points, lifetimeSpend;
  const Loyalty({required this.points, required this.lifetimeSpend});
  Tier get tier => lifetimeSpend >= 500000
      ? Tier.elite
      : lifetimeSpend >= 150000
      ? Tier.plus
      : Tier.member;
  double get progress => switch (tier) {
    Tier.member => lifetimeSpend / 150000,
    Tier.plus => (lifetimeSpend - 150000) / 350000,
    Tier.elite => 1.0,
  };
}

class Profile {
  final String accountId;
  final Uri? avatar;
  final Loyalty loyalty;
  final Preferences preferences;
  const Profile({
    required this.accountId,
    required this.loyalty,
    required this.preferences,
    this.avatar,
  });
}

class InboxMessage {
  final String id, title, body;
  final DateTime createdAt;
  final bool read;
  const InboxMessage({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.read = false,
  });
}
