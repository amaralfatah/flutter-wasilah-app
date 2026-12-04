/// Rentang chart harga, sama dengan chart lain di app (1D 1W 1M 3M YTD 1Y All).
///
/// `range` dan `interval` adalah parameter Yahoo Finance. [all] memakai
/// `max` dengan interval bulanan supaya muatan tetap kecil untuk aset
/// yang sudah puluhan tahun diperdagangkan.
enum ChartRange {
  oneDay('1d', '1m'),
  oneWeek('5d', '15m'),
  oneMonth('1mo', '60m'),
  threeMonths('3mo', '1d'),
  yearToDate('ytd', '1d'),
  oneYear('1y', '1d'),
  all('max', '1mo');

  const ChartRange(this.range, this.interval);

  final String range;
  final String interval;
}
