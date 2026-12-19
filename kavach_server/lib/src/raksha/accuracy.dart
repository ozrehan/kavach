/// Kavach accuracy engine: pure Dart, no API keys, fail-soft.
///
/// Weighted scam scoring, negation handling, URL/UPI/phone extraction,
/// OCR cleanup, amount/date extraction, language detection, Easy Read
/// chunking, currency scoring and bus-number extraction. Kept separate
/// from the endpoint so every rule is unit-testable without a database.
library;

class ScamAnalysis {
  final String verdict; // SAFE | RISKY | FRAUD
  final int score; // weighted signal score
  final int confidence; // 0-100
  final List<String> reasons;
  final List<String> urls;
  final List<String> phones;
  final List<String> upiIds;
  final bool isSafetyAdvice;
  const ScamAnalysis({
    required this.verdict,
    required this.score,
    required this.confidence,
    required this.reasons,
    required this.urls,
    required this.phones,
    required this.upiIds,
    required this.isSafetyAdvice,
  });
}

/// Safety advice ("OTP mat do", "never share your PIN") talks about
/// fraud to prevent it — it must not itself be flagged FRAUD.
bool isSafetyAdvice(String text) {
  final t = text.toLowerCase();
  const advice = [
    'otp mat',
    'pin mat',
    'password mat',
    'mat share',
    'kabhi mat',
    'never share',
    'do not share',
    "don't share",
    'share mat',
    'otp kisi ko mat',
    'pin kisi ko mat',
    'savdhaan raho',
    'stay safe',
    'fraud se bacho',
    'dhokha se bacho',
    'evariki cheppakandi',
    'cheppakandi',
    'jagratha',
    'bank kabhi otp nahi',
    'bank will never ask',
    'koi bhi otp mange to',
  ];
  const secrecy = [
    'kisi ko mat batao',
    'secret rakho',
    'phone mat kato',
    'call par raho',
    'video call par raho',
  ];
  if (secrecy.any(t.contains)) return false;
  return advice.any(t.contains);
}

List<String> extractUrls(String text) => RegExp(
  r'(https?://[^\s]+|www\.[^\s]+|[a-z0-9-]+\.(?:xyz|top|click|link|online|site|icu|buzz|work|live|info|co|in|com|ly|me|io|gl|gy|gd|ow)(?:/[^\s]*)?)',
  caseSensitive: false,
).allMatches(text.toLowerCase()).map((m) => m.group(0)!).toSet().toList();

List<String> extractPhones(String text) =>
    RegExp(r'(?:\+91[\s-]?)?[6-9](?:[\s-]?\d){9}\b')
        .allMatches(text)
        .map((m) => m.group(0)!.replaceAll(RegExp(r'[\s-]'), ''))
        .toSet()
        .toList();

List<String> extractUpiIds(String text) => RegExp(
  r'[a-z0-9._-]{2,}@[a-z]{2,}',
  caseSensitive: false,
).allMatches(text).map((m) => m.group(0)!).toSet().toList();

/// Suspicious URL signals: shorteners, IP hosts, lookalike bank names,
/// punycode, excessive subdomains, risky TLDs.
List<String> suspiciousUrlReasons(String url) {
  final u = url.toLowerCase();
  final reasons = <String>[];
  const shorteners = [
    'bit.ly',
    'tinyurl',
    't.co/',
    'goo.gl',
    'rb.gy',
    'cutt.ly',
    'shorturl',
    'is.gd',
    'ow.ly',
  ];
  if (shorteners.any(u.contains)) {
    reasons.add('shortened link hides destination');
  }
  if (RegExp(r'https?://\d{1,3}(\.\d{1,3}){3}').hasMatch(u)) {
    reasons.add('link uses a raw IP address');
  }
  if (u.contains('xn--')) {
    reasons.add('punycode lookalike domain');
  }
  final host = u
      .replaceAll(RegExp(r'^https?://'), '')
      .replaceAll(RegExp(r'^www\.'), '')
      .split('/')
      .first;
  if (host.split('.').length >= 4) reasons.add('too many subdomains');
  const bankWords = [
    'sbi',
    'hdfc',
    'icici',
    'axis',
    'pnb',
    'kotak',
    'paytm',
    'phonepe',
    'gpay',
    'upi',
    'kyc',
    'bank',
  ];
  const official = [
    'sbi.co.in',
    'onlinesbi.sbi',
    'hdfcbank.com',
    'icicibank.com',
    'axisbank.com',
    'pnbindia.in',
    'kotak.com',
    'paytm.com',
    'phonepe.com',
    'npci.org.in',
    'rbi.org.in',
  ];
  if (bankWords.any(host.contains) && !official.any(host.endsWith)) {
    reasons.add('bank/payment name on unofficial domain');
  }
  if (RegExp(r'\.(xyz|top|click|icu|buzz|work|live)$').hasMatch(host)) {
    reasons.add('high-risk domain ending');
  }
  return reasons;
}

/// Weighted scoring: each signal category adds points; combinations
/// (urgency + money + secrecy) boost. Thresholds: >=55 FRAUD,
/// >=25 RISKY, else SAFE.
ScamAnalysis analyzeScam(String rawText) {
  final text = normalizeOcrText(rawText);
  final t = text.toLowerCase();
  bool has(List<String> w) => w.any(t.contains);
  final advice = isSafetyAdvice(text);
  final urls = extractUrls(text);
  final phones = extractPhones(text);
  final upiIds = extractUpiIds(text);

  var score = 0;
  final reasons = <String>[];
  void signal(bool hit, int points, String reason) {
    if (hit) {
      score += points;
      reasons.add(reason);
    }
  }

  final asksSecret =
      has([
        'otp',
        'ओटीपी',
        'cvv',
        'password',
        'पासवर्ड',
        'mpin',
        'upi pin',
      ]) ||
      RegExp(r'\bpin\b').hasMatch(t);
  signal(asksSecret, 30, 'asks for OTP/PIN/password');
  signal(
    has([
      'kyc',
      'account band',
      'account block',
      'account freeze',
      'account suspend',
      'khata band',
      'खाता बंद',
      'bank account',
      'reserve bank',
      'rbi officer',
      'account close ho',
      'sim band',
      'sim block',
    ]),
    25,
    'bank/KYC threat',
  );
  signal(
    has([
      'digital arrest',
      'police',
      'cbi',
      'arrest warrant',
      'court notice',
      'गिरफ्तारी',
      'customs officer',
      'narcotics',
      'money laundering',
    ]),
    30,
    'digital arrest / police threat',
  );
  final urgency = has([
    'turant',
    'abhi karo',
    'urgent',
    'ventane',
    'last chance',
    'तुरंत',
    'immediately',
    'within 1 hour',
    'within 24 hours',
    'aaj hi',
    'jaldi karo',
    'account band ho jayega',
    'expire ho jayega',
  ]);
  signal(urgency, 15, 'creates urgency');
  signal(
    has([
      'lottery',
      'prize',
      'inaam',
      'इनाम',
      'cashback',
      'refund milega',
      'you have won',
      'lucky draw',
      'gift mila',
      'free recharge',
    ]),
    20,
    'prize/refund bait',
  );
  signal(
    has([
      'anydesk',
      'teamviewer',
      'screen share',
      'link par click',
      'click this link',
      'link click karo',
      'apk download',
      'app install karo',
      'remote access',
    ]),
    25,
    'remote access / suspicious link',
  );
  final money = has([
    'upi',
    'payment karo',
    'paisa bhejo',
    'money transfer',
    'paise bhejo',
    'dabbu pampu',
    'amount bhejo',
    'transfer karo',
  ]);
  signal(money && urgency, 20, 'urgent payment pressure');
  signal(money && !urgency, 10, 'payment demand');
  signal(
    has([
      'qr code scan',
      'scan karo paisa',
      'receive money scan',
      'qr scan karo paisa milega',
    ]),
    25,
    'QR scan to receive money trick',
  );
  signal(
    has([
      'kisi ko mat batao',
      'secret rakho',
      'ghar par mat batao',
      'phone mat kato',
      'call par raho',
      'video call par raho',
      'evariki cheppaku',
    ]),
    20,
    'secrecy / stay-on-call pressure',
  );
  signal(
    has([
      'job milegi',
      'part time job',
      'ghar baithe kamao',
      'investment double',
      'paisa double',
      'trading profit guarantee',
      'loan turant',
      'bina documents loan',
    ]),
    15,
    'job/investment/loan bait',
  );
  for (final url in urls) {
    for (final r in suspiciousUrlReasons(url)) {
      score += 15;
      if (!reasons.contains(r)) reasons.add(r);
    }
  }
  // Combination boost: urgency + money + secret is the classic trap.
  if (urgency && money && asksSecret) {
    score += 20;
    reasons.add('urgency + payment + OTP combination');
  }

  if (advice && score < 70) {
    // Advice about fraud is not fraud. Keep a small score only if it
    // also carries a suspicious link.
    final linkScore = urls.isEmpty ? 0 : 15;
    return ScamAnalysis(
      verdict: linkScore >= 25 ? 'RISKY' : 'SAFE',
      score: linkScore,
      confidence: 85,
      reasons: ['safety advice, not a scam message'],
      urls: urls,
      phones: phones,
      upiIds: upiIds,
      isSafetyAdvice: true,
    );
  }

  final verdict = score >= 55
      ? 'FRAUD'
      : score >= 25
      ? 'RISKY'
      : 'SAFE';
  final confidence = verdict == 'FRAUD'
      ? (70 + (score - 55) ~/ 2).clamp(70, 98)
      : verdict == 'RISKY'
      ? (55 + score ~/ 2).clamp(55, 85)
      : (score == 0 ? 90 : 75);
  return ScamAnalysis(
    verdict: verdict,
    score: score,
    confidence: confidence,
    reasons: reasons,
    urls: urls,
    phones: phones,
    upiIds: upiIds,
    isSafetyAdvice: advice,
  );
}

/// OCR cleanup: collapse whitespace, fix common digit confusions inside
/// number-like tokens (O->0, l/I->1, S->5 in dates/amounts), tidy rupee.
String normalizeOcrText(String raw) {
  var text = raw.replaceAll(RegExp(r'[ \t]+'), ' ').trim();
  text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n');
  // Fix confusions only inside tokens that already contain a digit.
  text = text.replaceAllMapped(RegExp(r'[A-Za-z0-9]*\d[A-Za-z0-9/.-]*'), (m) {
    final token = m.group(0)!;
    if (!RegExp(r'[/.-]').hasMatch(token) && token.length < 4) return token;
    return token
        .replaceAll('O', '0')
        .replaceAll('o', '0')
        .replaceAll('l', '1')
        .replaceAll('I', '1');
  });
  return text;
}

/// Amounts mentioned: ₹500, Rs. 1,200, 500 rupees/rupaye.
List<int> extractAmounts(String text) {
  final out = <int>[];
  final patterns = [
    RegExp(r'(?:₹|rs\.?|inr)\s*([0-9][0-9,]*)', caseSensitive: false),
    RegExp(r'([0-9][0-9,]*)\s*(?:rupees|rupaye|rupaiya)', caseSensitive: false),
  ];
  for (final p in patterns) {
    for (final m in p.allMatches(text)) {
      final v = int.tryParse(m.group(1)!.replaceAll(',', ''));
      if (v != null && !out.contains(v)) out.add(v);
    }
  }
  return out;
}

/// Expiry dates: Exp 12/2027, Expiry: 12-27, Use by 05/06/2027,
/// Best before JUN 2027. Returns normalized MM/YYYY or DD/MM/YYYY.
String? extractExpiry(String raw) {
  final text = normalizeOcrText(raw);
  final labelled = RegExp(
    r'(?:exp|expiry|use by|best before|valid till)[^0-9a-z]*'
    r'([0-9]{1,2})[/\-.]([0-9]{1,2})[/\-.]([0-9]{2,4})',
    caseSensitive: false,
  ).firstMatch(text);
  if (labelled != null) {
    final y = labelled.group(3)!;
    return '${labelled.group(1)}/${labelled.group(2)}/'
        '${y.length == 2 ? '20$y' : y}';
  }
  final monthYear = RegExp(
    r'(?:exp|expiry|use by|best before|valid till)[^0-9a-z]*'
    r'([0-9]{1,2})[/\-.]([0-9]{2,4})',
    caseSensitive: false,
  ).firstMatch(text);
  if (monthYear != null) {
    final m = int.parse(monthYear.group(1)!);
    final y = monthYear.group(2)!;
    if (m >= 1 && m <= 12) {
      return '${m.toString().padLeft(2, '0')}/${y.length == 2 ? '20$y' : y}';
    }
  }
  const months = {
    'jan': '01',
    'feb': '02',
    'mar': '03',
    'apr': '04',
    'may': '05',
    'jun': '06',
    'jul': '07',
    'aug': '08',
    'sep': '09',
    'oct': '10',
    'nov': '11',
    'dec': '12',
  };
  final named = RegExp(
    r'(?:exp|expiry|use by|best before)[^a-z]*'
    r'(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\s*[- ]?\s*([0-9]{2,4})',
    caseSensitive: false,
  ).firstMatch(text);
  if (named != null) {
    final y = named.group(2)!;
    return '${months[named.group(1)!.toLowerCase()]}/'
        '${y.length == 2 ? '20$y' : y}';
  }
  return null;
}

/// Medicine name heuristic: first line that looks like a name
/// (letters, optional strength like 500mg), skipping label boilerplate.
String? extractMedicineName(String raw) {
  const skip = [
    'tablet',
    'tablets',
    'capsule',
    'exp',
    'mfg',
    'batch',
    'mrp',
    'store',
    'keep',
    'dosage',
    'composition',
  ];
  for (final line in raw.split('\n')) {
    final l = line.trim();
    if (l.length < 4 || l.length > 60) continue;
    if (!RegExp(r'[A-Za-z]{4,}').hasMatch(l)) continue;
    final lower = l.toLowerCase();
    if (skip.any((s) => lower == s)) continue;
    if (RegExp(r'\d+\s*(mg|ml|mcg|g)\b', caseSensitive: false).hasMatch(l) ||
        RegExp(r'^[A-Z][a-zA-Z]+(?: [A-Z][a-zA-Z]+){0,3}$').hasMatch(l)) {
      return l;
    }
  }
  return null;
}

/// Language detection: script first (Devanagari/Telugu), then keyword
/// scoring for roman Hindi vs roman Telugu vs English.
String detectLanguage(String text, {String fallback = 'hi-IN'}) {
  if (RegExp(r'[\u0900-\u097F]').hasMatch(text)) return 'hi-IN';
  if (RegExp(r'[\u0C00-\u0C7F]').hasMatch(text)) return 'te-IN';
  final t = ' ${text.toLowerCase()} ';
  const hindi = [
    ' karo ',
    ' hai ',
    ' nahi ',
    ' bhejo ',
    ' paisa ',
    ' aapka ',
    ' band ',
    ' turant ',
    ' dawai ',
    ' ghar ',
    ' mein ',
    ' kya ',
  ];
  const telugu = [
    ' cheyandi ',
    ' kavali ',
    ' entha ',
    ' dabbu ',
    ' mandu ',
    ' meeru ',
    ' undi ',
    ' pampu ',
    ' chaduvu ',
    ' sahayam ',
    ' ventane ',
    ' kaadu ',
  ];
  const english = [
    ' the ',
    ' your ',
    ' please ',
    ' account ',
    ' will ',
    ' this ',
    ' you ',
    ' with ',
  ];
  int score(List<String> w) => w.where(t.contains).length;
  final h = score(hindi), te = score(telugu), en = score(english);
  if (te > h && te >= en && te > 0) return 'te-IN';
  if (h >= en && h > 0) return 'hi-IN';
  if (en > 0) return 'en-IN';
  return fallback;
}

/// Easy Read: split sentences, chunk long ones at commas/conjunctions,
/// cap 4 short lines of at most ~9 words for dyslexia reading.
String easyReadLines(String raw) {
  final clean = normalizeOcrText(raw).replaceAll('\n', ' ');
  if (clean.isEmpty) return 'Kuch padh nahi paya. Phir se try karo.';
  final sentences = clean
      .split(RegExp(r'(?<=[.!?।])\s+'))
      .where((s) => s.trim().isNotEmpty);
  final lines = <String>[];
  for (final sentence in sentences) {
    var rest = sentence.trim();
    while (rest.split(' ').length > 9 && lines.length < 4) {
      final words = rest.split(' ');
      var cut = 9;
      for (var i = 6; i < 10 && i < words.length; i++) {
        if (words[i].endsWith(',') ||
            ['aur', 'and', 'lekin', 'but', 'phir'].contains(words[i])) {
          cut = i + 1;
          break;
        }
      }
      lines.add(words.take(cut).join(' ').replaceAll(RegExp(r',$'), ''));
      rest = words.skip(cut).join(' ');
    }
    if (rest.isNotEmpty && lines.length < 4) lines.add(rest);
    if (lines.length >= 4) break;
  }
  return lines.take(4).join('\n');
}

/// Currency denomination scoring from multiple OCR tokens: each token
/// votes, bank text boosts confidence. Returns (denomination, score).
(int?, int) scoreDenomination(String ocrText) {
  final t = ocrText.toLowerCase();
  final bankBoost =
      (t.contains('reserve bank') ||
          t.contains('bharatiya') ||
          t.contains('rupees') ||
          t.contains('rupaye') ||
          t.contains('₹'))
      ? 2
      : 0;
  final scores = <int, int>{};
  for (final d in [500, 200, 100, 50, 20, 10]) {
    final hits = RegExp('(^|[^0-9])$d([^0-9]|\$)').allMatches(t).length;
    if (hits > 0) scores[d] = hits * 3 + bankBoost;
  }
  const words = {
    'five hundred': 500,
    'two hundred': 200,
    'one hundred': 100,
    'fifty': 50,
    'twenty': 20,
    'paanch sau': 500,
    'do sau': 200,
    'ek sau': 100,
    'pachaas': 50,
  };
  words.forEach((w, d) {
    if (t.contains(w)) scores[d] = (scores[d] ?? 0) + 4;
  });
  if (scores.isEmpty) return (null, 0);
  final best = scores.entries.reduce((a, b) => a.value >= b.value ? a : b);
  // Weak single small-number evidence without bank text: uncertain.
  if (best.value < 4) return (null, best.value);
  return (best.key, best.value);
}

/// Bus/route number patterns: 47K, 218D, 10H, Route 5, No. 300.
List<String> extractBusNumbers(String text) {
  final out = <String>[];
  for (final m in RegExp(
    r'\b(?:route|bus|no\.?)?\s*([0-9]{1,3}[A-Za-z]?)\b',
    caseSensitive: false,
  ).allMatches(text)) {
    final v = m.group(1)!.toUpperCase();
    if (RegExp(r'[A-Za-z]').hasMatch(v) && !out.contains(v)) out.add(v);
  }
  return out;
}

/// Strict UPI QR validation for backend re-check of scanned payloads.
class UpiValidation {
  final bool valid;
  final bool amountMissing;
  final bool receiverLooksPersonal;
  final String receiverVpa;
  final String receiverName;
  final double? amount;
  final List<String> warnings;
  const UpiValidation({
    required this.valid,
    required this.amountMissing,
    required this.receiverLooksPersonal,
    required this.receiverVpa,
    required this.receiverName,
    required this.amount,
    required this.warnings,
  });
}

UpiValidation validateUpiQr(String raw) {
  final warnings = <String>[];
  final uri = Uri.tryParse(raw.trim());
  if (uri == null || uri.scheme.toLowerCase() != 'upi') {
    return const UpiValidation(
      valid: false,
      amountMissing: true,
      receiverLooksPersonal: false,
      receiverVpa: '',
      receiverName: '',
      amount: null,
      warnings: ['not a UPI payment QR'],
    );
  }
  final q = uri.queryParameters;
  final vpa = q['pa'] ?? '';
  final name = q['pn'] ?? '';
  final amount = double.tryParse(q['am'] ?? '');
  if (!RegExp(
    r'^[a-z0-9._-]{2,}@[a-z]{2,}$',
    caseSensitive: false,
  ).hasMatch(vpa)) {
    warnings.add('receiver UPI ID format looks wrong');
  }
  if (amount == null) {
    warnings.add('amount missing: collect-request risk');
  } else if (amount <= 0 || amount > 100000) {
    warnings.add('amount looks unusual, check carefully');
  }
  final local = vpa.split('@').first;
  final personal =
      RegExp(r'^[6-9]\d{9}$').hasMatch(local) || name.trim().isEmpty;
  if (personal) warnings.add('receiver looks like a personal number');
  return UpiValidation(
    valid: warnings.isEmpty || amount != null,
    amountMissing: amount == null,
    receiverLooksPersonal: personal,
    receiverVpa: vpa,
    receiverName: name,
    amount: amount,
    warnings: warnings,
  );
}
