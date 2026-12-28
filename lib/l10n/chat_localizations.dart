import 'package:flutter_localizations/flutter_localizations.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

// Flutter 3.50 generates material_ui delegates for the editor dependency.
// The chat shell still uses Flutter's MaterialApp and Cupertino widgets.
const chatLocalizationDelegates = [
  ...GlobalMaterialLocalizations.delegates,
  ...S.localizationsDelegates,
];
