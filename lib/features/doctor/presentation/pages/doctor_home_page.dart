import 'package:flutter/material.dart';

import 'doctor_appointments_page.dart';
import 'doctor_profile_page.dart';
import 'doctor_slots_page.dart';

class DoctorHomePage extends StatefulWidget {
  const DoctorHomePage({super.key});

  @override
  State<DoctorHomePage> createState() => _DoctorHomePageState();
}

class _DoctorHomePageState extends State<DoctorHomePage> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = const [
      DoctorAppointmentsPage(),
      DoctorSlotsPage(),
      DoctorProfilePage(),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.event_note_rounded), label: 'Appointments'),
          NavigationDestination(icon: Icon(Icons.schedule_rounded), label: 'Slots'),
          NavigationDestination(icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}
