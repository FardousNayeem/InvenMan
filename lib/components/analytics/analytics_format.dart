import 'package:intl/intl.dart';

final NumberFormat _number = NumberFormat.decimalPattern();

/// Whole taka with thousands separators, as the analytics screen shows money.
String analyticsMoney(double v) => 'Tk ${_number.format(v.round())}';

/// Shown in place of a money figure while sensitive values are hidden.
const String analyticsHidden = '•••••';
