/// The currencies two central banks publish a rate for. One that is not in its
/// list goes through the blend of several sources (`ENG-002` rule 5).
library;

/// Quoted by the European Central Bank for one euro
/// [Verified: all in its table of 2026-12-18, read through the service].
const euroRates = {
  'AUD', 'BRL', 'CAD', 'CHF', 'CNY', 'CZK', 'DKK', 'GBP', 'HKD', 'HUF', //
  'IDR', 'ILS', 'INR', 'ISK', 'JPY', 'KRW', 'MXN', 'MYR', 'NOK', 'NZD',
  'PHP', 'PLN', 'RON', 'SEK', 'SGD', 'THB', 'TRY', 'USD', 'ZAR',
};

/// Quoted in dinars by the Tunisian central bank, the euro included
/// [Verified: the service's list for this bank, 2026-12-22].
const dinarRates = {
  'AED', 'BHD', 'CAD', 'CHF', 'CNY', 'DKK', 'DZD', 'EUR', 'GBP', 'JPY', //
  'KWD', 'LYD', 'MAD', 'MRU', 'NOK', 'OMR', 'QAR', 'SAR', 'SEK', 'USD',
};
