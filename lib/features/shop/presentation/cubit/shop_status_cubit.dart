import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/shop_entities.dart';

sealed class ShopStatusState extends Equatable {
  const ShopStatusState();

  @override
  List<Object?> get props => [];
}

class ShopStatusLoading extends ShopStatusState {
  const ShopStatusLoading();
}

class ShopStatusLoaded extends ShopStatusState {
  const ShopStatusLoaded(this.shop);
  final Shop? shop;

  @override
  List<Object?> get props => [shop];
}

class ShopStatusError extends ShopStatusState {
  const ShopStatusError(this.message, {this.lastKnownShop});
  final String message;
  final Shop? lastKnownShop;

  @override
  List<Object?> get props => [message, lastKnownShop];
}

class ShopStatusCubit extends Cubit<ShopStatusState> {
  ShopStatusCubit(this._shopRepository) : super(const ShopStatusLoading());

  final ShopRepository _shopRepository;
  StreamSubscription<Shop?>? _sub;
  Timer? _pollTimer;
  String? _ownerId;

  Future<void> watchOwnerShop(String ownerId) async {
    if (_ownerId == ownerId && _sub != null) return;
    _ownerId = ownerId;
    unawaited(_sub?.cancel());
    _pollTimer?.cancel();
    emit(const ShopStatusLoading());
    _sub = _shopRepository.watchMyShop(ownerId).listen(
      (shop) {
        emit(ShopStatusLoaded(shop));
        if (shop != null && shop.status == ShopStatus.approved) {
          _pollTimer?.cancel();
        }
      },
      onError: (e) {
        final current = state;
        final last = current is ShopStatusLoaded ? current.shop : null;
        emit(ShopStatusError(e.toString(), lastKnownShop: last));
      },
    );
    _pollTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => refresh(),
    );
  }

  Future<void> refresh() async {
    final ownerId = _ownerId;
    if (ownerId == null) return;
    try {
      final shop = await _shopRepository.getMyShop(ownerId);
      emit(ShopStatusLoaded(shop));
    } catch (e) {
      final current = state;
      final last = current is ShopStatusLoaded ? current.shop : null;
      emit(ShopStatusError(e.toString(), lastKnownShop: last));
    }
  }

  Future<void> resubmit(Shop updatedShop) async {
    final resubmitted = await _shopRepository.resubmitShop(updatedShop);
    emit(ShopStatusLoaded(resubmitted));
  }

  Future<void> clear() async {
    _ownerId = null;
    _pollTimer?.cancel();
    _pollTimer = null;
    emit(const ShopStatusLoading());
    await _sub?.cancel();
    _sub = null;
  }

  @override
  Future<void> close() async {
    _pollTimer?.cancel();
    await _sub?.cancel();
    return super.close();
  }
}
