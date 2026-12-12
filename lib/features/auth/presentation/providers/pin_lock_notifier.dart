import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:redneck_pos/core/error/failure.dart';
import 'package:redneck_pos/features/auth/domain/entities/local_account_session.dart';
import 'package:redneck_pos/features/auth/domain/services/pin_crypto_service.dart';
import 'package:redneck_pos/features/auth/presentation/providers/auth_providers.dart';

/// State for the daily offline owner PIN lock screen and unlocked POS session.
class PinLockState {
  const PinLockState({
    this.isVerifying = false,
    this.isUnlocked = false,
    this.cooldownSeconds = 0,
    this.errorMessage,
    this.session,
    this.shakeVersion = 0,
  });

  final bool isVerifying;
  final bool isUnlocked;
  final int cooldownSeconds;
  final String? errorMessage;
  final LocalAccountSession? session;
  final int shakeVersion;

  bool get isLockedOut => cooldownSeconds > 0;

  PinLockState copyWith({
    bool? isVerifying,
    bool? isUnlocked,
    int? cooldownSeconds,
    String? errorMessage,
    bool clearError = false,
    LocalAccountSession? session,
    int? shakeVersion,
  }) {
    return PinLockState(
      isVerifying: isVerifying ?? this.isVerifying,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      cooldownSeconds: cooldownSeconds ?? this.cooldownSeconds,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      session: session ?? this.session,
      shakeVersion: shakeVersion ?? this.shakeVersion,
    );
  }
}

/// Manages daily PIN verification, persisted cooldown countdowns, and safe
/// session locking without erasing local SQLite data.
class PinLockNotifier extends Notifier<PinLockState> {
  Timer? _cooldownTimer;

  @override
  PinLockState build() {
    ref.onDispose(() {
      _cooldownTimer?.cancel();
    });
    return const PinLockState();
  }

  /// Syncs persisted cooldown status when entering [PinLockPage] so force-closing
  /// the app never clears an active 30-second lockout.
  void syncPersistedLockState(LocalAccountSession session) {
    final lockedUntil = session.owner.pinLockedUntil;
    if (lockedUntil == null) {
      if (state.session == null) {
        state = state.copyWith(session: session);
      }
      return;
    }

    final now = DateTime.now().toUtc();
    if (!lockedUntil.isAfter(now)) {
      state = state.copyWith(session: session, cooldownSeconds: 0);
      return;
    }

    final maxSeconds = PinCryptoService.cooldownDuration.inSeconds;
    final ceilSeconds = (lockedUntil.difference(now).inMilliseconds / 1000)
        .ceil()
        .clamp(1, maxSeconds);

    state = state.copyWith(
      session: session,
      cooldownSeconds: ceilSeconds,
      errorMessage:
          'Terlalu banyak percobaan PIN salah. Tunggu $ceilSeconds detik.',
    );
    _startCooldownTimer();
  }

  /// Verifies the 6-digit PIN and unlocks on match or starts countdown on lockout.
  Future<bool> submitPin(String pin) async {
    if (state.isVerifying || state.isLockedOut) return false;

    state = state.copyWith(isVerifying: true, clearError: true);
    final useCase = ref.read(verifyOwnerPinUseCaseProvider);
    final result = await useCase(pin);

    return result.fold(
      onSuccess: (session) {
        _cooldownTimer?.cancel();
        state = PinLockState(
          isVerifying: false,
          isUnlocked: true,
          cooldownSeconds: 0,
          session: session,
        );
        return true;
      },
      onError: (failure) {
        final cooldown = failure is AuthFailure
            ? failure.remainingCooldownSeconds
            : 0;
        state = state.copyWith(
          isVerifying: false,
          isUnlocked: false,
          cooldownSeconds: cooldown,
          errorMessage: failure.message,
          shakeVersion: state.shakeVersion + 1,
        );
        if (cooldown > 0) {
          _startCooldownTimer();
        }
        return false;
      },
    );
  }

  /// Marks the active session as unlocked (used after initial setup or PIN reset).
  void unlockWithSession(LocalAccountSession session) {
    _cooldownTimer?.cancel();
    state = PinLockState(
      isVerifying: false,
      isUnlocked: true,
      cooldownSeconds: 0,
      session: session,
    );
  }

  /// Locks the POS back to `PinLockPage` while keeping all local SQLite data.
  void lockSession() {
    _cooldownTimer?.cancel();
    state = state.copyWith(
      isVerifying: false,
      isUnlocked: false,
      cooldownSeconds: 0,
      clearError: true,
    );
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  void _startCooldownTimer() {
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final next = state.cooldownSeconds - 1;
      if (next <= 0) {
        timer.cancel();
        state = state.copyWith(cooldownSeconds: 0, clearError: true);
      } else {
        state = state.copyWith(
          cooldownSeconds: next,
          errorMessage:
              'Terlalu banyak percobaan PIN salah. Tunggu $next detik.',
        );
      }
    });
  }
}

final pinLockNotifierProvider = NotifierProvider<PinLockNotifier, PinLockState>(
  PinLockNotifier.new,
);
