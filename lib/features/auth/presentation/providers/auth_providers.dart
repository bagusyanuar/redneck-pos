import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:redneck_pos/core/config/mock_flags.dart';
import 'package:redneck_pos/core/database/database_provider.dart';
import 'package:redneck_pos/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:redneck_pos/features/auth/data/datasources/auth_mock_datasource.dart';
import 'package:redneck_pos/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:redneck_pos/features/auth/domain/entities/local_account_session.dart';
import 'package:redneck_pos/features/auth/domain/repositories/auth_repository.dart';
import 'package:redneck_pos/features/auth/domain/services/pin_crypto_service.dart';
import 'package:redneck_pos/features/auth/domain/usecases/commit_local_setup_usecase.dart';
import 'package:redneck_pos/features/auth/domain/usecases/prepare_local_setup_usecase.dart';
import 'package:redneck_pos/features/auth/domain/usecases/reset_owner_pin_usecase.dart';
import 'package:redneck_pos/features/auth/domain/usecases/verify_owner_pin_usecase.dart';

/// Shared cryptographic helper for PIN & Recovery Key hashing/verification.
final pinCryptoServiceProvider = Provider<PinCryptoService>((ref) {
  return PinCryptoService();
});

/// Local datasource switched via [MockFlags.auth].
final authLocalDataSourceProvider = Provider<AuthLocalDataSource>((ref) {
  if (MockFlags.auth) {
    final mock = AuthMockDataSourceImpl();
    ref.onDispose(mock.dispose);
    return mock;
  }

  return AuthLocalDataSourceImpl(() => ref.read(appDatabaseProvider.future));
});

/// Auth repository managing offline local setup, PIN verification, and recovery.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    localDataSource: ref.watch(authLocalDataSourceProvider),
    cryptoService: ref.watch(pinCryptoServiceProvider),
  );
});

final prepareLocalSetupUseCaseProvider = Provider<PrepareLocalSetupUseCase>((
  ref,
) {
  return PrepareLocalSetupUseCase(ref.watch(pinCryptoServiceProvider));
});

final commitLocalSetupUseCaseProvider = Provider<CommitLocalSetupUseCase>((
  ref,
) {
  return CommitLocalSetupUseCase(ref.watch(authRepositoryProvider));
});

final verifyOwnerPinUseCaseProvider = Provider<VerifyOwnerPinUseCase>((ref) {
  return VerifyOwnerPinUseCase(
    ref.watch(authRepositoryProvider),
    ref.watch(pinCryptoServiceProvider),
  );
});

final resetOwnerPinUseCaseProvider = Provider<ResetOwnerPinUseCase>((ref) {
  return ResetOwnerPinUseCase(
    ref.watch(authRepositoryProvider),
    ref.watch(pinCryptoServiceProvider),
  );
});

/// Reactive stream of the active local store & owner account session.
final activeLocalAccountProvider = StreamProvider<LocalAccountSession?>((ref) {
  return ref.watch(authRepositoryProvider).watchActiveAccount();
});
