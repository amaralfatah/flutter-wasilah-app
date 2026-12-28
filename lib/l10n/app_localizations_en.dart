// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navDashboardLabel => 'Home';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsDisplaySection => 'Display';

  @override
  String get settingsBackupSection => 'Backup';

  @override
  String get settingsAppSection => 'App';

  @override
  String get settingsAboutApp => 'About app';

  @override
  String get themeSystem => 'System';

  @override
  String get languageSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsDarkMode => 'Theme';

  @override
  String get settingsLanguageLabel => 'Language';

  @override
  String get languageIndonesian => 'Indonesian';

  @override
  String get languageEnglish => 'English';

  @override
  String get dialogCancel => 'Cancel';

  @override
  String get commonSaveChanges => 'Save changes';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonAsset => 'Asset';

  @override
  String get commonCategoryLabel => 'Category';

  @override
  String get commonCurrentValueLabel => 'Current value';

  @override
  String get commonReturnLabel => 'Return';

  @override
  String get profitLossGainLabel => 'Gain';

  @override
  String get profitLossLossLabel => 'Loss';

  @override
  String get commonEmptyAssetsTitle => 'No assets yet';

  @override
  String get commonAddAssetLabel => 'Add asset';

  @override
  String get commonAddTargetLabel => 'Add target';

  @override
  String get commonEmptyTargetsTitle => 'No allocation targets yet';

  @override
  String get commonEmptyHistoryTitle => 'No history yet';

  @override
  String get allFilterLabel => 'All';

  @override
  String get assetNotFoundTitle => 'Asset not found';

  @override
  String get assetNotFoundMessage => 'The asset you opened is not available.';

  @override
  String get totalCostLabel => 'Total cost';

  @override
  String get allocationLabel => 'Portfolio allocation';

  @override
  String get lastUpdatedLabel => 'Last updated';

  @override
  String get editAssetTooltip => 'Edit asset';

  @override
  String get targetNotFoundMessage => 'Target not found.';

  @override
  String get allCategoriesHaveTargetMessage =>
      'Every category already has a target.';

  @override
  String get editTargetTitle => 'Edit target';

  @override
  String get addTargetTitle => 'Add target';

  @override
  String get targetAllocationLabel => 'Allocation target';

  @override
  String get deleteTargetButton => 'Delete target';

  @override
  String get targetPercentageRequired => 'Allocation target is required.';

  @override
  String get targetPercentageInvalid => 'Invalid allocation target.';

  @override
  String get targetPercentageRange =>
      'Allocation target must be between 0 and 100%.';

  @override
  String get targetSaveFailedMessage => 'Failed to save target. Try again.';

  @override
  String get deleteTargetTitle => 'Delete target?';

  @override
  String deleteTargetMessage(String category) {
    return 'The $category target will be deleted.';
  }

  @override
  String get targetDeleteFailedMessage => 'Failed to delete target. Try again.';

  @override
  String get targetPercentageExceededMessage =>
      'Total allocation target cannot exceed 100%.';

  @override
  String get restoreTitle => 'Restore from backup';

  @override
  String get backupListLoadFailedTitle => 'Failed to load backup list';

  @override
  String get emptyBackupTitle => 'No backups yet';

  @override
  String get emptyBackupMessage => 'Your first backup will appear here.';

  @override
  String get restoreDataTitle => 'Restore this data?';

  @override
  String restoreDataMessage(String date) {
    return 'Your current portfolio data will be replaced with the backup from $date. This action cannot be undone.';
  }

  @override
  String get restoreLabel => 'Restore';

  @override
  String get restoreSuccessMessage => 'Data restored successfully.';

  @override
  String get restoreFailedMessage => 'Restore failed. Try again.';

  @override
  String get assetNotFoundFormMessage => 'Asset not found.';

  @override
  String get editAssetTitle => 'Edit asset';

  @override
  String get addAssetTitle => 'Add asset';

  @override
  String get assetNameLabel => 'Asset name';

  @override
  String get assetNameRequired => 'Asset name is required.';

  @override
  String get assetCodeLabel => 'Asset code';

  @override
  String get assetCodeRequired => 'Asset code is required.';

  @override
  String get deleteAssetButton => 'Delete asset';

  @override
  String get deleteAssetTitle => 'Delete asset?';

  @override
  String deleteAssetMessage(String assetName) {
    return '$assetName will be removed from your asset list.';
  }

  @override
  String get assetSaveFailedMessage => 'Failed to save asset. Try again.';

  @override
  String get targetDetailTitle => 'Target detail';

  @override
  String get editTargetTooltip => 'Edit target';

  @override
  String get targetNotFoundTitle => 'Target not found';

  @override
  String get targetNotFoundDetailMessage =>
      'The target you opened is not available.';

  @override
  String get targetValueLabel => 'Target value';

  @override
  String assetsInCategoryTitle(String category) {
    return '$category assets';
  }

  @override
  String get emptyAssetsInCategoryMessage => 'No assets in this category yet.';

  @override
  String get reasonableRangeTitle => 'Reasonable range';

  @override
  String toleranceInfoText(String lower, String upper, String tolerance) {
    return '$lower – $upper (tolerance ±$tolerance)';
  }

  @override
  String get toleranceRuleExplanation =>
      'Follows the 5/25 rule: a rebalance is needed once allocation drifts past 5 percentage points or 25% of the target, whichever is smaller.';

  @override
  String get addAssetTooltip => 'Add asset';

  @override
  String get targetTitle => 'Target';

  @override
  String get addTargetTooltip => 'Add target';

  @override
  String get emptyTargetsMessage =>
      'Set the ideal share for each asset category so portfolio progress can be calculated.';

  @override
  String get connectGoogleMessage =>
      'Connect a Google account to back up your portfolio data.';

  @override
  String get connectGoogleButton => 'Connect Google account';

  @override
  String get connectedAccountFallback => 'Google account connected';

  @override
  String get disconnectButton => 'Disconnect';

  @override
  String get autoBackupLabel => 'Automatic backup';

  @override
  String get restoringMessage => 'Restoring data...';

  @override
  String get neverBackedUpMessage => 'Never backed up.';

  @override
  String lastBackupMessage(String date) {
    return 'Last backup: $date';
  }

  @override
  String get backupNowButton => 'Back up now';

  @override
  String get restoreFromBackupButton => 'Restore from backup';

  @override
  String get confirmBackupTitle => 'Back up now?';

  @override
  String get confirmBackupMessage =>
      'A copy of your current portfolio data will be uploaded to Google Drive and the next automatic backup schedule will be recalculated.';

  @override
  String get backupLabel => 'Backup';

  @override
  String get confirmDisconnectTitle => 'Disconnect Google account?';

  @override
  String get confirmDisconnectMessage =>
      'Automatic backup will stop and the app will no longer have access to Google Drive. Data on this device and existing backups will not be deleted.';

  @override
  String get connectFailedMessage => 'Failed to connect Google account.';

  @override
  String get backupFailedMessage => 'Backup failed. Try again later.';

  @override
  String get googleNotConnectedMessage => 'Google account is not connected.';

  @override
  String get googleAuthorizationRequiredMessage =>
      'Google Drive authorization is required.';

  @override
  String get invalidBackupFileMessage => 'Invalid backup file.';

  @override
  String get autoBackupFailedMessage =>
      'The last automatic backup failed. Try backing up now.';

  @override
  String get incompatibleBackupVersionMessage =>
      'This backup was made by a newer app version. Update the app first.';

  @override
  String get outdatedBackupVersionMessage =>
      'This backup is too old to restore. Choose a newer backup.';

  @override
  String get restoreVerificationFailedMessage =>
      'The backup file is corrupted. Your previous data has been kept.';

  @override
  String backupStaleMessage(int days) {
    return 'Last backup was more than $days days ago.';
  }

  @override
  String get dashboardCapitalLabel => 'Invested';

  @override
  String get assetTableCodeHeader => 'Code';

  @override
  String get assetTableAllocationHeader => 'Allocation';

  @override
  String get assetTableValueHeader => 'Value';

  @override
  String get assetTableCurrentPriceHeader => 'Current Price';

  @override
  String get assetTableProfitLossHeader => 'P/L';

  @override
  String assetSemanticValueAllocation(String value, String allocation) {
    return 'Value $value, allocation $allocation';
  }

  @override
  String assetSemanticCostProfitLoss(
    String cost,
    String profitLossWord,
    String amount,
  ) {
    return 'Cost $cost, $profitLossWord $amount';
  }

  @override
  String targetProgressSemanticLabel(
    String label,
    String percentage,
    String subtitle,
  ) {
    return '$label $percentage percent. $subtitle';
  }

  @override
  String categoryDonutSemanticItem(String category, String percentage) {
    return '$category $percentage percent';
  }

  @override
  String categoryDonutSemanticLabel(String summary) {
    return 'Actual allocation chart by category: $summary';
  }

  @override
  String categoryDonutCategoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Categories',
      one: '1 Category',
    );
    return '$_temp0';
  }

  @override
  String targetAllocationActualOfTarget(String actual, String target) {
    return 'Actual $actual of target $target';
  }

  @override
  String get targetStatusOnTrack => 'On track';

  @override
  String get targetStatusBelow => 'Under';

  @override
  String get targetStatusAbove => 'Over';

  @override
  String get targetDifferenceLabel => 'Difference';

  @override
  String get targetSummaryToAdd => 'To add';

  @override
  String get targetSummaryToTrim => 'To trim';

  @override
  String get targetAllocationListTitle => 'Allocation by category';

  @override
  String get targetSummaryOffTrackLabel => 'Out of range';

  @override
  String get targetActualAllocationLabel => 'Actual allocation';

  @override
  String get targetDifferencePercentLabel => 'Allocation gap';

  @override
  String get targetStatusLabel => 'Status';

  @override
  String targetAllocationTargetValue(String target) {
    return 'Target $target';
  }

  @override
  String get targetHeroFromTarget => 'vs target';

  @override
  String get holdingDetailTitle => 'Asset Detail';

  @override
  String get historyMonthlyLabel => 'Monthly';

  @override
  String get historyYearlyLabel => 'Yearly';

  @override
  String get appErrorDefaultTitle => 'Data could not be loaded.';

  @override
  String get appErrorDefaultMessage =>
      'Something went wrong while reading the data. Try again.';

  @override
  String get appErrorRetryButtonLabel => 'Try again';

  @override
  String get marketPriceTitle => 'Market Price';

  @override
  String get marketSymbolLabel => 'Yahoo Finance symbol (optional)';

  @override
  String get marketSymbolHelper => 'Example: BMRI.JK · BTC-USD · SPY';

  @override
  String get marketOfflineChip => 'Offline';

  @override
  String get marketUpdatingPrices => 'Updating market prices…';

  @override
  String get marketUnavailableShort => 'Price unavailable';

  @override
  String marketSymbolNotFound(String symbol) {
    return 'Symbol $symbol was not found on Yahoo Finance.';
  }

  @override
  String get marketUnavailable =>
      'Price couldn\'t be loaded. Pull to try again.';

  @override
  String get marketChartEmpty => 'Chart data isn\'t available yet.';

  @override
  String get marketStatsTitle => 'Trading data';

  @override
  String get statPrevClose => 'Previous close';

  @override
  String get statDayHigh => 'Day high';

  @override
  String get statDayLow => 'Day low';

  @override
  String get statVolume => 'Volume';

  @override
  String get statFiftyTwoWeekHigh => '52-week high';

  @override
  String get statFiftyTwoWeekLow => '52-week low';

  @override
  String get editAssetButton => 'Edit asset';

  @override
  String get chartRange1D => '1D';

  @override
  String get chartRange1W => '1W';

  @override
  String get chartRange1M => '1M';

  @override
  String get chartRange3M => '3M';

  @override
  String get chartRangeYTD => 'YTD';

  @override
  String get chartRange1Y => '1Y';

  @override
  String get chartRangeAll => 'All';

  @override
  String get chartPeriodToday => 'Today';

  @override
  String get chartPeriodPast24Hours => 'Past 24 Hours';

  @override
  String get chartPeriodPastWeek => 'Past Week';

  @override
  String get chartPeriodPastMonth => 'Past Month';

  @override
  String get chartPeriodPastThreeMonths => 'Past 3 Months';

  @override
  String get chartPeriodYearToDate => 'Year to Date';

  @override
  String get chartPeriodAll => 'All time';

  @override
  String get chartPeriodPastYear => 'Past Year';

  @override
  String get avgBuyPriceLabel => 'Average buy price';

  @override
  String get quantityLabel => 'Quantity';

  @override
  String get assetHasHoldingMessage =>
      'This asset already has transactions. Delete all its transactions first, then delete the asset.';

  @override
  String get portfolioTitle => 'Portfolio';

  @override
  String get masterAssetsTitle => 'Asset list';

  @override
  String get settingsDataSection => 'Data';

  @override
  String get emptyMasterAssetsMessage =>
      'Add assets (e.g. stocks, crypto, cash) to this list. Buying and selling are recorded as transactions.';

  @override
  String get emptyPortfolioTitle => 'Your portfolio is empty';

  @override
  String get categoryCrypto => 'Crypto';

  @override
  String get categoryStock => 'Stocks';

  @override
  String get categoryMutualFund => 'Mutual funds';

  @override
  String get categoryIndexEtf => 'Index / ETF';

  @override
  String get categoryPreciousMetal => 'Precious metals';

  @override
  String get categoryCash => 'Cash';

  @override
  String get categoryOther => 'Other';

  @override
  String get valueRequiredMessage => 'Asset value is required.';

  @override
  String get valueInvalidMessage => 'Invalid asset value.';

  @override
  String get valueNegativeMessage => 'Asset value cannot be negative.';

  @override
  String get assetRequiredMessage => 'Please select an asset.';

  @override
  String get dateRequiredMessage => 'Please select a date.';

  @override
  String noteTooLongMessage(int max) {
    return 'Note can be at most $max characters.';
  }

  @override
  String get txAddTitle => 'Add transaction';

  @override
  String get txEditTitle => 'Edit transaction';

  @override
  String get txTypeBuy => 'Buy';

  @override
  String get txTypeSell => 'Sell';

  @override
  String get txTypeDividend => 'Dividend';

  @override
  String get txTypeDeposit => 'Deposit';

  @override
  String get txTypeWithdraw => 'Withdraw';

  @override
  String get txAssetNew => 'Create new asset';

  @override
  String get txQuantityLabel => 'Quantity';

  @override
  String get txCashAmountLabel => 'Amount';

  @override
  String get txLotSuffix => 'lot';

  @override
  String txHeldHelper(String amount) {
    return 'You hold $amount';
  }

  @override
  String get txSellAll => 'Sell all';

  @override
  String get txWithdrawAll => 'Withdraw all';

  @override
  String get txPriceLabel => 'Price per unit';

  @override
  String get txPricePerShareLabel => 'Price per share';

  @override
  String get txDividendAmountLabel => 'Dividend amount';

  @override
  String get txFxLabel => 'Rate to rupiah';

  @override
  String txFxHelper(String currency) {
    return 'How many rupiah 1 $currency is worth';
  }

  @override
  String get txFeeLabel => 'Fee (optional)';

  @override
  String get txTaxLabel => 'Tax (optional)';

  @override
  String get txDateLabel => 'Date and time';

  @override
  String get txNoteLabel => 'Note (optional)';

  @override
  String get deleteTransactionButton => 'Delete transaction';

  @override
  String get txSaveButton => 'Save';

  @override
  String get txTotalPaidLabel => 'Total paid';

  @override
  String get txTotalReceivedLabel => 'Total received';

  @override
  String get txNetDividendLabel => 'Net dividend';

  @override
  String get txEstimatedRealizedLabel => 'Estimated realized profit';

  @override
  String txApproxIdr(String amount) {
    return 'About $amount';
  }

  @override
  String get txDeleteTitle => 'Delete transaction?';

  @override
  String get txDeleteMessage =>
      'This transaction will be deleted. The asset quantity and cost are recalculated.';

  @override
  String get txDeleted => 'Transaction deleted';

  @override
  String get txUndo => 'Undo';

  @override
  String txErrorOversold(String available) {
    return 'The amount you are selling is more than you held on that date ($available available).';
  }

  @override
  String txErrorOversoldCash(String available) {
    return 'Your cash balance on that date is not enough ($available available).';
  }

  @override
  String get txErrorOversoldOther =>
      'This change makes another sale larger than what you held. Check the dates and amounts.';

  @override
  String get txErrorDeleteOversold =>
      'This transaction cannot be deleted yet, because a later sale would be larger than what you held. Change or delete that sale first.';

  @override
  String get txErrorInvalid =>
      'The transaction could not be saved. Please check your entries.';

  @override
  String get txErrorGeneric =>
      'The transaction could not be saved. Please try again.';

  @override
  String get txQuantityRequired => 'Enter the quantity.';

  @override
  String get txQuantityInvalid => 'Enter the quantity as a number above zero.';

  @override
  String get txPriceRequired => 'Enter the price.';

  @override
  String get txPriceInvalid => 'Enter the price as a number, not negative.';

  @override
  String get txFxInvalid => 'Enter the rate as a number above zero.';

  @override
  String get txFeeInvalid => 'Enter a number that is not negative.';

  @override
  String get txAmountRequired => 'Enter the dividend amount.';

  @override
  String get txAmountInvalid => 'Enter the dividend as a number above zero.';

  @override
  String get txDateFuture => 'The date and time cannot be in the future.';

  @override
  String get txSemanticsPrice => 'price';

  @override
  String get txSectionTitle => 'Transactions';

  @override
  String get txTableActionHeader => 'Action';

  @override
  String get txTableQuantityHeader => 'Qty';

  @override
  String get txTablePriceHeader => 'Price';

  @override
  String get txTableDateHeader => 'Date';

  @override
  String get txTableTotalHeader => 'Total';

  @override
  String get txSemanticsQuantity => 'quantity';

  @override
  String get txSemanticsTotal => 'total';

  @override
  String get txEmptyMessage => 'No transactions for this asset yet.';

  @override
  String txTaxInline(String amount) {
    return 'Tax $amount';
  }

  @override
  String get realizedPnlLabel => 'Realized profit';

  @override
  String get dividendsReceivedLabel => 'Dividends received';

  @override
  String get manualPriceTitle => 'Update price';

  @override
  String get manualPriceLabel => 'Current price per unit';

  @override
  String get manualPriceLatestLabel => 'Latest price';

  @override
  String manualPriceLatestAt(String date) {
    return 'Recorded $date';
  }

  @override
  String get manualPriceNone =>
      'You have not recorded a price yet. The asset value uses the last transaction price.';

  @override
  String get soldAssetsLabel => 'Sold';

  @override
  String soldAssetSummary(String amount) {
    return 'Realized $amount';
  }

  @override
  String soldAssetsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count assets',
      one: '1 asset',
    );
    return '$_temp0';
  }

  @override
  String get emptyPortfolioTransactionMessage =>
      'Record your first purchase and your portfolio will fill up.';

  @override
  String get settingsAssetsLabel => 'Asset list';

  @override
  String get restoreInProgressMessage =>
      'A backup or restore is in progress. Please wait until it finishes.';

  @override
  String assetCreatedMessage(String assetName) {
    return '$assetName added';
  }

  @override
  String get currencyLabel => 'Currency';

  @override
  String get displayCurrencyLabel => 'Show in';

  @override
  String convertedAtTodayRateNote(String currency, String rate) {
    return 'Converted at today\'s rate, 1 $currency = $rate';
  }

  @override
  String get screenshotFillButton => 'Fill from screenshot';

  @override
  String get screenshotReadingLabel => 'Reading screenshot...';

  @override
  String get screenshotFilledMessage =>
      'Numbers from the screenshot are filled in. Check them before saving.';

  @override
  String screenshotNotFoundMessage(String asset) {
    return '$asset isn\'t in this screenshot. Try another one from Stockbit, Bibit, GoTrade, or Tokocrypto.';
  }

  @override
  String get screenshotReadFailedMessage =>
      'We couldn\'t read the screenshot. Check your internet connection, then try again.';

  @override
  String get screenshotPickFailedMessage =>
      'Couldn\'t open your gallery. Please try again.';

  @override
  String screenshotPartlyFilledMessage(String feedback) {
    return 'Some numbers are filled in. $feedback';
  }

  @override
  String screenshotUnusableMessage(String asset) {
    return 'The numbers in this screenshot don\'t fit $asset. Please fill them in yourself.';
  }

  @override
  String get assetSearchButton => 'Search stocks, ETFs, or crypto';

  @override
  String get assetSearchButtonHint =>
      'The name, code, and symbol are filled in for you.';

  @override
  String get assetSearchHint => 'Type a code or name, e.g. BBCA or Bitcoin';

  @override
  String get assetSearchEmptyMessage =>
      'No matching assets. Try another word, or fill in the form yourself.';

  @override
  String get assetSearchFailedMessage =>
      'Search needs an internet connection. Try again, or fill in the form yourself.';

  @override
  String get screenshotQuotaMessage =>
      'You\'ve used up today\'s screenshot reads. Fill in the numbers yourself, or try again tomorrow.';

  @override
  String get screenshotBusyMessage =>
      'The screenshot reader is busy right now. Wait a moment and try again, or fill in the numbers yourself.';

  @override
  String get assetSearchTabAll => 'All';

  @override
  String get hideSmallHoldingsLabel => 'Hide assets under 1 USD';

  @override
  String get hideSmallHoldingsSubtitle =>
      'Hidden from the Portfolio list, still included in totals.';

  @override
  String get hiddenBalanceSemantic => 'hidden';

  @override
  String get shareActionTooltip => 'Share';

  @override
  String get shareButtonLabel => 'Share';

  @override
  String get shareSaveButtonLabel => 'Save';

  @override
  String get shareSavedMessage => 'Card saved to gallery.';

  @override
  String get shareSaveFailedMessage =>
      'Couldn\'t save to gallery. Please try again.';

  @override
  String get shareSavePermissionDeniedMessage =>
      'Gallery permission denied. Enable it in device settings.';

  @override
  String get shareSheetTitle => 'Share card';

  @override
  String get shareFailedMessage => 'Couldn\'t share image. Please try again.';

  @override
  String get shareTabPerformance => 'Performance';

  @override
  String get shareTabByCategory => 'Category';

  @override
  String get shareTabByAsset => 'Asset';

  @override
  String get shareSizeSmall => 'Small';

  @override
  String get shareSizeLarge => 'Large';

  @override
  String get shareShowNominalLabel => 'Show amounts';

  @override
  String get sharePerfTitle => 'Portfolio Performance';

  @override
  String get shareAllTimeLabel => 'All time';

  @override
  String get shareReturnLabel => 'Return';

  @override
  String shareSinceLabel(String monthYear) {
    return 'Since $monthYear';
  }

  @override
  String shareBuyingSinceLabel(String monthYear) {
    return 'Buying since $monthYear';
  }

  @override
  String get shareInvestedLabel => 'Invested';

  @override
  String get shareCurrentValueLabel => 'Current value';

  @override
  String get shareProfitLabel => 'Profit';

  @override
  String get shareLossLabel => 'Loss';

  @override
  String get shareDurationLabel => 'Investing for';

  @override
  String get shareAssetsLabel => 'Assets';

  @override
  String get shareTopGainerLabel => 'Top gainer';

  @override
  String get shareAvgPriceLabel => 'Avg. price';

  @override
  String get shareCurrentPriceLabel => 'Current price';

  @override
  String get shareWeightLabel => 'Weight';

  @override
  String get shareValueLabel => 'Value';

  @override
  String get shareAllocCategoryTitle => 'Allocation by Category';

  @override
  String get shareAllocAssetTitle => 'Allocation by Asset';

  @override
  String get shareCategoriesWord => 'categories';

  @override
  String get shareAssetsWord => 'assets';

  @override
  String shareOthersLabel(int count) {
    return 'Others ($count)';
  }

  @override
  String shareDurationYearsMonths(int years, int months) {
    return '${years}y ${months}m';
  }

  @override
  String shareDurationYears(int years) {
    return '${years}y';
  }

  @override
  String shareDurationMonths(int months) {
    return '${months}m';
  }

  @override
  String get shareDurationUnderMonth => '< 1m';

  @override
  String get homeValueTitle => 'Portfolio value';

  @override
  String get hideBalanceTooltip => 'Hide balance';

  @override
  String get showBalanceTooltip => 'Show balance';

  @override
  String get chartIncompleteCaption => 'Data incomplete';

  @override
  String get portfolioChartSemanticLabel => 'Portfolio value chart';

  @override
  String get returnsEmptyMessage =>
      'Value changes appear after you record your first transaction.';

  @override
  String get dashboardAssetsHeader => 'Asset';

  @override
  String get dashboardAddTransactionLabel => 'Add transaction';

  @override
  String get emptyPortfolioHomeMessage =>
      'Record your first purchase and your portfolio value shows up here.';

  @override
  String get assetTableAvgPriceHeader => 'Avg Price';

  @override
  String get comparisonPortfolioLabel => 'My portfolio';

  @override
  String get comparisonIhsgLabel => 'IHSG';

  @override
  String get comparisonSp500Label => 'S&P 500';

  @override
  String get comparisonBitcoinLabel => 'Bitcoin';

  @override
  String get comparisonSectionTitle => 'Cumulative return';

  @override
  String get comparisonChartSemanticLabel =>
      'Return chart in percent: portfolio versus the market';

  @override
  String comparisonSummarySemantic(String range, String summary) {
    return 'Return $range: $summary';
  }

  @override
  String get comparisonNoData => 'No data yet';

  @override
  String get comparisonEmptyMessage =>
      'The comparison appears after you record your first purchase.';

  @override
  String get comparisonChartEmpty => 'Not enough data to draw yet.';

  @override
  String get comparisonMethodNote =>
      'These percentages only follow price changes, so buying, selling, and deposits do not change them. Your cash balance counts as part of the portfolio. The share card uses the same percentage. The percentage under Portfolio value can differ, because it is your profit or loss divided by the money you invested.';

  @override
  String get comparisonDividendNote =>
      'Dividends are not counted for the benchmarks, because IHSG and S&P 500 only track prices.';

  @override
  String get comparisonInfoTooltip => 'About these figures';

  @override
  String get comparisonIncompleteNote =>
      'Some benchmark data only starts after your first record, so those figures are estimates.';

  @override
  String get rebuildTitle => 'Rebuild history';

  @override
  String get rebuildSettingsSubtitle =>
      'From the monthly records kept before transactions';

  @override
  String get rebuildIntro =>
      'When the app moved to transactions, each asset got a single Opening balance. The app can rebuild its history from your monthly records. Transactions you entered yourself stay as they are.';

  @override
  String rebuildTxCount(int count, int records) {
    return '$count transactions from $records monthly records';
  }

  @override
  String get rebuildBecomesFund =>
      'Its value grew month to month, so it moves to Mutual Funds and its return is counted.';

  @override
  String get rebuildProblemsHeader => 'Needs your check';

  @override
  String get rebuildProblemMissingCost =>
      'The old records have no cost. Enter it in the Opening balance transaction.';

  @override
  String get rebuildProblemMissingPrices =>
      'Closing prices for those dates aren\'t available yet. Open this page again when you\'re online.';

  @override
  String get rebuildProblemInconsistent =>
      'The old records don\'t match what you hold, so the history isn\'t rebuilt automatically.';

  @override
  String get rebuildProblemUnsupportedCurrency =>
      'Manually priced assets in a foreign currency can\'t be rebuilt automatically yet.';

  @override
  String get rebuildEditOpening => 'Edit opening balance';

  @override
  String rebuildApply(int count) {
    return 'Rebuild $count assets';
  }

  @override
  String get rebuildConfirmTitle => 'Rebuild history?';

  @override
  String get rebuildConfirmMessage =>
      'Each Opening balance will be replaced with monthly transactions. Make sure you have a recent backup, so you can go back if the result looks wrong.';

  @override
  String get rebuildConfirmLabel => 'Rebuild';

  @override
  String get rebuildDone => 'History rebuilt.';

  @override
  String get rebuildEmptyTitle => 'Nothing to rebuild';

  @override
  String get rebuildEmptyMessage =>
      'Every asset already uses transaction history.';

  @override
  String get txFundFromCash => 'Pay from cash';

  @override
  String get txSettleToCash => 'Add the proceeds to cash';

  @override
  String get txTransferToCash => 'Move to another cash account';

  @override
  String get txCashAccountLabel => 'Cash account';

  @override
  String txCashBalance(String balance) {
    return 'Balance $balance';
  }

  @override
  String get txNoCashAccount =>
      'You don\'t have a cash asset yet. Add one in the asset list first.';

  @override
  String txCashLegBuy(String code) {
    return 'Buy $code';
  }

  @override
  String txCashLegSell(String code) {
    return 'Sell $code';
  }

  @override
  String txErrorCashShort(String available) {
    return 'Not enough cash for this (available $available). Lower the amount or turn off Pay from cash.';
  }

  @override
  String get txCashLegEditHint =>
      'This was recorded automatically from a purchase or sale. Edit that transaction instead.';

  @override
  String get txEnterTotalPaid => 'Enter total paid instead';

  @override
  String get txEnterTotalReceived => 'Enter total received instead';

  @override
  String get txEnterPrice => 'Enter price per unit instead';

  @override
  String get txTotalRequired => 'Enter the total first.';

  @override
  String get txTotalInvalid => 'The total must be more than the fee.';

  @override
  String get manualPriceSaveFailed =>
      'The price couldn\'t be saved. Try again.';

  @override
  String get returnChangeHeader => 'Change';

  @override
  String get totalReturnTitle => 'Portfolio value change';

  @override
  String get totalReturnInfoNote =>
      'The difference in your portfolio value from the previous period. Deposits and withdrawals are included, so this isn\'t profit or loss. Profit/loss without deposits is at the top of Home and in Cumulative return.';

  @override
  String get historyDailyLabel => 'Daily';

  @override
  String get returnRangeTitle => 'Time range';

  @override
  String get returnRangePastThreeYears => 'Past 3 years';

  @override
  String get returnShowAllTooltip => 'Show all';

  @override
  String get returnShowLessTooltip => 'Show less';

  @override
  String get allocationTitle => 'Portfolio allocation';

  @override
  String get allocationCategoryLabel => 'Category';

  @override
  String allocationAssetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count assets',
      one: '1 asset',
    );
    return '$_temp0';
  }
}
