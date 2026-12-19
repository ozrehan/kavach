/// Pure parsers for the three reader features. No payment is ever
/// initiated — Kavach only reads and warns.
class UpiQrInfo {
  final String receiverVpa;
  final String receiverName;
  final String amount;
  final String note;
  final bool isUpi;
  const UpiQrInfo({
    required this.receiverVpa,
    required this.receiverName,
    required this.amount,
    required this.note,
    required this.isUpi,
  });

  bool get amountMissing => amount.trim().isEmpty;

  /// Heuristic only: VPA local part looks like a personal mobile number.
  bool get receiverLooksPersonal {
    final local = receiverVpa.split('@').first;
    return RegExp(r'^[6-9]\d{9}$').hasMatch(local) ||
        receiverName.trim().isEmpty;
  }

  String spoken(String language) {
    final te = language.startsWith('te');
    final en = language.startsWith('en');
    final who = receiverName.isNotEmpty ? receiverName : receiverVpa;
    if (!isUpi) {
      return en
          ? 'This is not a UPI payment QR. Do not pay from this code.'
          : te
          ? 'Idi UPI payment QR kaadu. Deeni nunchi payment cheyakandi.'
          : 'Yeh UPI payment QR nahi hai. Isse payment mat karo.';
    }
    if (amountMissing) {
      return en
          ? 'Warning. Amount is not written in this QR. This can be a '
                'collect request trick. Receiver is $who. '
                'Check amount yourself before paying.'
          : te
          ? 'Jagratta. Ee QR lo amount ledu. Idi collect request mosam '
                'kavachu. Receiver $who. Payment mundu amount check cheyandi.'
          : 'Savdhaan. Is QR mein amount nahi likha. Yeh collect request '
                'dhokha ho sakta hai. Receiver $who hai. '
                'Payment se pehle amount khud check karo.';
    }
    final personal = receiverLooksPersonal
        ? (en
              ? ' Receiver looks like a personal number, confirm before paying.'
              : te
              ? ' Receiver personal number la undi, confirm cheyandi.'
              : ' Receiver personal number lagta hai, pehle confirm karo.')
        : '';
    return en
        ? 'Payment of $amount rupees to $who.$personal'
        : te
        ? '$amount rupees payment $who ki.$personal'
        : '$amount rupaye ka payment $who ko jayega.$personal';
  }

  String get easyLines =>
      'Receiver: ${receiverName.isEmpty ? receiverVpa : receiverName}\n'
      'UPI ID: $receiverVpa\n'
      'Amount: ${amountMissing ? 'NOT WRITTEN - risk' : 'Rs $amount'}'
      '${note.isEmpty ? '' : '\nNote: $note'}';
}

UpiQrInfo parseUpiQr(String raw) {
  final text = raw.trim();
  final uri = Uri.tryParse(text);
  if (uri == null || uri.scheme.toLowerCase() != 'upi') {
    return const UpiQrInfo(
      receiverVpa: '',
      receiverName: '',
      amount: '',
      note: '',
      isUpi: false,
    );
  }
  final q = uri.queryParameters;
  return UpiQrInfo(
    receiverVpa: q['pa'] ?? '',
    receiverName: q['pn'] ?? '',
    amount: q['am'] ?? '',
    note: q['tn'] ?? '',
    isUpi: true,
  );
}

/// OCR-based currency denomination detection. Honest: reads printed
/// numbers / Reserve Bank text from OCR, not an ML classifier.
/// Returns denomination or null when uncertain.
int? detectDenomination(String ocrText) {
  final t = ocrText.toLowerCase();
  final hasBankText =
      t.contains('reserve bank') ||
      t.contains('bharatiya') ||
      t.contains('rupees') ||
      t.contains('rupaye') ||
      t.contains('₹');
  // Largest first so 500 is not read as 50.
  for (final d in [500, 200, 100, 50, 20, 10]) {
    if (RegExp('(^|[^0-9])$d([^0-9]|\$)').hasMatch(t)) {
      // A bare number with no bank text is weak evidence for small notes.
      if (hasBankText || d >= 100) return d;
    }
  }
  final words = <String, int>{
    'five hundred': 500,
    'two hundred': 200,
    'one hundred': 100,
    'fifty': 50,
    'twenty': 20,
    'ten rupees': 10,
    'paanch sau': 500,
    'do sau': 200,
    'ek sau': 100,
    'pachaas': 50,
    'bees': 20,
  };
  for (final e in words.entries) {
    if (t.contains(e.key)) return e.value;
  }
  return null;
}

String denominationSpoken(int? denomination, String language) {
  final te = language.startsWith('te');
  final en = language.startsWith('en');
  if (denomination == null) {
    return en
        ? 'Not sure. Bring the note closer and scan again.'
        : te
        ? 'Sure ga teliyaledu. Note daggaraga petti malli scan cheyandi.'
        : 'Pakka nahi pata. Note paas lao aur phir scan karo.';
  }
  return en
      ? 'This is a $denomination rupee note.'
      : te
      ? 'Idi $denomination rupees note.'
      : 'Yeh $denomination rupaye ka note hai.';
}

/// Signboard / bus number: keep big readable lines + numbers first.
String signboardSummary(String ocrText) {
  final lines = ocrText
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  if (lines.isEmpty) return '';
  lines.sort((a, b) {
    final aNum = RegExp(r'\d').hasMatch(a) ? 0 : 1;
    final bNum = RegExp(r'\d').hasMatch(b) ? 0 : 1;
    if (aNum != bNum) return aNum - bNum;
    return b.length - a.length;
  });
  return lines.take(4).join('\n');
}
