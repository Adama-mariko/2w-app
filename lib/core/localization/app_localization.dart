import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// L'app est en français uniquement. Sans ces textes système, tout champ de saisie
/// plante avec « No MaterialLocalizations found ».
const Locale appLocale = Locale('fr');

const List<Locale> appSupportedLocales = [Locale('fr')];

const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];
