import 'package:flutter/widgets.dart';

import 'generated/app_localizations.dart';
import 'generated/app_localizations_en.dart';

/// Returns the active [AppLocalizations] from [context], falling back to English
/// when a widget is pumped in isolation without `localizationsDelegates`.
AppLocalizations l10nOf(BuildContext context) {
  return Localizations.of<AppLocalizations>(context, AppLocalizations) ?? AppLocalizationsEn();
}
