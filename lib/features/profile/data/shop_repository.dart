import '../../../core/data/vault.dart';

abstract interface class ShopRepository {
  Future<Data> load(String owner);
  Future<void> save(String owner, Data data);
}

class LocalShop implements ShopRepository {
  final Vault vault;
  const LocalShop(this.vault);
  @override
  Future<Data> load(String owner) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return await vault.read('shop.$owner') ?? {};
  }

  @override
  Future<void> save(String owner, Data data) =>
      vault.write('shop.$owner', data);
}
