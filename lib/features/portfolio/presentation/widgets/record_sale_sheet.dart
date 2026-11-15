import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_wasilah_app/core/errors/app_exceptions.dart';
import 'package:flutter_wasilah_app/core/theme/app_colors.dart';
import 'package:flutter_wasilah_app/core/theme/app_spacing.dart';
import 'package:flutter_wasilah_app/core/utils/currency_formatter.dart';
import 'package:flutter_wasilah_app/core/utils/decimal_input_formatter.dart';
import 'package:flutter_wasilah_app/features/market/providers/market_providers.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/market_valuation.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/models/portfolio_position.dart';
import 'package:flutter_wasilah_app/features/portfolio/data/sale_math.dart';
import 'package:flutter_wasilah_app/features/portfolio/presentation/widgets/record_purchase_sheet.dart';
import 'package:flutter_wasilah_app/features/portfolio/presentation/widgets/trade_amount_field.dart';
import 'package:flutter_wasilah_app/features/portfolio/providers/update_asset_value_controller.dart';
import 'package:flutter_wasilah_app/features/screenshot_import/data/gemini_screenshot_reader.dart';
import 'package:flutter_wasilah_app/features/screenshot_import/presentation/screenshot_fill_button.dart';
import 'package:flutter_wasilah_app/l10n/l10n_extensions.dart';
import 'package:flutter_wasilah_app/shared/widgets/app_primary_button.dart';
import 'package:flutter_wasilah_app/shared/widgets/app_text_field.dart';

/// Membuka sheet "Catat penjualan" untuk [position].
Future<void> showRecordSaleSheet(
  BuildContext context,
  PortfolioPosition position,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => RecordSaleSheet(position: position),
  );
}

/// Pasangan [RecordPurchaseSheet]: total diterima (setelah fee) dan jumlah
/// dijual disalin dari riwayat broker, lalu jumlah unit dan modal dikurangi
/// proporsional serta untung/rugi terealisasi ditampilkan (lihat
/// [applySale]).
class RecordSaleSheet extends ConsumerStatefulWidget {
  const RecordSaleSheet({required this.position, super.key});

  final PortfolioPosition position;

  @override
  ConsumerState<RecordSaleSheet> createState() => _RecordSaleSheetState();
}

class _RecordSaleSheetState extends ConsumerState<RecordSaleSheet> {
  final _formKey = GlobalKey<FormState>();
  final _receivedController = TextEditingController();
  final _quantityController = TextEditingController();

  /// Kurs manual, hanya ditampilkan bila kurs pasar tidak tersedia.
  final _rateController = TextEditingController();

  /// Form sudah pernah divalidasi (Simpan ditekan).
  bool _validated = false;

  PortfolioPosition get _position => widget.position;
  String get _currency => _position.effectivePriceCurrency;
  bool get _isIdr => _currency == 'IDR';
  bool get _isLot => lotToShareFactor(_position.marketSymbol) > 1;
  double get _held => _position.quantity ?? 0;

  /// Mata uang total diterima; awalnya mata uang harga aset.
  late String _receivedCurrency = _currency;

  @override
  void dispose() {
    _receivedController.dispose();
    _quantityController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isLoading = ref.watch(updateAssetValueControllerProvider).isLoading;
    final foreign = tradeForeignCurrency(_currency);
    final needsRate = !_isIdr || _receivedCurrency != 'IDR';
    final marketRateValue = needsRate
        ? ref.watch(fxRateToIdrProvider(foreign))
        : const AsyncData<double>(1);
    final marketRate = marketRateValue.valueOrNull;
    // Field kurs manual hanya saat kurs pasar gagal, bukan selama dimuat.
    final needsManualRate = marketRate == null && marketRateValue.hasError;
    final foreignRate = marketRate ?? _manualRate;
    final rate = _rateOf(_currency, foreignRate);
    final received = _received(rate, foreignRate);
    final result = _preview(rate, received);
    final canSell = _held > 0;
    final totalCost = _position.totalCost;
    final realized = result?.realizedProfit;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.recordSaleTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall,
                ),
                Text(
                  _position.name,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Center(
                  child: ScreenshotFillButton(
                    purpose: ScreenshotPurpose.sale,
                    assetName: _position.name,
                    assetCode: _position.code,
                    marketSymbol: _position.marketSymbol,
                    enabled: !isLoading,
                    onRead: _fillFromScreenshot,
                    centered: true,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (!canSell) ...[
                  Text(
                    l10n.saleIncompleteMessage,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                TradeAmountField(
                  label: l10n.saleReceivedLabel,
                  helperText:
                      _convertedHelper(received, foreign, foreignRate) ??
                      l10n.saleReceivedHelper,
                  controller: _receivedController,
                  currency: _receivedCurrency,
                  currencies: tradeCurrencies(_currency),
                  onCurrencyChanged: isLoading
                      ? null
                      : (to) => _switchReceivedCurrency(to, foreignRate),
                  validator: _validateReceived,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: l10n.saleQuantityLabel,
                  controller: _quantityController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: const [DecimalInputFormatter()],
                  validator: (_) => _validateQuantity(),
                  onChanged: (_) => setState(() {}),
                  suffixIcon: _isLot ? TradeUnitSuffix(l10n.lotUnit) : null,
                ),
                if (canSell)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: isLoading ? null : _sellAll,
                      child: Text(l10n.sellAllButton),
                    ),
                  ),
                if (needsManualRate) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: l10n.fxRateFieldLabel(foreign),
                    helperText: l10n.fxRateManualHint,
                    controller: _rateController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: const [
                      DecimalInputFormatter(maxDecimals: 2),
                    ],
                    validator: (value) {
                      final parsed = value == null
                          ? null
                          : parseDecimalInput(value);
                      return parsed == null || parsed <= 0
                          ? l10n.invalidNumberMessage
                          : null;
                    },
                    onChanged: (_) => setState(() {}),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                TradeChangeRow(
                  label: l10n.quantityLabel,
                  before: canSell ? formatQuantity(_held) : '-',
                  after: result == null
                      ? null
                      : formatQuantity(result.quantity),
                ),
                const SizedBox(height: AppSpacing.sm),
                TradeChangeRow(
                  label: l10n.totalCostLabel,
                  before: totalCost == null ? '-' : formatNumber(totalCost),
                  after: result?.totalCost == null
                      ? null
                      : formatNumber(result!.totalCost!),
                ),
                if (realized != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.realizedProfitLabel,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Text(
                        formatSignedNumber(realized),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: realized >= 0
                              ? AppColors.positiveOf(context)
                              : AppColors.negativeOf(context),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                AppPrimaryButton(
                  label: l10n.commonSave,
                  onPressed: isLoading || !canSell
                      ? null
                      : () => _submit(rate, received),
                  isLoading: isLoading,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Isi jumlah dijual dengan seluruh jumlah dimiliki. Bila form sudah
  /// pernah divalidasi, validasi ulang supaya error lama di field jumlah
  /// tidak tertinggal.
  void _sellAll() {
    setState(() => _quantityController.text = formatQuantity(_held));
    if (_validated) {
      _formKey.currentState?.validate();
    }
  }

  /// Isi total dan jumlah dari screenshot; total dilewati bila mata uangnya
  /// tidak bisa dipilih di field ini.
  bool _fillFromScreenshot(ScreenshotReading reading) {
    var filled = false;
    setState(() {
      final amount = reading.amount;
      final currency = reading.currency ?? _receivedCurrency;
      if (amount != null && tradeCurrencies(_currency).contains(currency)) {
        _receivedCurrency = currency;
        _receivedController.text = formatTradeAmount(amount, currency);
        filled = true;
      }
      final quantity = reading.quantityIn(
        lotToShareFactor(_position.marketSymbol),
      );
      if (quantity != null) {
        _quantityController.text = formatQuantity(quantity);
        filled = true;
      }
    });
    return filled;
  }

  /// Kurs ke IDR untuk [currency]; mata uang asing memakai [foreignRate].
  double? _rateOf(String currency, double? foreignRate) =>
      currency == 'IDR' ? 1 : foreignRate;

  /// Total diterima dalam mata uang harga aset, dikonversi bila diisi dalam
  /// mata uang lain.
  double? _received(double? rate, double? foreignRate) {
    final amount = parseTradeAmount(
      _receivedController.text,
      _receivedCurrency,
    );
    final receivedRate = _rateOf(_receivedCurrency, foreignRate);
    if (amount == null || rate == null || receivedRate == null) {
      return null;
    }
    return amount * receivedRate / rate;
  }

  /// Hasil konversi ke mata uang aset, bila total diisi dalam mata uang lain.
  String? _convertedHelper(
    double? received,
    String foreign,
    double? foreignRate,
  ) {
    if (_receivedCurrency == _currency ||
        received == null ||
        foreignRate == null) {
      return null;
    }
    return context.l10n.foreignValueHelper(
      _isIdr ? formatCurrency(received) : formatPrice(received, _currency),
      foreign,
      formatCurrency(foreignRate),
    );
  }

  /// Ganti mata uang total diterima sambil mengonversi isinya; dikosongkan
  /// bila kursnya belum ada.
  void _switchReceivedCurrency(String to, double? foreignRate) {
    setState(() {
      final amount = parseTradeAmount(
        _receivedController.text,
        _receivedCurrency,
      );
      final fromRate = _rateOf(_receivedCurrency, foreignRate);
      final toRate = _rateOf(to, foreignRate);
      _receivedCurrency = to;
      if (amount == null || fromRate == null || toRate == null) {
        _receivedController.clear();
        return;
      }
      _receivedController.text = formatTradeAmount(
        amount * fromRate / toRate,
        to,
      );
    });
  }

  /// Jumlah dijual. Teks hasil "Jual semua" dipetakan ke jumlah persis
  /// supaya pembulatan tampilan tidak menyisakan debu unit.
  double? get _soldQuantity {
    final text = _quantityController.text.trim();
    if (_held > 0 && text == formatQuantity(_held)) {
      return _held;
    }
    return parseDecimalInput(text);
  }

  double? get _manualRate {
    final rate = parseDecimalInput(_rateController.text);
    return rate == null || rate <= 0 ? null : rate;
  }

  SaleResult? _preview(double? rate, double? received) {
    final sold = _soldQuantity;
    if (received == null || sold == null || rate == null) {
      return null;
    }
    return applySale(
      quantity: _position.quantity,
      avgBuyPrice: _position.avgBuyPrice,
      totalCost: _position.totalCost,
      soldQuantity: sold,
      received: received,
      rateToIdr: rate,
      lotFactor: lotToShareFactor(_position.marketSymbol),
    );
  }

  String? _validateReceived(String? value) {
    final parsed = value == null
        ? null
        : parseTradeAmount(value, _receivedCurrency);
    return parsed == null || parsed < 0
        ? context.l10n.invalidNumberMessage
        : null;
  }

  String? _validateQuantity() {
    final sold = _soldQuantity;
    if (sold == null || sold <= 0) {
      return context.l10n.invalidNumberMessage;
    }
    if (sold > _held) {
      return context.l10n.saleExceedsMessage(formatQuantity(_held));
    }
    return null;
  }

  Future<void> _submit(double? rate, double? received) async {
    _validated = true;
    if (!_formKey.currentState!.validate() ||
        rate == null ||
        received == null) {
      return;
    }
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final now = DateTime.now();

    try {
      await ref
          .read(updateAssetValueControllerProvider.notifier)
          .recordSale(
            position: _position,
            soldQuantity: _soldQuantity!,
            received: received,
            rateToIdr: rate,
            recordedAt: DateTime(now.year, now.month, now.day),
          );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.saleRecordedMessage(_position.name))),
      );
    } on Object catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            error is InvalidSaleException
                ? l10n.saleIncompleteMessage
                : l10n.saleFailedMessage,
          ),
        ),
      );
    }
  }
}
