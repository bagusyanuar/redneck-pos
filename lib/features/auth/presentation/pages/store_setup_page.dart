import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/auth/domain/usecases/prepare_local_setup_usecase.dart';
import 'package:redneck_pos/features/auth/presentation/pages/create_pin_page.dart';
import 'package:redneck_pos/features/auth/presentation/widgets/auth_header_section.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_text_field.dart';

/// First-install store setup page collecting required Store Name plus
/// optional collapsible Outlet Name and Device Code.
class StoreSetupPage extends StatefulWidget {
  const StoreSetupPage({super.key});

  @override
  State<StoreSetupPage> createState() => _StoreSetupPageState();
}

class _StoreSetupPageState extends State<StoreSetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _storeNameController = TextEditingController();
  final _outletNameController = TextEditingController(
    text: PrepareLocalSetupUseCase.defaultOutletName,
  );
  final _deviceCodeController = TextEditingController(
    text: PrepareLocalSetupUseCase.defaultDeviceCode,
  );
  bool _showAdvanced = false;

  @override
  void dispose() {
    _storeNameController.dispose();
    _outletNameController.dispose();
    _deviceCodeController.dispose();
    super.dispose();
  }

  void _handleContinue() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final storeName = _storeNameController.text.trim();
    final outletName = _outletNameController.text.trim();
    final deviceCode = _deviceCodeController.text.trim().toUpperCase();

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CreatePinPage(
          storeName: storeName,
          outletName: outletName.isEmpty
              ? PrepareLocalSetupUseCase.defaultOutletName
              : outletName,
          deviceCode: deviceCode.isEmpty
              ? PrepareLocalSetupUseCase.defaultDeviceCode
              : deviceCode,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(
                    PosTokens.screenPadding * 1.25,
                    PosTokens.screenPadding * 1.25,
                    PosTokens.screenPadding * 1.25,
                    PosTokens.screenPadding,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 8),
                          const AuthHeaderSection(
                            icon: LucideIcons.store,
                            badge: RBadge(
                              label: 'Mode Lite • 100% Offline',
                              tone: RBadgeTone.teal,
                              showDot: true,
                            ),
                            title: 'Siapkan Profil Toko',
                            subtitle: 'Cukup isi nama toko sekali saja. Seluruh data tersimpan aman langsung di perangkat ini tanpa perlu internet.',
                          ),
                          const SizedBox(height: 24),
                          RepaintBoundary(
                            child: RCard(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  RTextField(
                                    key: const ValueKey('store_name_field'),
                                    controller: _storeNameController,
                                    label: 'Nama Toko / Usaha',
                                    isRequired: true,
                                    hint: 'Contoh: Kedai Kopi Senja',
                                    prefixIcon: const Icon(LucideIcons.store),
                                    textCapitalization:
                                        TextCapitalization.words,
                                    textInputAction: TextInputAction.done,
                                    size: RTextFieldSize.large,
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return 'Nama toko wajib diisi.';
                                      }
                                      return null;
                                    },
                                    onFieldSubmitted: (_) => _handleContinue(),
                                  ),
                                  const SizedBox(height: 16),
                                  InkWell(
                                    key: const ValueKey('advanced_toggle'),
                                    onTap: () {
                                      setState(() {
                                        _showAdvanced = !_showAdvanced;
                                      });
                                    },
                                    borderRadius: BorderRadius.circular(
                                      PosTokens.controlRadiusMedium,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            LucideIcons.slidersHorizontal,
                                            size: 16,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'Pengaturan Lanjutan (Opsional)',
                                              style: textTheme.labelLarge
                                                  ?.copyWith(
                                                    color: colorScheme
                                                        .onSurfaceVariant,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ),
                                          Icon(
                                            _showAdvanced
                                                ? LucideIcons.chevronUp
                                                : LucideIcons.chevronDown,
                                            size: 18,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  AnimatedCrossFade(
                                    duration: const Duration(milliseconds: 220),
                                    crossFadeState: _showAdvanced
                                        ? CrossFadeState.showSecond
                                        : CrossFadeState.showFirst,
                                    firstChild: const SizedBox.shrink(),
                                    secondChild: Padding(
                                      padding: const EdgeInsets.only(top: 12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          RTextField(
                                            key: const ValueKey(
                                              'outlet_name_field',
                                            ),
                                            controller: _outletNameController,
                                            label: 'Nama Outlet',
                                            hint: PrepareLocalSetupUseCase
                                                .defaultOutletName,
                                            prefixIcon: const Icon(
                                              LucideIcons.mapPin,
                                            ),
                                            textCapitalization:
                                                TextCapitalization.words,
                                            variant: RTextFieldVariant.tonal,
                                          ),
                                          const SizedBox(height: 14),
                                          RTextField(
                                            key: const ValueKey(
                                              'device_code_field',
                                            ),
                                            controller: _deviceCodeController,
                                            label: 'Kode Perangkat Kasir',
                                            hint: PrepareLocalSetupUseCase
                                                .defaultDeviceCode,
                                            helperText: 'Dipakai sebagai prefiks nomor struk offline (contoh: K1-261212-0001).',
                                            prefixIcon: const Icon(
                                              LucideIcons.smartphone,
                                            ),
                                            textCapitalization:
                                                TextCapitalization.characters,
                                            maxLength: 6,
                                            inputFormatters: [
                                              FilteringTextInputFormatter.allow(
                                                RegExp(r'[a-zA-Z0-9]'),
                                              ),
                                            ],
                                            variant: RTextFieldVariant.tonal,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  PosTokens.screenPadding * 1.25,
                  8,
                  PosTokens.screenPadding * 1.25,
                  PosTokens.screenPadding * 1.25,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: RButton(
                      key: const ValueKey('continue_to_pin_button'),
                      label: 'Lanjut Buat PIN',
                      size: RButtonSize.large,
                      borderRadius: 16,
                      leading: const Icon(LucideIcons.arrowRight, size: 18),
                      onPressed: _handleContinue,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
