import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/validators.dart';
import 'package:sararia_portfolio/features/market/data/market_symbol_suggestion.dart';
import 'package:sararia_portfolio/features/market/data/models/market_search_result.dart';
import 'package:sararia_portfolio/features/market/presentation/pages/asset_search_page.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/asset_category_l10n.dart';
import 'package:sararia_portfolio/features/portfolio/providers/asset_management_controller.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/transaction_controller.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_error_view.dart';
import 'package:sararia_portfolio/shared/widgets/app_loading.dart';
import 'package:sararia_portfolio/shared/widgets/app_primary_button.dart';
import 'package:sararia_portfolio/shared/widgets/app_select_field.dart';
import 'package:sararia_portfolio/shared/widgets/app_text_field.dart';
import 'package:sararia_portfolio/shared/widgets/confirm_dialog.dart';

class AssetFormPage extends ConsumerStatefulWidget {
  const AssetFormPage({super.key, this.assetId});

  final String? assetId;

  @override
  ConsumerState<AssetFormPage> createState() => _AssetFormPageState();
}

class _AssetFormPageState extends ConsumerState<AssetFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  final _marketSymbolController = TextEditingController();
  AssetCategory _category = AssetCategory.other;
  Key _categoryFieldKey = UniqueKey();
  bool _didPopulate = false;

  // Prefill simbol Yahoo berhenti begitu user pernah mengetik di field itu
  // sendiri (termasuk mengosongkannya), supaya tidak menimpa pilihan user.
  bool _marketSymbolEditedByUser = false;

  bool get _isEditing => widget.assetId != null;

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _marketSymbolController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final assetId = widget.assetId;
    if (assetId != null) {
      final assetValue = ref.watch(assetDetailProvider(assetId));
      return assetValue.when(
        data: (asset) {
          if (asset == null) {
            return _AssetFormScaffold(
              title: l10n.editAssetTitle,
              child: AppErrorView(message: l10n.assetNotFoundFormMessage),
            );
          }

          _populateFromAsset(asset);
          return _AssetFormScaffold(
            title: l10n.editAssetTitle,
            child: _buildForm(context, asset),
          );
        },
        loading: () => _AssetFormScaffold(
          title: l10n.editAssetTitle,
          child: const AppLoading(),
        ),
        error: (error, stackTrace) => _AssetFormScaffold(
          title: l10n.editAssetTitle,
          child: const AppErrorView(),
        ),
      );
    }

    return _AssetFormScaffold(
      title: l10n.addAssetTitle,
      child: _buildForm(context, null),
    );
  }

  Widget _buildForm(BuildContext context, Asset? editingAsset) {
    final submitState = ref.watch(assetManagementControllerProvider);
    final l10n = context.l10n;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          if (!_isEditing) ...[
            OutlinedButton.icon(
              onPressed: submitState.isLoading ? null : _searchAsset,
              icon: const Icon(Icons.search),
              label: Text(l10n.assetSearchButton),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.assetSearchButtonHint,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
          AppTextField(
            label: l10n.assetNameLabel,
            controller: _nameController,
            validator: (value) => validateRequiredText(
              value,
              message: l10n.assetNameRequired,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: l10n.assetCodeLabel,
            controller: _codeController,
            validator: (value) => validateRequiredText(
              value,
              message: l10n.assetCodeRequired,
            ),
            onChanged: (_) => _maybeSuggestMarketSymbol(),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: l10n.marketSymbolLabel,
            helperText: l10n.marketSymbolHelper,
            controller: _marketSymbolController,
            onChanged: (_) => _marketSymbolEditedByUser = true,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppSelectField<AssetCategory>(
            key: _categoryFieldKey,
            label: l10n.commonCategoryLabel,
            initialValue: _category,
            options: [
              for (final category in AssetCategory.values)
                AppSelectOption(
                  value: category,
                  label: category.localizedLabel(l10n),
                ),
            ],
            onChanged: submitState.isLoading
                ? null
                : (value) {
                    setState(() => _category = value);
                    _maybeSuggestMarketSymbol();
                  },
          ),
          const SizedBox(height: AppSpacing.xl),
          AppPrimaryButton(
            label: _isEditing ? l10n.commonSaveChanges : l10n.addAssetTitle,
            isLoading: submitState.isLoading,
            onPressed: () => _submit(editingAsset),
          ),
          if (_isEditing && editingAsset != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppDeleteButton(
              label: l10n.deleteAssetButton,
              onPressed: submitState.isLoading
                  ? null
                  : () => _deleteAsset(editingAsset),
            ),
          ],
        ],
      ),
    );
  }

  void _populateFromAsset(Asset asset) {
    if (_didPopulate) {
      return;
    }

    _nameController.text = asset.name;
    _codeController.text = asset.code;
    _category = asset.category;
    _marketSymbolController.text = asset.marketSymbol ?? '';
    // Mode edit menampilkan nilai tersimpan apa adanya, tanpa prefill
    // otomatis menimpanya saat kategori/kode di form ini diubah.
    _marketSymbolEditedByUser = true;
    _didPopulate = true;
  }

  /// Isi otomatis simbol Yahoo dari kategori + kode, hanya di mode tambah
  /// dan hanya selama user belum pernah mengedit field simbol sendiri.
  void _maybeSuggestMarketSymbol() {
    if (_isEditing || _marketSymbolEditedByUser) {
      return;
    }
    final suggestion = suggestMarketSymbol(_category, _codeController.text);
    _marketSymbolController.text = suggestion ?? '';
  }

  /// Buka pencarian saham & kripto; hasil yang dipilih mengisi nama, kode,
  /// kategori, dan simbol. Semua field tetap bisa diubah sesudahnya.
  Future<void> _searchAsset() async {
    final result = await Navigator.of(context).push<MarketSearchResult>(
      MaterialPageRoute(builder: (_) => const AssetSearchPage()),
    );
    if (result == null || !mounted) {
      return;
    }
    setState(() {
      _nameController.text = result.name;
      _codeController.text = result.code;
      _marketSymbolController.text = result.symbol;
      _category = result.category;
      // Simbol dari pencarian sudah pasti; jangan ditimpa tebakan prefill.
      _marketSymbolEditedByUser = true;
      // AppSelectField memakai initialValue, jadi perlu dibangun ulang.
      _categoryFieldKey = UniqueKey();
    });
  }

  Future<void> _submit(Asset? editingAsset) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      String? createdId;
      if (editingAsset == null) {
        createdId = await ref
            .read(assetManagementControllerProvider.notifier)
            .createAsset(
              name: _nameController.text,
              code: _codeController.text,
              category: _category,
              marketSymbol: _marketSymbolController.text,
            );
      } else {
        await ref
            .read(assetManagementControllerProvider.notifier)
            .updateAsset(
              editingAsset.copyWith(
                name: _nameController.text,
                code: _codeController.text,
                category: _category,
                marketSymbol: _marketSymbolController.text,
              ),
            );
      }

      if (!mounted) {
        return;
      }
      // Id aset baru dikembalikan supaya pemanggil (mis. form catat nilai)
      // bisa langsung memilihnya.
      context.pop(createdId);
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      _showError(error);
    }
  }

  Future<void> _deleteAsset(Asset asset) async {
    final l10n = context.l10n;
    // Aset bertransaksi tidak bisa dihapus: beri tahu sebelum minta
    // konfirmasi, bukan sesudahnya.
    final txs = await ref
        .read(transactionRepositoryProvider)
        .listTransactions(assetId: asset.id);
    if (!mounted) {
      return;
    }
    if (txs.isNotEmpty) {
      _showError(const AssetHasHoldingException());
      return;
    }
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.deleteAssetTitle,
      message: l10n.deleteAssetMessage(asset.name),
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );

    if (!confirmed) {
      return;
    }

    try {
      await ref
          .read(assetManagementControllerProvider.notifier)
          .deleteAsset(asset.id);
      if (!mounted) {
        return;
      }
      context.pop();
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      _showError(error);
    }
  }

  void _showError(Object error) {
    final l10n = context.l10n;
    final message = switch (error) {
      AssetHasHoldingException() => l10n.assetHasHoldingMessage,
      ValidationException(:final failure) => validationMessage(l10n, failure),
      _ => l10n.assetSaveFailedMessage,
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _AssetFormScaffold extends StatelessWidget {
  const _AssetFormScaffold({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(child: child),
    );
  }
}
