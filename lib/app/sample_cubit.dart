import 'package:flutter_bloc/flutter_bloc.dart';
import '../features/catalog/domain/catalog.dart';
import '../features/product/domain/sneaker.dart';

sealed class SampleState {
  const SampleState();
}

class Fetching extends SampleState {
  const Fetching();
}

class Failed extends SampleState {
  const Failed();
}

class NoProducts extends SampleState {
  const NoProducts();
}

class Selection extends SampleState {
  final List<Sneaker> items;
  final int index, variant, photo;
  const Selection(
    this.items, {
    this.index = 0,
    this.variant = 0,
    this.photo = 0,
  });
  Sneaker get shoe => items[index];
  Colorway get color => shoe.variants[variant];
}

class SampleCubit extends Cubit<SampleState> {
  final CatalogRepository repository;
  SampleCubit(this.repository) : super(const Fetching());
  Future<void> load() async {
    emit(const Fetching());
    try {
      final result = await repository.fetch(limit: 100);
      if (isClosed) return;
      if (result.items.isEmpty) {
        emit(const NoProducts());
        return;
      }
      emit(Selection(result.items));
    } catch (e, stack) {
      if (isClosed) return;
      addError(e, stack);
      emit(const Failed());
    }
  }

  void step(int delta) {
    final s = state;
    if (s is Selection) {
      emit(Selection(s.items, index: (s.index + delta) % s.items.length));
    }
  }

  void recolor(int value) {
    final s = state;
    if (s is Selection && value >= 0 && value < s.shoe.variants.length) {
      emit(Selection(s.items, index: s.index, variant: value));
    }
  }

  void turn(int value) {
    final s = state;
    if (s is Selection && value >= 0 && value < s.color.photos.length) {
      emit(
        Selection(s.items, index: s.index, variant: s.variant, photo: value),
      );
    }
  }
}
