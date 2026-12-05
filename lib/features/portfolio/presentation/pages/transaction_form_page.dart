import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sararia_portfolio/core/router/route_names.dart';
import 'package:sararia_portfolio/core/storage/preferences_service.dart';
import 'package:sararia_portfolio/core/theme/app_colors.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/core/utils/currency_formatter.dart';
import 'package:sararia_portfolio/core/utils/decimal_input_formatter.dart';
import 'package:sararia_portfolio/core/utils/profit_loss_formatter.dart';
import 'package:sararia_portfolio/core/utils/rupiah_input_formatter.dart';
import 'package:sararia_portfolio/core/utils/validators.dart';
import 'package:sararia_portfolio/features/market/providers/market_providers.dart';
import 'package:sararia_portfolio/features/portfolio/data/market_valuation.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/portfolio_position.dart';
import 'package:sararia_portfolio/features/portfolio/domain/domain.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/price_input.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/utils/transaction_error_l10n.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/currency_picker.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/date_time_field.dart';
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/trade_amount_field.dart'
    show tradeCurrencies;
import 'package:sararia_portfolio/features/portfolio/presentation/widgets/transaction_tile.dart';
import 'package:sararia_portfolio/features/portfolio/providers/hide_balance_provider.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/sold_position_providers.dart';
import 'package:sararia_portfolio/features/portfolio/providers/transaction_controller.dart';
import 'package:sararia_portfolio/features/screenshot_import/data/gemini_screenshot_reader.dart';
import 'package:sararia_portfolio/features/screenshot_import/presentation/screenshot_fill_button.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';
import 'package:sararia_portfolio/shared/widgets/app_card.dart';
import 'package:sararia_portfolio/shared/widgets/app_error_view.dart';
import 'package:sararia_portfolio/shared/widgets/app_loading.dart';
import 'package:sararia_portfolio/shared/widgets/app_primary_button.dart';
import 'package:sararia_portfolio/shared/widgets/app_select_field.dart';
import 'package:sararia_portfolio/shared/widgets/app_text_field.dart';
import 'package:sararia_portfolio/shared/widgets/balance_text.dart';
import 'package:sararia_portfolio/shared/widgets/confirm_dialog.dart';
import 'package:uuid/uuid.dart';

/// Pilihan "Buat aset baru" di daftar aset; bukan id aset sungguhan.
const _newAssetValue = '__new_asset__';

/// Satu form untuk mencatat dan mengubah transaksi: Beli, Jual, atau Dividen
/// (kas: Setor atau Tarik). Dibuka tanpa [assetId] bila aset belum dipilih,
/// dan dengan [txId] untuk mengubah transaksi yang sudah ada.
class TransactionFormPage extends ConsumerStatefulWidget {
  const TransactionFormPage({
    super.key,
    this.assetId,
    this.initialType,
    this.txId,
  });

  final String? assetId;
  final TxType? initialType;
  final String? txId;

  @override
  ConsumerState<TransactionFormPage> createState() =>
      _TransactionFormPageState();
}

class _TransactionFormPageState extends ConsumerState<TransactionFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _priceController = TextEditingController();
  final _fxController = TextEditingController();
  final _feeController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late TxType _type = widget.initialType ?? TxType.buy;
  late String? _assetId = widget.assetId;
  String _currency = 'IDR';

  /// Mata uang bawaan aset; menentukan pilihan di pemilih mata uang.
  String _assetCurrency = 'IDR';
  DateTime _occurredAt = DateTime.now();
  Key _assetFieldKey = UniqueKey();

  Tx? _original;
  bool _populated = false;
  String? _prefilledFor;
  bool _priceTouched = false;
  bool _currencyTouched = false;
  bool _fxTouched = false;
  bool _saving = false;
  String? _formError;

  /// Beli/jual diisi dengan total dibayar/diterima; harga per unit dihitung.
  bool _byTotal = false;

  /// Akun kas "Bayar dari kas"; `null` bila tidak dipakai.
  String? _cashAssetId;
  bool _cashLoaded = false;

  bool get _isEditing => widget.txId != null;

  @override
  void dispose() {
    _quantityController.dispose();
    _priceController.dispose();
    _fxController.dispose();
    _feeController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------
  // Mengisi otomatis

  void _populateFrom(Tx tx) {
    if (_populated) {
      return;
    }
    _populated = true;
    _original = tx;
    _type = tx.type;
    _assetId = tx.assetId;
    _currency = tx.priceCurrency;
    _assetCurrency = tx.priceCurrency;
    _occurredAt = tx.occurredAt;
    _priceTouched = true;
    _currencyTouched = true;
    _fxTouched = true;
    _prefilledFor = tx.assetId;
    if (tx.type == TxType.dividend) {
      _amountController.text = formatPriceInput(tx.amount, tx.priceCurrency);
    } else {
      final total = tx.type == TxType.buy
          ? tx.amount + tx.fee
          : tx.amount - tx.fee;
      _amountController.text = formatPriceInput(total, tx.priceCurrency);
      _quantityController.text = formatQuantityInput(tx.quantity);
      _priceController.text = formatPriceInput(
        tx.pricePerUnit,
        tx.priceCurrency,
      );
    }
    _fxController.text = formatPriceInput(tx.fxRateToIdr, 'IDR');
    if (tx.fee > 0) {
      _feeController.text = formatPriceInput(tx.fee, tx.priceCurrency);
    }
    _noteController.text = tx.note ?? '';
    _cashLoaded = true;
    unawaited(() async {
      final leg = await ref.read(cashLegProvider(tx.id).future);
      if (mounted && leg != null) {
        setState(() => _cashAssetId = leg.assetId);
      }
    }());
  }

  /// Mengisi harga dan mata uang dari harga pasar, harga manual, atau
  /// transaksi terakhir, selama Anda belum mengetik sendiri.
  Future<void> _prefill(Asset asset) async {
    if (asset.category == AssetCategory.cash) {
      return;
    }
    double? price;
    String? currency;
    if (asset.marketSymbol case final symbol?) {
      try {
        final quote = (await ref.read(
          marketQuoteProvider(symbol).future,
        )).quote;
        price = quote.price;
        currency = quote.currency.trim().toUpperCase();
      } on Object catch (_) {
        // Tanpa harga pasar (offline): lanjut ke sumber berikutnya.
      }
    }
    if (price == null) {
      try {
        final manual = await ref.read(
          latestManualPriceProvider(asset.id).future,
        );
        if (manual != null) {
          price = manual.price;
          currency = manual.currency.trim().toUpperCase();
        }
      } on Object catch (_) {
        // Tidak ada harga manual.
      }
    }
    if (price == null) {
      try {
        final txs = await ref.read(assetTransactionsProvider(asset.id).future);
        final last = txs.where((tx) => tx.type != TxType.dividend).firstOrNull;
        if (last != null) {
          price = last.pricePerUnit;
          currency = last.priceCurrency;
        }
      } on Object catch (_) {
        // Belum ada transaksi.
      }
    }
    if (!mounted || _assetId != asset.id) {
      return;
    }
    setState(() {
      if (currency != null && currency.isNotEmpty) {
        _assetCurrency = currency;
        if (!_currencyTouched) {
          _currency = currency;
        }
      }
      if (!_priceTouched && price != null) {
        _priceController.text = formatPriceInput(price, _currency);
      }
    });
    unawaited(_prefillFx());
  }

  Future<void> _prefillFx() async {
    final currency = _currency;
    if (currency == 'IDR' || _fxTouched) {
      return;
    }
    try {
      final rate = await ref.read(fxRateToIdrProvider(currency).future);
      if (mounted && _currency == currency && !_fxTouched) {
        setState(() => _fxController.text = formatPriceInput(rate, 'IDR'));
      }
    } on Object catch (_) {
      // Kurs belum tersedia: Anda mengisinya sendiri.
    }
  }

  /// Tanggal lampau: harga dan kurs diganti penutupan hari itu, selama
  /// Anda belum mengetik sendiri. Hari ini tetap memakai harga terkini.
  Future<void> _prefillForDate(Asset asset) async {
    final symbol = asset.marketSymbol;
    final day = _occurredAt;
    final now = DateTime.now();
    if (asset.category == AssetCategory.cash ||
        (day.year == now.year &&
            day.month == now.month &&
            day.day == now.day)) {
      return;
    }
    final market = ref.read(marketRepositoryProvider);
    final from = day.subtract(const Duration(days: 10));
    double? price;
    double? rate;
    try {
      if (symbol != null && !_priceTouched && _currency == _assetCurrency) {
        price = closeOn(await market.getDailyCloses(symbol, from: from), day);
      }
      final currency = _currency;
      if (currency != 'IDR' && !_fxTouched) {
        rate = closeOn(
          await market.getDailyCloses(fxSymbolOf(currency), from: from),
          day,
        );
      }
    } on Object catch (_) {
      // Offline tanpa riwayat harga: isian tetap seperti sebelumnya.
    }
    if (!mounted || _occurredAt != day || _assetId != asset.id) {
      return;
    }
    setState(() {
      if (price != null && !_priceTouched) {
        _priceController.text = formatPriceInput(price, _currency);
      }
      if (rate != null && !_fxTouched) {
        _fxController.text = formatPriceInput(rate, 'IDR');
      }
    });
  }

  void _onAssetPicked(String id) {
    setState(() {
      _assetId = id;
      _prefilledFor = null;
      _priceTouched = false;
      _currencyTouched = false;
      _fxTouched = false;
      _currency = 'IDR';
      _assetCurrency = 'IDR';
      _priceController.clear();
      _fxController.clear();
      _formError = null;
    });
  }

  Future<void> _createAsset() async {
    final id = await context.push<String>(RouteNames.masterAssetCreate);
    if (!mounted) {
      return;
    }
    if (id != null) {
      _onAssetPicked(id);
    }
    setState(() => _assetFieldKey = UniqueKey());
  }

  bool _applyReading(Asset asset, ScreenshotReading reading) {
    final lot = lotToShareFactor(asset.marketSymbol);
    final currency = reading.currency;
    if (currency != null && currency != _currency) {
      if (!tradeCurrencies(_assetCurrency).contains(currency)) {
        return false;
      }
      _currency = currency;
      _currencyTouched = true;
      _fxTouched = false;
      _fxController.clear();
      unawaited(_prefillFx());
    }
    var filled = false;
    // Lot tanpa simbol .JK tidak ditebak: jumlahnya dibiarkan kosong.
    final quantity = reading.quantityIn(lot);
    if (quantity != null) {
      _quantityController.text = formatQuantityInput(quantity);
      filled = true;
    }
    final amount = reading.amount;
    if (amount != null) {
      _amountController.text = formatPriceInput(amount, _currency);
    }
    if (amount != null && quantity != null && quantity > 0) {
      _priceController.text = formatPriceInput(
        amount / (quantity * lot),
        _currency,
      );
      _priceTouched = true;
      filled = true;
    }
    if (filled) {
      setState(() {});
    }
    return filled;
  }

  // ------------------------------------------------------------------
  // Hitungan

  double? _parsedQuantity(Asset asset) {
    final text = _quantityController.text;
    return asset.category == AssetCategory.cash
        ? parseCurrencyInput(text)
        : parseDecimalInput(text);
  }

  /// Harga per unit dari total dibayar (sudah termasuk biaya) atau total
  /// diterima (sudah dipotong biaya); `null` bila isiannya belum lengkap.
  double? _priceFromTotal(Asset asset) {
    final quantity = _parsedQuantity(asset);
    final total = parsePriceInput(_amountController.text, _currency);
    final fee = _optionalFee();
    if (quantity == null || quantity <= 0 || total == null || fee == null) {
      return null;
    }
    final gross = _type == TxType.sell ? total + fee : total - fee;
    return gross / (quantity * lotToShareFactor(asset.marketSymbol));
  }

  /// Beralih antara harga per unit dan total; isian yang ada dikonversi.
  void _toggleByTotal(Asset asset) {
    final byTotal = !_byTotal;
    if (byTotal) {
      final total = _totalInCurrency(asset);
      if (total != null) {
        _amountController.text = formatPriceInput(total, _currency);
      }
    } else {
      final price = _priceFromTotal(asset);
      if (price != null && price >= 0) {
        _priceController.text = formatPriceInput(price, _currency);
        _priceTouched = true;
      }
    }
    setState(() => _byTotal = byTotal);
    unawaited(
      ref
          .read(preferencesServiceProvider)
          .writeTradeByTotal(asset.id, enabled: byTotal),
    );
  }

  double? _optionalFee() {
    final text = _feeController.text.trim();
    return text.isEmpty ? 0 : parsePriceInput(text, _currency);
  }

  /// Total dalam mata uang harga, atau `null` bila isiannya belum lengkap.
  double? _totalInCurrency(Asset asset) {
    final fee = _optionalFee();
    if (fee == null) {
      return null;
    }
    if (_type == TxType.dividend) {
      final amount = parsePriceInput(_amountController.text, _currency);
      return amount == null ? null : amount - fee;
    }
    if (_byTotal) {
      return parsePriceInput(_amountController.text, _currency);
    }
    final quantity = _parsedQuantity(asset);
    final price = parsePriceInput(_priceController.text, _currency);
    if (quantity == null || price == null) {
      return null;
    }
    final gross = quantity * lotToShareFactor(asset.marketSymbol) * price;
    return _type == TxType.buy ? gross + fee : gross - fee;
  }

  double _fxRate() =>
      _currency == 'IDR' ? 1 : parsePriceInput(_fxController.text, 'IDR') ?? 0;

  // ------------------------------------------------------------------
  // Simpan dan hapus

  Future<void> _submit(Asset asset) async {
    setState(() => _formError = null);
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final isCash = asset.category == AssetCategory.cash;
    final lot = lotToShareFactor(asset.marketSymbol);
    final note = _noteController.text.trim();
    final fee = isCash ? 0.0 : _optionalFee() ?? 0;
    final currency = isCash ? 'IDR' : _currency;
    final fx = isCash ? 1.0 : _fxRate();

    final double quantity;
    final double price;
    final double amount;
    if (_type == TxType.dividend) {
      quantity = 0;
      price = 0;
      amount = parsePriceInput(_amountController.text, currency)!;
    } else if (isCash) {
      quantity = _parsedQuantity(asset)!;
      price = 1;
      amount = quantity;
    } else {
      quantity = _parsedQuantity(asset)!;
      price = _byTotal
          ? _priceFromTotal(asset)!
          : parsePriceInput(_priceController.text, currency)!;
      amount = quantity * lot * price;
    }

    final tx = Tx(
      id: _original?.id ?? const Uuid().v4(),
      assetId: asset.id,
      type: _type,
      quantity: quantity,
      pricePerUnit: price,
      priceCurrency: currency,
      fxRateToIdr: fx,
      fee: fee,
      amount: amount,
      occurredAt: _occurredAt,
      note: note.isEmpty ? null : note,
      createdAt: _original?.createdAt ?? DateTime.now(),
    );

    setState(() => _saving = true);
    final controller = ref.read(transactionControllerProvider.notifier);
    // Kas: hanya tarik yang bisa dipindahkan ke kas lain.
    final cashAssetId =
        _type == TxType.dividend ||
            (isCash && _type != TxType.sell) ||
            _cashAssetId == asset.id
        ? null
        : _cashAssetId;
    try {
      if (_isEditing) {
        await controller.edit(tx, cashAssetId: cashAssetId);
      } else {
        await controller.add(tx, cashAssetId: cashAssetId);
      }
      if (!isCash && _type != TxType.dividend) {
        await ref
            .read(preferencesServiceProvider)
            .writeTradeCashAssetId(cashAssetId);
      }
      if (mounted) {
        context.pop();
      }
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _formError = transactionErrorMessage(
          context.l10n,
          error,
          asset: asset,
          txId: tx.id,
        );
      });
    }
  }

  Future<void> _delete(Asset asset) async {
    final original = _original;
    if (original == null) {
      return;
    }
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.txDeleteTitle,
      message: l10n.txDeleteMessage,
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    final deleted = await deleteTransactionWithUndo(context, original, asset);
    if (deleted && mounted) {
      context.pop();
    }
  }

  // ------------------------------------------------------------------
  // Tampilan

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final txId = widget.txId;
    if (txId != null) {
      final txValue = ref.watch(transactionDetailProvider(txId));
      return txValue.when(
        data: (tx) {
          if (tx == null && !_populated) {
            return Scaffold(
              appBar: AppBar(title: Text(l10n.txEditTitle)),
              body: AppErrorView(message: l10n.txErrorInvalid),
            );
          }
          if (tx != null) {
            _populateFrom(tx);
          }
          return _buildScaffold(context);
        },
        loading: () => _populated
            ? _buildScaffold(context)
            : Scaffold(
                appBar: AppBar(title: Text(l10n.txEditTitle)),
                body: const AppLoading(),
              ),
        error: (error, stackTrace) => Scaffold(
          appBar: AppBar(title: Text(l10n.txEditTitle)),
          body: const AppErrorView(),
        ),
      );
    }
    return _buildScaffold(context);
  }

  Widget _buildScaffold(BuildContext context) {
    final l10n = context.l10n;
    final assets = ref.watch(assetListProvider).valueOrNull ?? const <Asset>[];
    final assetId = _assetId;
    final asset = assetId == null
        ? null
        : assets.where((a) => a.id == assetId).firstOrNull;

    if (asset != null && _prefilledFor != asset.id) {
      _prefilledFor = asset.id;
      _byTotal = ref
          .read(preferencesServiceProvider)
          .readTradeByTotal(asset.id);
      if (asset.category == AssetCategory.cash && _type == TxType.dividend) {
        _type = TxType.buy;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_prefill(asset));
        }
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? l10n.txEditTitle : l10n.txAddTitle),
        actions: [
          if (_isEditing && asset != null)
            IconButton(
              onPressed: () => unawaited(_delete(asset)),
              tooltip: l10n.commonDelete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _buildTypeTabs(context, asset),
            const SizedBox(height: AppSpacing.xl),
            _buildAssetField(context, assets),
            if (assetId != null && asset == null)
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.xl),
                child: AppLoading(),
              ),
            if (asset != null) ..._buildFields(context, asset),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeTabs(BuildContext context, Asset? asset) {
    final l10n = context.l10n;
    final isCash = asset?.category == AssetCategory.cash;
    final options = <(TxType, String, Color)>[
      (
        TxType.buy,
        isCash ? l10n.txTypeDeposit : l10n.txTypeBuy,
        AppColors.positiveOf(context),
      ),
      (
        TxType.sell,
        isCash ? l10n.txTypeWithdraw : l10n.txTypeSell,
        AppColors.negativeOf(context),
      ),
      if (!isCash)
        (
          TxType.dividend,
          l10n.txTypeDividend,
          Theme.of(context).colorScheme.primary,
        ),
    ];
    final textTheme = Theme.of(context).textTheme;
    final unselected = Theme.of(context).colorScheme.onSurfaceVariant;
    // Tab teks dengan garis bawah seperti form order Stockbit: Beli hijau,
    // Jual merah.
    return Row(
      children: [
        for (final (type, label, color) in options)
          Expanded(
            child: InkWell(
              onTap: () => setState(() {
                _type = type;
                _formError = null;
              }),
              child: Container(
                height: kMinInteractiveDimension,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: _type == type
                          ? color
                          : Theme.of(context).colorScheme.outlineVariant,
                      width: _type == type ? 2 : 1,
                    ),
                  ),
                ),
                child: Text(
                  label,
                  style: textTheme.titleSmall?.copyWith(
                    color: _type == type ? color : unselected,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAssetField(BuildContext context, List<Asset> assets) {
    final l10n = context.l10n;
    final locked = _isEditing || widget.assetId != null;
    return AppSelectField<String>(
      key: _assetFieldKey,
      label: l10n.commonAsset,
      initialValue: _assetId,
      options: [
        for (final asset in assets)
          AppSelectOption(
            value: asset.id,
            label: '${asset.code} · ${asset.name}',
          ),
        if (!locked)
          AppSelectOption(value: _newAssetValue, label: l10n.txAssetNew),
      ],
      onChanged: locked
          ? null
          : (id) {
              if (id == _newAssetValue) {
                unawaited(_createAsset());
              } else {
                _onAssetPicked(id);
              }
            },
      validator: (value) => validateSelectedAsset(
        value == _newAssetValue ? null : value,
        l10n,
      ),
    );
  }

  List<Widget> _buildFields(BuildContext context, Asset asset) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isCash = asset.category == AssetCategory.cash;
    final isLot = isLotAsset(asset);
    final isDividend = _type == TxType.dividend;
    final isSell = _type == TxType.sell;
    final position = ref.watch(holdingDetailProvider(asset.id)).valueOrNull;

    // Jumlah yang bisa dijual. Saat mengubah penjualan, jumlahnya sendiri
    // dikembalikan dulu.
    var held = position?.quantity ?? 0;
    if (_original case final original? when original.type == TxType.sell) {
      held += original.quantity;
    }

    final currencies = {...tradeCurrencies(_assetCurrency), _currency}.toList();
    const gap = SizedBox(height: AppSpacing.lg);

    Widget currencyPicker() => CurrencyPicker(
      value: _currency,
      currencies: currencies,
      onChanged: (currency) {
        setState(() {
          _currency = currency;
          _currencyTouched = true;
          _fxTouched = false;
          _fxController.clear();
        });
        unawaited(_prefillFx());
      },
    );

    final total = _totalInCurrency(asset);
    final fx = _fxRate();

    return [
      // Jalan pintas pengisian ditaruh sebelum kolom isian, supaya terlihat
      // sebelum pengguna mulai mengetik.
      if (!isCash && !isDividend) ...[
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerLeft,
          child: ScreenshotFillButton(
            purpose: isSell
                ? ScreenshotPurpose.sale
                : ScreenshotPurpose.purchase,
            assetName: asset.name,
            assetCode: asset.code,
            marketSymbol: asset.marketSymbol,
            onRead: (reading) => _applyReading(asset, reading),
          ),
        ),
      ],
      gap,
      if (!isDividend) ...[
        AppTextField(
          label: isCash ? l10n.txCashAmountLabel : l10n.txQuantityLabel,
          controller: _quantityController,
          keyboardType: isCash ? TextInputType.number : decimalKeyboard,
          inputFormatters: isCash
              ? const [RupiahInputFormatter()]
              : const [DecimalInputFormatter()],
          prefixText: isCash ? 'Rp ' : null,
          suffixIcon: isLot
              ? Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.lg),
                  child: Text(
                    l10n.txLotSuffix,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              : null,
          helperText: isSell
              ? l10n.txHeldHelper(formatAssetQuantity(l10n, asset, held))
              : null,
          onChanged: (_) => setState(() {}),
          validator: (value) {
            if (isBlank(value)) {
              return l10n.txQuantityRequired;
            }
            final quantity = _parsedQuantity(asset);
            return quantity == null || quantity <= 0
                ? l10n.txQuantityInvalid
                : null;
          },
        ),
        if (isSell && held > 0)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() {
                _quantityController.text = isCash
                    ? formatNumber(held)
                    : formatQuantityInput(held);
              }),
              child: Text(isCash ? l10n.txWithdrawAll : l10n.txSellAll),
            ),
          ),
        gap,
      ],
      if (!isCash) ...[
        if (isDividend)
          AppTextField(
            label: l10n.txDividendAmountLabel,
            controller: _amountController,
            keyboardType: decimalKeyboard,
            inputFormatters: priceFormatters(_currency),
            suffixIcon: currencyPicker(),
            onChanged: (_) => setState(() {}),
            validator: (value) {
              if (isBlank(value)) {
                return l10n.txAmountRequired;
              }
              final amount = parsePriceInput(value!, _currency);
              return amount == null || amount <= 0
                  ? l10n.txAmountInvalid
                  : null;
            },
          )
        else if (_byTotal)
          AppTextField(
            label: isSell ? l10n.txTotalReceivedLabel : l10n.txTotalPaidLabel,
            controller: _amountController,
            keyboardType: decimalKeyboard,
            inputFormatters: priceFormatters(_currency),
            suffixIcon: currencyPicker(),
            onChanged: (_) => setState(() {}),
            validator: (value) {
              if (isBlank(value)) {
                return l10n.txTotalRequired;
              }
              final price = _priceFromTotal(asset);
              return price == null || price <= 0 ? l10n.txTotalInvalid : null;
            },
          )
        else
          AppTextField(
            label: isLot ? l10n.txPricePerShareLabel : l10n.txPriceLabel,
            controller: _priceController,
            keyboardType: decimalKeyboard,
            inputFormatters: priceFormatters(_currency),
            suffixIcon: currencyPicker(),
            onChanged: (_) => setState(() => _priceTouched = true),
            validator: (value) {
              if (isBlank(value)) {
                return l10n.txPriceRequired;
              }
              final price = parsePriceInput(value!, _currency);
              return price == null || price < 0 ? l10n.txPriceInvalid : null;
            },
          ),
        if (!isDividend)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _toggleByTotal(asset),
              child: Text(
                _byTotal
                    ? l10n.txEnterPrice
                    : isSell
                    ? l10n.txEnterTotalReceived
                    : l10n.txEnterTotalPaid,
              ),
            ),
          ),
        gap,
        if (_currency != 'IDR') ...[
          AppTextField(
            label: l10n.txFxLabel,
            helperText: l10n.txFxHelper(_currency),
            controller: _fxController,
            keyboardType: decimalKeyboard,
            inputFormatters: const [DecimalInputFormatter(maxDecimals: 4)],
            prefixText: 'Rp ',
            onChanged: (_) => setState(() => _fxTouched = true),
            validator: (value) {
              final rate = parsePriceInput(value ?? '', 'IDR');
              return rate == null || rate <= 0 ? l10n.txFxInvalid : null;
            },
          ),
          gap,
        ],
        AppTextField(
          label: isDividend ? l10n.txTaxLabel : l10n.txFeeLabel,
          controller: _feeController,
          keyboardType: decimalKeyboard,
          inputFormatters: priceFormatters(_currency),
          prefixText: _currency == 'IDR' ? 'Rp ' : '$_currency ',
          onChanged: (_) => setState(() {}),
          validator: (value) {
            if (isBlank(value)) {
              return null;
            }
            final fee = parsePriceInput(value!, _currency);
            return fee == null || fee < 0 ? l10n.txFeeInvalid : null;
          },
        ),
        gap,
      ],
      if (!isDividend && (!isCash || isSell)) ...[
        _buildCashFunding(context, asset, isSell: isSell),
        gap,
      ],
      DateTimeField(
        label: l10n.txDateLabel,
        initialValue: _occurredAt,
        onChanged: (value) {
          setState(() => _occurredAt = value);
          unawaited(_prefillForDate(asset));
        },
        validator: (value) =>
            value != null &&
                value.isAfter(DateTime.now().add(const Duration(minutes: 1)))
            ? l10n.txDateFuture
            : null,
      ),
      gap,
      AppTextField(
        label: l10n.txNoteLabel,
        controller: _noteController,
        maxLines: 2,
        validator: (value) => validateNote(value, l10n),
      ),
      if (total != null && !isCash) ...[
        gap,
        _buildSummary(context, asset, position, held, total, fx),
      ],
      if (_formError != null) ...[
        gap,
        Text(
          _formError!,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
      ],
      const SizedBox(height: AppSpacing.xl),
      AppPrimaryButton(
        label: l10n.txSaveButton,
        isLoading: _saving,
        onPressed: () => unawaited(_submit(asset)),
      ),
    ];
  }

  /// "Bayar dari kas" (beli), "Masukkan hasilnya ke kas" (jual), atau
  /// "Pindahkan ke kas lain" (tarik kas), dengan pilihan akun bila kas lebih
  /// dari satu. Pindah dana tercatat berpasangan, jadi total tidak berubah.
  Widget _buildCashFunding(
    BuildContext context,
    Asset asset, {
    required bool isSell,
  }) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isTransfer = asset.category == AssetCategory.cash;
    final assets = ref.watch(assetListProvider).valueOrNull ?? const <Asset>[];
    final cashAssets = [
      for (final a in assets)
        if (a.category == AssetCategory.cash && a.id != asset.id) a,
    ];
    if (!_cashLoaded && !_isEditing && !isTransfer && cashAssets.isNotEmpty) {
      // Transaksi baru mengikuti pilihan terakhir.
      _cashLoaded = true;
      final last = ref.read(preferencesServiceProvider).readTradeCashAssetId();
      if (cashAssets.any((a) => a.id == last)) {
        _cashAssetId = last;
      }
    }
    final selected = cashAssets.where((a) => a.id == _cashAssetId).firstOrNull;
    final balance = selected == null
        ? null
        : ref.watch(holdingDetailProvider(selected.id)).valueOrNull?.quantity;
    final subtitle = cashAssets.isEmpty
        ? l10n.txNoCashAccount
        : selected == null
        ? null
        : [
            selected.code,
            if (balance != null) l10n.txCashBalance(formatCurrency(balance)),
          ].join(' · ');

    return Column(
      children: [
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(
            isTransfer
                ? l10n.txTransferToCash
                : isSell
                ? l10n.txSettleToCash
                : l10n.txFundFromCash,
          ),
          subtitle: subtitle == null
              ? null
              : Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
          value: selected != null,
          onChanged: cashAssets.isEmpty
              ? null
              : (on) => setState(() {
                  _cashAssetId = on ? cashAssets.first.id : null;
                  _formError = null;
                }),
        ),
        if (selected != null && cashAssets.length > 1)
          AppSelectField<String>(
            label: l10n.txCashAccountLabel,
            initialValue: selected.id,
            options: [
              for (final a in cashAssets)
                AppSelectOption(value: a.id, label: '${a.code} · ${a.name}'),
            ],
            onChanged: (id) => setState(() => _cashAssetId = id),
          ),
      ],
    );
  }

  Widget _buildSummary(
    BuildContext context,
    Asset asset,
    PortfolioPosition? position,
    double held,
    double total,
    double fx,
  ) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final label = switch (_type) {
      TxType.buy => l10n.txTotalPaidLabel,
      TxType.sell => l10n.txTotalReceivedLabel,
      TxType.dividend => l10n.txNetDividendLabel,
    };
    final totalIdr = total * fx;

    double? realized;
    if (_type == TxType.sell && !_isEditing && position != null && held > 0) {
      final quantity = _parsedQuantity(asset);
      final cost = position.totalCost ?? 0;
      if (quantity != null && quantity > 0 && quantity <= held) {
        realized = totalIdr - cost * quantity / held;
      }
    }

    Widget row(String name, String value, {Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Text(name, style: theme.textTheme.bodyMedium)),
          BalanceText(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );

    return AppCard(
      child: Column(
        children: [
          row(
            label,
            _currency == 'IDR'
                ? formatCurrency(total)
                : formatPrice(total, _currency),
          ),
          if (_currency != 'IDR' && fx > 0)
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                l10n.txApproxIdr(formatCurrency(totalIdr)),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          if (_byTotal && _type != TxType.dividend)
            if (_priceFromTotal(asset) case final price?)
              row(
                isLotAsset(asset)
                    ? l10n.txPricePerShareLabel
                    : l10n.txPriceLabel,
                _currency == 'IDR'
                    ? formatCurrency(price)
                    : formatPrice(price, _currency),
              ),
          if (realized != null)
            row(
              l10n.txEstimatedRealizedLabel,
              ref.watch(hideBalanceProvider)
                  ? maskedBalance
                  : formatSignedCurrency(realized),
              color: profitLossColorOf(context, realized),
            ),
        ],
      ),
    );
  }
}
