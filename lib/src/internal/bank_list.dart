/// Internal representation of a bank entry used by [DefaultNigerianBankResolver].
class BankEntry {
  const BankEntry({
    required this.displayName,
    required this.searchKey,
    required this.keywords,
    this.code,
  });

  /// Human-readable name ("Premium Trust Bank").
  final String displayName;

  /// Uppercase key used for direct `contains` match ("PREMIUM TRUST").
  final String searchKey;

  /// Secondary fuzzy keywords scored against OCR text.
  final List<String> keywords;

  /// Optional CBN / NIP code.
  final String? code;
}

/// Built-in Nigerian bank list extracted from the Blayzz_Pay /
/// PremiumMobile scan-to-pay production flows. This list is a best
/// effort and intentionally conservative — host apps that need an
/// authoritative list should wire in a [RemoteBankResolver].
const List<BankEntry> kDefaultNigerianBanks = <BankEntry>[
  BankEntry(
      displayName: 'Access Bank',
      searchKey: 'ACCESS BANK',
      keywords: ['ACCESS'],
      code: '044'),
  BankEntry(
      displayName: 'Citibank Nigeria',
      searchKey: 'CITIBANK',
      keywords: ['CITI'],
      code: '023'),
  BankEntry(
      displayName: 'Ecobank Nigeria',
      searchKey: 'ECOBANK',
      keywords: ['ECO BANK', 'ECO'],
      code: '050'),
  BankEntry(
      displayName: 'Fidelity Bank',
      searchKey: 'FIDELITY BANK',
      keywords: ['FIDELITY'],
      code: '070'),
  BankEntry(
      displayName: 'First Bank of Nigeria',
      searchKey: 'FIRST BANK',
      keywords: ['FIRSTBANK', 'FBN'],
      code: '011'),
  BankEntry(
      displayName: 'First City Monument Bank',
      searchKey: 'FCMB',
      keywords: ['FIRST CITY MONUMENT'],
      code: '214'),
  BankEntry(
      displayName: 'Globus Bank',
      searchKey: 'GLOBUS BANK',
      keywords: ['GLOBUS'],
      code: '103'),
  BankEntry(
      displayName: 'Guaranty Trust Bank',
      searchKey: 'GTBANK',
      keywords: ['GTB', 'GUARANTY TRUST', 'GT BANK']),
  BankEntry(
      displayName: 'Heritage Bank',
      searchKey: 'HERITAGE BANK',
      keywords: ['HERITAGE']),
  BankEntry(
      displayName: 'Jaiz Bank', searchKey: 'JAIZ BANK', keywords: ['JAIZ']),
  BankEntry(
      displayName: 'Keystone Bank',
      searchKey: 'KEYSTONE BANK',
      keywords: ['KEYSTONE']),
  BankEntry(
      displayName: 'Kuda Microfinance Bank',
      searchKey: 'KUDA',
      keywords: ['KUDA BANK']),
  BankEntry(
      displayName: 'Opay', searchKey: 'OPAY', keywords: ['O PAY', 'OPAY DIGITAL']),
  BankEntry(
      displayName: 'Palmpay',
      searchKey: 'PALMPAY',
      keywords: ['PALM PAY']),
  BankEntry(
      displayName: 'Parallex Bank',
      searchKey: 'PARALLEX BANK',
      keywords: ['PARALLEX']),
  BankEntry(
      displayName: 'Polaris Bank',
      searchKey: 'POLARIS BANK',
      keywords: ['POLARIS']),
  BankEntry(
      displayName: 'Premium Trust Bank',
      searchKey: 'PREMIUM TRUST',
      keywords: ['PREMIUMTRUST', 'PTB', 'PREMIUM-TRUST']),
  BankEntry(
      displayName: 'Providus Bank',
      searchKey: 'PROVIDUS BANK',
      keywords: ['PROVIDUS']),
  BankEntry(
      displayName: 'Stanbic IBTC Bank',
      searchKey: 'STANBIC IBTC',
      keywords: ['STANBIC', 'IBTC']),
  BankEntry(
      displayName: 'Standard Chartered Bank',
      searchKey: 'STANDARD CHARTERED',
      keywords: ['STAN CHART']),
  BankEntry(
      displayName: 'Sterling Bank',
      searchKey: 'STERLING BANK',
      keywords: ['STERLING']),
  BankEntry(
      displayName: 'SunTrust Bank',
      searchKey: 'SUNTRUST BANK',
      keywords: ['SUN TRUST', 'SUNTRUST']),
  BankEntry(
      displayName: 'TAJBank',
      searchKey: 'TAJBANK',
      keywords: ['TAJ BANK', 'TAJ']),
  BankEntry(
      displayName: 'Titan Trust Bank',
      searchKey: 'TITAN TRUST',
      keywords: ['TITAN']),
  BankEntry(
      displayName: 'Union Bank of Nigeria',
      searchKey: 'UNION BANK',
      keywords: ['UNION']),
  BankEntry(
      displayName: 'United Bank for Africa',
      searchKey: 'UBA',
      keywords: ['UNITED BANK FOR AFRICA']),
  BankEntry(
      displayName: 'Unity Bank',
      searchKey: 'UNITY BANK',
      keywords: ['UNITY']),
  BankEntry(
      displayName: 'Wema Bank', searchKey: 'WEMA BANK', keywords: ['WEMA']),
  BankEntry(
      displayName: 'Zenith Bank',
      searchKey: 'ZENITH BANK',
      keywords: ['ZENITH']),
];
