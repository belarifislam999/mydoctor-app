import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../patient/data/models/time_slot_model.dart';
import '../../data/services/doctor_service.dart';

class DoctorSlotsPage extends StatefulWidget {
  const DoctorSlotsPage({super.key});

  @override
  State<DoctorSlotsPage> createState() => _DoctorSlotsPageState();
}

class _DoctorSlotsPageState extends State<DoctorSlotsPage> {
  List<TimeSlotModel> _slots = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSlots();
  }

  Future<void> _loadSlots() async {
    final token = context.read<AuthProvider>().currentUser?.token;
    if (token == null || token.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await context.read<DoctorService>().getSlots(token);
      if (!mounted) return;
      setState(() => _slots = data);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _createSlot() async {
    final token = context.read<AuthProvider>().currentUser?.token;
    if (token == null || token.isEmpty) return;

    final dateController = TextEditingController();
    final startController = TextEditingController();
    final endController = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 18),
              TextField(controller: dateController, decoration: const InputDecoration(labelText: 'Date YYYY-MM-DD')),
              const SizedBox(height: 12),
              TextField(controller: startController, decoration: const InputDecoration(labelText: 'Heure debut HH:MM')),
              const SizedBox(height: 12),
              TextField(controller: endController, decoration: const InputDecoration(labelText: 'Heure fin HH:MM')),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  await context.read<DoctorService>().createSlot(
                        token: token,
                        date: dateController.text.trim(),
                        startTime: startController.text.trim(),
                        endTime: endController.text.trim(),
                      );
                  if (context.mounted) {
                    Navigator.pop(context);
                  }
                },
                child: const Text('Ajouter'),
              ),
            ],
          ),
        );
      },
    );

    dateController.dispose();
    startController.dispose();
    endController.dispose();
    _loadSlots();
  }

  @override
  Widget build(BuildContext context) {
    final free = _slots.where((slot) => !slot.isBooked).length;
    final booked = _slots.where((slot) => slot.isBooked).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Creneaux'),
        actions: [
          IconButton(onPressed: _loadSlots, icon: const Icon(Icons.refresh_rounded)),
          IconButton(onPressed: _createSlot, icon: const Icon(Icons.add_circle_outline_rounded)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F5AF5), Color(0xFF4C97FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Row(
              children: [
                Expanded(child: _SlotSummary(label: 'Free', value: '$free')),
                const SizedBox(width: 10),
                Expanded(child: _SlotSummary(label: 'Booked', value: '$booked')),
                const SizedBox(width: 10),
                Expanded(child: _SlotSummary(label: 'Total', value: '${_slots.length}')),
              ],
            ),
          ),
          const SizedBox(height: 22),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Center(child: Text(_error!, style: const TextStyle(color: AppColors.textMuted)))
          else if (_slots.isEmpty)
            const Center(child: Text('Aucun creneau cree.'))
          else
            ..._slots.map(
              (slot) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.schedule_rounded, color: AppColors.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(slot.date, style: const TextStyle(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          Text('${slot.startTime} / ${slot.endTime}', style: const TextStyle(color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: (slot.isBooked ? Colors.orange : AppColors.success).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        slot.isBooked ? 'Booked' : 'Free',
                        style: TextStyle(
                          color: slot.isBooked ? Colors.orange : AppColors.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SlotSummary extends StatelessWidget {
  const _SlotSummary({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
