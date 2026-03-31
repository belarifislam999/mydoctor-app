import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/doctor_model.dart';
import '../../data/services/patient_service.dart';
import 'doctor_details_page.dart';
import 'slots_booking_page.dart';

class PatientDiscoverPage extends StatefulWidget {
  const PatientDiscoverPage({super.key});

  @override
  State<PatientDiscoverPage> createState() => _PatientDiscoverPageState();
}

class _PatientDiscoverPageState extends State<PatientDiscoverPage> {
  final _searchController = TextEditingController();
  final _specializations = AppConstants.specializations.take(8).toList();

  List<DoctorModel> _doctors = [];
  bool _isLoading = true;
  String? _error;
  String? _selectedWilaya;
  String? _selectedSpecialization;

  @override
  void initState() {
    super.initState();
    _loadDoctors();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDoctors() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final doctors = await context.read<PatientService>().getDoctors(
            search: _searchController.text.trim(),
            wilaya: _selectedWilaya,
            specialization: _selectedSpecialization,
          );
      if (!mounted) return;
      setState(() => _doctors = doctors);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final user = context.watch<AuthProvider>().currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const AppLogo(size: 34, showWordmark: false),
        actions: [
          IconButton(onPressed: _loadDoctors, icon: const Icon(Icons.refresh_rounded)),
          IconButton(
            onPressed: () => context.read<AuthProvider>().logout(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadDoctors,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.navBackground, Color(0xFF1E3A5F), AppColors.navBackground],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bonjour, ${user?.fullName.isNotEmpty == true ? user!.fullName : user?.username ?? 'Patient'}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t.tr('doctors'),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _searchController,
                    onSubmitted: (_) => _loadDoctors(),
                    decoration: InputDecoration(
                      hintText: t.tr('searchHint'),
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: IconButton(
                        onPressed: _loadDoctors,
                        icon: const Icon(Icons.arrow_forward_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedWilaya,
                          hint: const Text('Wilaya'),
                          items: AppConstants.wilayas
                              .map((wilaya) => DropdownMenuItem<String>(
                                    value: wilaya,
                                    child: Text(wilaya, overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            setState(() => _selectedWilaya = value);
                            _loadDoctors();
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedSpecialization,
                          hint: const Text('Specialite'),
                          items: AppConstants.specializations
                              .map((item) => DropdownMenuItem<String>(
                                    value: item,
                                    child: Text(item),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            setState(() => _selectedSpecialization = value);
                            _loadDoctors();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              t.tr('specialties'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _specializations
                  .map(
                    (item) => ChoiceChip(
                      selected: _selectedSpecialization == item,
                      label: Text(item),
                      onSelected: (_) {
                        setState(() {
                          _selectedSpecialization = _selectedSpecialization == item ? null : item;
                        });
                        _loadDoctors();
                      },
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 24),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.only(top: 50),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _ErrorCard(message: _error!, onRetry: _loadDoctors)
            else if (_doctors.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Center(
                  child: Text(
                    t.tr('emptyDoctors'),
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ),
              )
            else
              ..._doctors.map(
                (doctor) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _DoctorCard(doctor: doctor),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DoctorCard extends StatelessWidget {
  const _DoctorCard({required this.doctor});

  final DoctorModel doctor;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  child: const Icon(Icons.person_rounded, color: AppColors.primary, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doctor.fullName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        doctor.specialization,
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: (doctor.isAvailable ? AppColors.success : AppColors.danger).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(50),
                  ),
                  child: Text(
                    doctor.isAvailable ? t.tr('available') : t.tr('unavailable'),
                    style: TextStyle(
                      color: doctor.isAvailable ? AppColors.success : AppColors.danger,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, color: AppColors.textMuted, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${doctor.wilaya} ${doctor.commune}'.trim(),
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ),
                Text(
                  '${doctor.fee.toStringAsFixed(0)} DA',
                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
              ],
            ),
            if (doctor.bio.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                doctor.bio,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textMuted, height: 1.4),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DoctorDetailsPage(doctor: doctor),
                          ),
                        );
                      },
                      icon: const Icon(Icons.visibility_outlined),
                      label: const Text('Details'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SlotsBookingPage(doctor: doctor),
                          ),
                        );
                      },
                      icon: const Icon(Icons.calendar_month_rounded),
                      label: Text(t.tr('book')),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.wifi_off_rounded, size: 40, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: onRetry,
              child: Text(t.tr('retry')),
            ),
          ],
        ),
      ),
    );
  }
}
