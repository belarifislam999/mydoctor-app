from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework import status
from django.contrib.auth import authenticate
from rest_framework.authtoken.models import Token
from .models import TimeSlot, Appointment
from django.contrib.auth.models import User


# ─────────────────────────────────────────
# POST /api/login/
# ─────────────────────────────────────────
@api_view(['POST'])
def login_view(request):
    username = request.data.get('username')
    password = request.data.get('password')

    user = authenticate(username=username, password=password)
    if not user:
        return Response({'detail': 'Identifiants incorrects'}, status=400)

    token, _ = Token.objects.get_or_create(user=user)

    # Déterminer le rôle
    is_doctor = hasattr(user, 'doctor_profile') or user.groups.filter(name='doctors').exists()
    role = 'doctor' if is_doctor else 'patient'

    return Response({
        'token': token.key,
        'role': role,
        'username': user.username,
        'user_id': user.id,
        'email': user.email,
    })


# ─────────────────────────────────────────
# GET /api/doctors/
# ─────────────────────────────────────────
@api_view(['GET'])
def doctors_list(request):
    from accounts.models import Doctor  # adapte selon ton app
    doctors = Doctor.objects.all()

    wilaya = request.GET.get('wilaya')
    specialization = request.GET.get('specialization')
    if wilaya:
        doctors = doctors.filter(wilaya__icontains=wilaya)
    if specialization:
        doctors = doctors.filter(specialization__icontains=specialization)

    data = []
    for d in doctors:
        data.append({
            'id': d.id,
            'full_name': d.full_name if hasattr(d, 'full_name') else str(d),
            'specialization': getattr(d, 'specialization', ''),
            'wilaya': getattr(d, 'wilaya', ''),
            'commune': getattr(d, 'commune', ''),
            'bio': getattr(d, 'bio', ''),
            'fee': float(getattr(d, 'fee', 0)),
            'is_available': getattr(d, 'is_available', True),
            'phone': getattr(d, 'phone', ''),
        })
    return Response(data)


# ─────────────────────────────────────────
# GET /api/slots/<doctor_id>/
# ─────────────────────────────────────────
@api_view(['GET'])
@permission_classes([IsAuthenticated])
def slots_list(request, doctor_id):
    # ✅ FIX: utilise is_booked (pas is_available)
    slots = TimeSlot.objects.filter(doctor_id=doctor_id).order_by('date', 'start_time')

    data = []
    for s in slots:
        data.append({
            'id': s.id,
            'date': str(s.date),
            'start_time': str(s.start_time),
            'end_time': str(s.end_time),
            'is_booked': s.is_booked,  # ✅ champ correct
        })
    return Response(data)


# ─────────────────────────────────────────
# POST /api/book/
# ─────────────────────────────────────────
@api_view(['POST'])
@permission_classes([IsAuthenticated])
def book_appointment(request):
    slot_id = request.data.get('slot_id')

    try:
        slot = TimeSlot.objects.get(id=slot_id)
    except TimeSlot.DoesNotExist:
        return Response({'detail': 'Créneau introuvable'}, status=404)

    if slot.is_booked:
        return Response({'detail': 'Créneau déjà réservé'}, status=400)

    # Créer le rendez-vous
    appointment = Appointment.objects.create(
        patient=request.user,
        doctor=slot.doctor,
        time_slot=slot,
        status='pending',
    )
    slot.is_booked = True
    slot.save()

    return Response({
        'id': appointment.id,
        'message': 'Rendez-vous créé avec succès',
        'status': 'pending',
    }, status=201)


# ─────────────────────────────────────────
# GET /api/appointments/   (patient)
# ─────────────────────────────────────────
@api_view(['GET'])
@permission_classes([IsAuthenticated])
def my_appointments(request):
    # ✅ FIX: utilise time_slot__date (pas date directement)
    appointments = Appointment.objects.filter(
        patient=request.user
    ).select_related('doctor', 'time_slot').order_by('-booked_at')

    data = []
    for a in appointments:
        slot = a.time_slot
        data.append({
            'id': a.id,
            'doctor_name': a.doctor.full_name if hasattr(a.doctor, 'full_name') else str(a.doctor),
            'specialization': getattr(a.doctor, 'specialization', ''),
            'date': str(slot.date) if slot else '',
            'time': str(slot.start_time) if slot else '',
            'status': a.status,
            'reason': getattr(a, 'reason', ''),
            'doctor_notes': getattr(a, 'doctor_notes', ''),
        })
    return Response(data)


# ─────────────────────────────────────────
# GET /api/doctor/appointments/   (médecin)
# ─────────────────────────────────────────
@api_view(['GET'])
@permission_classes([IsAuthenticated])
def doctor_appointments(request):
    from accounts.models import Doctor
    try:
        doctor = Doctor.objects.get(user=request.user)
    except Doctor.DoesNotExist:
        return Response({'detail': 'Profil médecin introuvable'}, status=404)

    appointments = Appointment.objects.filter(
        doctor=doctor
    ).select_related('patient', 'time_slot').order_by('-booked_at')

    data = []
    for a in appointments:
        slot = a.time_slot
        data.append({
            'id': a.id,
            'patient_name': a.patient.get_full_name() or a.patient.username,
            'patient_username': a.patient.username,
            'date': str(slot.date) if slot else '',
            'time': str(slot.start_time) if slot else '',
            'status': a.status,
            'reason': getattr(a, 'reason', ''),
        })
    return Response(data)


# ─────────────────────────────────────────
# POST /api/doctor/appointments/<id>/accept/
# POST /api/doctor/appointments/<id>/reject/
# ─────────────────────────────────────────
@api_view(['POST'])
@permission_classes([IsAuthenticated])
def accept_appointment(request, appointment_id):
    try:
        appt = Appointment.objects.get(id=appointment_id)
    except Appointment.DoesNotExist:
        return Response({'detail': 'Introuvable'}, status=404)

    appt.status = 'confirmed'
    appt.save()
    return Response({'message': 'Rendez-vous confirmé', 'status': 'confirmed'})


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def reject_appointment(request, appointment_id):
    try:
        appt = Appointment.objects.get(id=appointment_id)
    except Appointment.DoesNotExist:
        return Response({'detail': 'Introuvable'}, status=404)

    appt.status = 'cancelled'
    # Libérer le créneau
    if appt.time_slot:
        appt.time_slot.is_booked = False
        appt.time_slot.save()
    appt.save()
    return Response({'message': 'Rendez-vous annulé', 'status': 'cancelled'})


# ─────────────────────────────────────────
# GET /api/profile/
# ─────────────────────────────────────────
@api_view(['GET'])
@permission_classes([IsAuthenticated])
def profile_view(request):
    user = request.user
    is_doctor = hasattr(user, 'doctor_profile') or user.groups.filter(name='doctors').exists()

    profile_data = {
        'id': user.id,
        'username': user.username,
        'email': user.email,
        'first_name': user.first_name,
        'last_name': user.last_name,
        'role': 'doctor' if is_doctor else 'patient',
    }

    if is_doctor:
        try:
            from accounts.models import Doctor
            d = Doctor.objects.get(user=user)
            profile_data.update({
                'full_name': getattr(d, 'full_name', ''),
                'specialization': getattr(d, 'specialization', ''),
                'wilaya': getattr(d, 'wilaya', ''),
                'commune': getattr(d, 'commune', ''),
                'fee': float(getattr(d, 'fee', 0)),
                'is_available': getattr(d, 'is_available', True),
                'phone': getattr(d, 'phone', ''),
                'bio': getattr(d, 'bio', ''),
            })
        except Exception:
            pass

    return Response(profile_data)
