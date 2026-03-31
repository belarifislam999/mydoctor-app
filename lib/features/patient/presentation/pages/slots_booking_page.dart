import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/doctor_model.dart';
import '../../data/models/time_slot_model.dart';
import '../../data/services/patient_service.dart';

class SlotsBookingPage extends StatefulWidget {
  const SlotsBookingPage({super.key, required this.doctor});

  final DoctorModel doctor;

  @override
  State<SlotsBookingPage> createState() => _SlotsBookingPageState();
}

class _SlotsBookingPageState extends State<SlotsBookingPage> {
  final _reasonController = TextEditingController();
  List<TimeSlotModel> _slots = [];
  int? _selectedSlotId;
  bool _isLoading = true;
  bool _isBooking = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSlots();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _loadSlots() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final slots = await context.read<PatientService>().getSlots(widget.doctor.id);
      if (!mounted) return;
      setState(() => _slots = slots);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _book() async {
    final auth = context.read<AuthProvider>().currentUser;
    if (auth == null || _selectedSlotId == null) return;

    setState(() => _isBooking = true);
    try {
      await context.read<PatientService>().bookAppointment(
            token: auth.token,
            doctorId: widget.doctor.id,
            slotId: _selectedSlotId!,
            reason: _reasonController.text.trim(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rendez-vous reserve avec succes.')),
      );
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) {
        setState(() => _isBooking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Prendre rendez-vous')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, Color(0xFF59A1FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Doctor selected',
                  style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.doctor.fullName,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white),
                ),
                const SizedBox(height: 10),
                Text(
                  widget.doctor.specialization,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Text(
                  '${widget.doctor.wilaya} ${widget.doctor.commune}'.trim(),
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else if (_error != null)
            Text(_error!, textAlign: TextAlign.center)
          else if (_slots.isEmpty)
            const Text('Aucun creneau disponible pour ce medecin.', textAlign: TextAlign.center)
          else ...[
            const Text(
              'Choisissez un creneau',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            ..._slots.map(
              (slot) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _selectedSlotId == slot.id ? AppColors.primary : AppColors.border,
                    width: _selectedSlotId == slot.id ? 1.5 : 1,
                  ),
                ),
                child: RadioListTile<int>(
                  value: slot.id,
                  groupValue: _selectedSlotId,
                  onChanged: (value) => setState(() => _selectedSlotId = value),
                  title: Text('${slot.date} - ${slot.startTime}'),
                  subtitle: Text(slot.endTime.isEmpty ? 'Disponible' : 'Fin: ${slot.endTime}'),
                  activeColor: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reasonController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Motif de consultation',
                hintText: 'Expliquez brievement les symptomes ou le besoin de consultation',
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _isBooking || _selectedSlotId == null ? null : _book,
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: _isBooking
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Confirmer le rendez-vous'),
            ),
          ],
        ],
      ),
    );
  }
}
