import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../doctor/presentation/pages/doctor_home_page.dart';
import '../../../patient/presentation/pages/patient_home_page.dart';
import '../providers/auth_provider.dart';
import 'login_page.dart';
import 'splash_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.isLoading && auth.currentUser == null) {
      return const SplashPage();
    }

    final user = auth.currentUser;
    if (user == null) {
      return const LoginPage();
    }

    return user.isDoctor ? const DoctorHomePage() : const PatientHomePage();
  }
}
