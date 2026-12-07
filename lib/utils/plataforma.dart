import 'package:flutter/foundation.dart';

/// Indica en qué plataforma se está ejecutando la app.
class Plataforma {
  Plataforma._();

  static bool get esWeb => kIsWeb;

  static bool get esWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
}