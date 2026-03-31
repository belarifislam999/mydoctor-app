import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [
    Locale('fr'),
    Locale('ar'),
    Locale('en'),
  ];

  static const delegate = _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('fr'));
  }

  static const _strings = {
    'fr': {
      'appName': 'My Doctor',
      'welcome': 'Plateforme medicale connectee',
      'login': 'Connexion',
      'identifier': 'Email, nom utilisateur ou telephone',
      'password': 'Mot de passe',
      'retry': 'Reessayer',
      'searchHint': 'Rechercher un medecin...',
      'specialties': 'Specialites',
      'doctors': 'Medecins',
      'patientHome': 'Accueil patient',
      'doctorDashboard': 'Tableau medecin',
      'available': 'Disponible',
      'unavailable': 'Indisponible',
      'book': 'Prendre rendez-vous',
      'emptyDoctors': 'Aucun medecin ne correspond a votre recherche.',
      'invalidPassword': 'Le mot de passe doit contenir au moins 6 caracteres.',
    },
    'ar': {
      'appName': 'ماي دكتور',
      'welcome': 'منصة طبية متصلة',
      'login': 'تسجيل الدخول',
      'identifier': 'البريد أو اسم المستخدم أو الهاتف',
      'password': 'كلمة المرور',
      'retry': 'إعادة المحاولة',
      'searchHint': 'ابحث عن طبيب...',
      'specialties': 'التخصصات',
      'doctors': 'الأطباء',
      'patientHome': 'واجهة المريض',
      'doctorDashboard': 'واجهة الطبيب',
      'available': 'متاح',
      'unavailable': 'غير متاح',
      'book': 'حجز موعد',
      'emptyDoctors': 'لا يوجد أطباء مطابقون للبحث.',
      'invalidPassword': 'كلمة المرور يجب أن تكون 6 أحرف على الأقل.',
    },
    'en': {
      'appName': 'My Doctor',
      'welcome': 'Connected medical platform',
      'login': 'Login',
      'identifier': 'Email, username or phone',
      'password': 'Password',
      'retry': 'Retry',
      'searchHint': 'Search for a doctor...',
      'specialties': 'Specialties',
      'doctors': 'Doctors',
      'patientHome': 'Patient home',
      'doctorDashboard': 'Doctor dashboard',
      'available': 'Available',
      'unavailable': 'Unavailable',
      'book': 'Book now',
      'emptyDoctors': 'No doctors match your search.',
      'invalidPassword': 'Password must contain at least 6 characters.',
    },
  };

  String tr(String key) => _strings[locale.languageCode]?[key] ?? _strings['fr']![key] ?? key;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales.any(
        (item) => item.languageCode == locale.languageCode,
      );

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture(AppLocalizations(locale));
  }

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) => false;
}
