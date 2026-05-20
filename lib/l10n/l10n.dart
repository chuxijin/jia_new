import 'package:flutter/widgets.dart';
import 'package:jia/l10n/gen/app_localizations.dart';

export 'package:jia/l10n/gen/app_localizations.dart';

/// Extension for easy access to AppLocalizations
extension AppLocalizationsX on BuildContext {
  /// Get the AppLocalizations instance
  AppLocalizations get l10n => AppLocalizations.of(this);
}
