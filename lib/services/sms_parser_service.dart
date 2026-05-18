import '../models/expense.dart';
import 'package:uuid/uuid.dart';

class SmsParserService {
  static Expense? parseNotification(String title, String text) {
    final lowerText = text.toLowerCase();
    
    // 1. Identify if it's a DEBIT transaction
    final debitKeywords = [
      'debited', 'debit', 'withdrawn', 'spent', 'wd', 'txn', 
      'sent', 'paid', 'transferred', 'payment', 'transfer'
    ];
    // Filter out credit/received/OTP messages to avoid false positives
    final ignoreKeywords = [
      'credited', 'received', 'refunded', 'added', 'otp', 
      'verification', 'code', 'requested', 'declined', 'failed'
    ];
    
    bool isDebit = debitKeywords.any((kw) => RegExp(r'\b' + kw + r'\b').hasMatch(lowerText));
    bool isIgnore = ignoreKeywords.any((kw) => RegExp(r'\b' + kw + r'\b').hasMatch(lowerText));
    
    if (!isDebit || isIgnore) return null;

    // 2. Extract Amount (Handles: Rs. 500, Rs.500, INR 500, ₹500, Sent Rs.380.00)
    final amountRegex = RegExp(r'(?:Rs\.?|INR|₹)\s*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false);
    final amountMatch = amountRegex.firstMatch(text);
    if (amountMatch == null) return null;

    // Clean comma from amount (e.g. 5,000 -> 5000)
    final String amountStr = amountMatch.group(1)!.replaceAll(',', '');
    final double? amount = double.tryParse(amountStr);
    if (amount == null) return null;

    // 3. Extract Mode (UPI, ATM, POS, NEFT, IMPS)
    String mode = 'Transaction';
    if (lowerText.contains('upi')) mode = 'UPI';
    else if (lowerText.contains('atm')) mode = 'ATM';
    else if (lowerText.contains('pos')) mode = 'POS';
    else if (lowerText.contains('neft')) mode = 'NEFT';
    else if (lowerText.contains('imps')) mode = 'IMPS';
    else if (lowerText.contains('netbanking')) mode = 'Netbanking';

    // 4. Extract Merchant/Recipient
    String merchant = '';
    
    // Pattern: "at [Merchant]"
    final atMatch = RegExp(r'at\s+([A-Za-z0-9\s@\.\-]+?)(?:\s+on|\s+via|\s+Acct|\s+Card|[\r\n]|$)', caseSensitive: false).firstMatch(text);
    // Pattern: "to [Recipient]" (Handles: "To MEATDOZERS \n On")
    final toMatch = RegExp(r'to\s+([A-Za-z0-9\s@\.\-]+?)(?:\s+on|\s+via|\s+Acct|\s+Ref|[\r\n]|$)', caseSensitive: false).firstMatch(text);
    // Pattern: "POS Merchant [Merchant]"
    final posMatch = RegExp(r'Merchant\s+([A-Za-z0-9\s@\.\-]+?)(?:\s+Card|\s+on|[\r\n]|$)', caseSensitive: false).firstMatch(text);
    // Pattern: "paid [Recipient]"
    final paidMatch = RegExp(r'paid\s+([A-Za-z0-9\s@\.\-]+?)(?:\s+on|\s+via|[\r\n]|$)', caseSensitive: false).firstMatch(text);

    if (posMatch != null) {
      merchant = posMatch.group(1)!.trim();
    } else if (toMatch != null) {
      merchant = toMatch.group(1)!.trim();
    } else if (atMatch != null) {
      merchant = atMatch.group(1)!.trim();
    } else if (paidMatch != null) {
      merchant = paidMatch.group(1)!.trim();
    }

    // Clean up merchant name
    if (merchant.isNotEmpty) {
      // Remove any trailing numbers or dates that might have leaked
      merchant = merchant.replaceAll(RegExp(r'\b\d{2}/\d{2}/\d{2,4}\b.*'), '').trim();
      // Take first 3-4 meaningful words
      merchant = merchant.split(RegExp(r'\s+')).take(4).join(' ');
    } else {
      merchant = mode;
    }

    return Expense(
      id: const Uuid().v4(),
      amount: amount,
      category: 'Uncategorized',
      note: merchant,
      date: DateTime.now(),
      paymentMethod: mode,
    );
  }
}
