/// Voice control of the whole app: spoken/typed command -> app action.
/// Hindi, Hinglish, Telugu (roman) and English keywords, plus some
/// Devanagari. Order matters: specific commands before generic ones.
enum KavachCommand {
  sos,
  callFamily,
  scanMedicine,
  scanQr,
  readCurrency,
  readSignboard,
  checkScam,
  repeat,
  slower,
  faster,
  biggerText,
  smallerText,
  langHindi,
  langTelugu,
  langEnglish,
  openScan,
  openVoice,
  openEasyRead,
  openMedicine,
  openFamily,
  openHistory,
  openSettings,
  openHome,
  goBack,
  unknown,
}

class ParsedCommand {
  final KavachCommand command;
  final String label;
  const ParsedCommand(this.command, this.label);
}

ParsedCommand parseCommand(String raw) {
  final t = ' ${raw.toLowerCase().trim()} ';
  bool has(List<String> words) => words.any(t.contains);

  if (has([
    'sos',
    'emergency',
    'madad',
    'bachao',
    'sahayam',
    'help me',
    'मदद',
    'बचाओ',
  ])) {
    return const ParsedCommand(KavachCommand.sos, 'SOS');
  }
  if (has([
    'call family',
    'family ko call',
    'ghar call',
    'call karo',
    'phone karo',
    'kutumbam call',
    'परिवार को कॉल',
  ])) {
    return const ParsedCommand(KavachCommand.callFamily, 'Call family');
  }
  if (has([
    'dawai scan',
    'medicine scan',
    'scan medicine',
    'mandu scan',
    'दवाई स्कैन',
    'tablet scan',
  ])) {
    return const ParsedCommand(KavachCommand.scanMedicine, 'Scan medicine');
  }
  if (has([
    'qr scan',
    'qr code',
    'upi scan',
    'payment qr',
    'qr chaduvu',
    'amount kitna',
  ])) {
    return const ParsedCommand(KavachCommand.scanQr, 'Scan UPI QR');
  }
  if (has([
    'note kitna',
    'currency',
    'note padho',
    'paisa kitna',
    'dabbu entha',
    'note entha',
    'which note',
  ])) {
    return const ParsedCommand(
      KavachCommand.readCurrency,
      'Read currency note',
    );
  }
  if (has([
    'board padho',
    'signboard',
    'bus number',
    'bus padho',
    'board chaduvu',
    'read board',
  ])) {
    return const ParsedCommand(KavachCommand.readSignboard, 'Read signboard');
  }
  if (has([
    'scam',
    'fraud',
    'dhokha',
    'check karo',
    'safe hai',
    'message check',
  ])) {
    return const ParsedCommand(KavachCommand.checkScam, 'Scam check');
  }
  if (has(['repeat', 'phir se', 'dobara', 'malli cheppu', 'फिर से', 'again'])) {
    return const ParsedCommand(KavachCommand.repeat, 'Repeat');
  }
  if (has(['slower', 'slow', 'dheere', 'medaga', 'धीरे'])) {
    return const ParsedCommand(KavachCommand.slower, 'Slower voice');
  }
  if (has(['faster', 'fast', 'tez', 'veganga'])) {
    return const ParsedCommand(KavachCommand.faster, 'Faster voice');
  }
  if (has([
    'bigger',
    'bada text',
    'bade akshar',
    'pedda aksharalu',
    'बड़ा',
    'font bada',
  ])) {
    return const ParsedCommand(KavachCommand.biggerText, 'Bigger text');
  }
  if (has(['smaller', 'chhota text', 'chinna aksharalu'])) {
    return const ParsedCommand(KavachCommand.smallerText, 'Smaller text');
  }
  if (has(['hindi', 'हिंदी'])) {
    return const ParsedCommand(KavachCommand.langHindi, 'Hindi language');
  }
  if (has(['telugu', 'తెలుగు'])) {
    return const ParsedCommand(KavachCommand.langTelugu, 'Telugu language');
  }
  if (has(['english', 'angrezi'])) {
    return const ParsedCommand(KavachCommand.langEnglish, 'English language');
  }
  if (has(['setting', 'settings', 'option'])) {
    return const ParsedCommand(KavachCommand.openSettings, 'Open Settings');
  }
  if (has(['history', 'purana', 'past'])) {
    return const ParsedCommand(KavachCommand.openHistory, 'Open History');
  }
  if (has(['family', 'parivar', 'kutumbam', 'alert', 'परिवार'])) {
    return const ParsedCommand(KavachCommand.openFamily, 'Open Family');
  }
  if (has(['medicine', 'dawai', 'mandu', 'reminder', 'दवाई'])) {
    return const ParsedCommand(KavachCommand.openMedicine, 'Open Medicine');
  }
  if (has(['easy read', 'padho', 'read', 'notice', 'पढ़ो'])) {
    return const ParsedCommand(KavachCommand.openEasyRead, 'Open Easy Read');
  }
  if (has(['scan', 'camera', 'photo', 'स्कैन'])) {
    return const ParsedCommand(KavachCommand.openScan, 'Open Scan');
  }
  if (has(['voice', 'bolo', 'bolna', 'speak', 'mic'])) {
    return const ParsedCommand(KavachCommand.openVoice, 'Open Voice');
  }
  if (has(['home', 'ghar', 'intiki', 'main page', 'घर'])) {
    return const ParsedCommand(KavachCommand.openHome, 'Go Home');
  }
  if (has(['back', 'peeche', 'wapas', 'venakki', 'पीछे'])) {
    return const ParsedCommand(KavachCommand.goBack, 'Go Back');
  }
  return const ParsedCommand(KavachCommand.unknown, 'Not understood');
}

/// Example commands shown on the Voice page (also spoken by Help).
const commandExamples = <String>[
  'Scan medicine',
  'QR scan karo',
  'Note kitna hai',
  'Board padho',
  'Dawai scan karo',
  'Scam check karo',
  'Family kholo',
  'History dikhao',
  'SOS, madad karo',
  'Call family',
  'Phir se bolo',
  'Dheere bolo',
  'Bada text karo',
  'Telugu mein bolo',
  'Settings kholo',
  'Ghar jao',
];
