from django.contrib.auth import authenticate
from django.db.models import Q
from django.utils import timezone
from rest_framework.authtoken.models import Token
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response

from accounts.models import User
from .models import Appointment, Prescription, Review, TimeSlot


def _find_user_by_identifier(identifier):
    identifier = (identifier or '').strip()
    if not identifier:
        return None
    return User.objects.filter(
        Q(username=identifier) |
        Q(email__iexact=identifier) |
        Q(phone_number=identifier)
    ).first()


def _ensure_doctor(user):
    if not getattr(user, 'is_doctor', lambda: False)():
        return Response({'error': 'Acces reserve au medecin.'}, status=403)
    return None


def _ensure_patient(user):
    if not getattr(user, 'is_patient', lambda: False)():
        return Response({'error': 'Acces reserve au patient.'}, status=403)
    return None


def _doctor_specialization(doctor):
    if hasattr(doctor, 'doctor_profile'):
        return doctor.doctor_profile.get_specialization_display()
    return ''


def _serialize_slot(slot):
    return {
        'id': slot.id,
        'date': str(slot.date),
        'time': str(slot.start_time),
        'start_time': str(slot.start_time),
        'end_time': str(slot.end_time),
        'is_booked': slot.is_booked,
    }


def _serialize_appointment(appointment):
    prescription = getattr(appointment, 'prescription', None)
    review = getattr(appointment, 'review', None)
    return {
        'id': appointment.id,
        'doctor_id': appointment.doctor_id,
        'doctor': appointment.doctor.get_full_name() or appointment.doctor.username,
        'doctor_name': appointment.doctor.get_full_name() or appointment.doctor.username,
        'patient_id': appointment.patient_id,
        'patient_name': appointment.patient.get_full_name() or appointment.patient.username,
        'specialization': _doctor_specialization(appointment.doctor),
        'date': str(appointment.time_slot.date) if appointment.time_slot else '',
        'time': str(appointment.time_slot.start_time) if appointment.time_slot else '',
        'status': appointment.status,
        'reason': appointment.reason,
        'doctor_notes': appointment.doctor_notes,
        'time_slot': _serialize_slot(appointment.time_slot) if appointment.time_slot else None,
        'prescription': _serialize_prescription(prescription) if prescription else None,
        'review': _serialize_review(review) if review else None,
    }


def _serialize_prescription(prescription):
    return {
        'id': prescription.id,
        'diagnosis': prescription.diagnosis,
        'medications': prescription.medications,
        'instructions': prescription.instructions,
        'follow_up_date': str(prescription.follow_up_date or ''),
        'created_at': prescription.created_at.isoformat(),
    }


def _serialize_review(review):
    return {
        'id': review.id,
        'rating': review.rating,
        'comment': review.comment,
        'created_at': review.created_at.isoformat(),
    }


@api_view(['POST'])
@permission_classes([AllowAny])
def api_login(request):
    identifier = (
        request.data.get('username')
        or request.data.get('email')
        or request.data.get('phone')
        or ''
    )
    password = request.data.get('password')
    user = _find_user_by_identifier(identifier)
    if user:
        user = authenticate(username=user.username, password=password)
    if user:
        token, _ = Token.objects.get_or_create(user=user)
        return Response({
            'token': token.key,
            'user_id': user.id,
            'username': user.username,
            'role': user.role,
            'full_name': user.get_full_name(),
            'email': user.email or '',
        })
    return Response({'error': 'Identifiants incorrects'}, status=400)


@api_view(['GET'])
@permission_classes([AllowAny])
def api_doctors(request):
    search = (request.GET.get('search') or '').strip()
    wilaya = (request.GET.get('wilaya') or '').strip()
    specialization = (request.GET.get('specialization') or '').strip()

    doctors = User.objects.filter(role='doctor').select_related('doctor_profile')
    if search:
        doctors = doctors.filter(
            Q(first_name__icontains=search) |
            Q(last_name__icontains=search) |
            Q(username__icontains=search) |
            Q(doctor_profile__commune__icontains=search)
        )
    if wilaya:
        doctors = doctors.filter(doctor_profile__wilaya=wilaya)
    if specialization:
        doctors = doctors.filter(doctor_profile__specialization=specialization)

    data = []
    for doctor in doctors:
        if not hasattr(doctor, 'doctor_profile'):
            continue
        profile = doctor.doctor_profile
        data.append({
            'id': doctor.id,
            'full_name': doctor.get_full_name() or doctor.username,
            'specialization': profile.get_specialization_display() or profile.specialization or '',
            'wilaya': profile.get_wilaya_display() or '',
            'commune': profile.commune or '',
            'bio': profile.bio or '',
            'fee': float(profile.consultation_fee or 0),
            'is_available': bool(profile.is_available),
            'phone': doctor.phone_number or '',
            'photo': request.build_absolute_uri(doctor.profile_picture.url) if getattr(doctor, 'profile_picture', None) else None,
        })
    return Response(data)


@api_view(['GET'])
@permission_classes([AllowAny])
def api_slots(request, doctor_id):
    slots = TimeSlot.objects.filter(
        doctor_id=doctor_id,
        is_booked=False,
        date__gte=timezone.now().date()
    ).order_by('date', 'start_time')
    return Response([_serialize_slot(slot) for slot in slots])


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def api_book_appointment(request):
    denied = _ensure_patient(request.user)
    if denied:
        return denied

    doctor_id = request.data.get('doctor_id')
    slot_id = request.data.get('slot_id')
    reason = request.data.get('reason', '')
    try:
        doctor = User.objects.get(id=doctor_id, role='doctor')
        slot = TimeSlot.objects.get(id=slot_id, doctor=doctor, is_booked=False)
    except Exception as error:
        return Response({'error': str(error)}, status=400)

    appointment = Appointment.objects.create(
        patient=request.user,
        doctor=doctor,
        time_slot=slot,
        reason=reason,
        status=Appointment.STATUS_PENDING,
    )
    slot.is_booked = True
    slot.save(update_fields=['is_booked'])
    return Response({'success': True, 'appointment': _serialize_appointment(appointment)}, status=201)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def api_my_appointments(request):
    appointments = Appointment.objects.filter(
        patient=request.user
    ).select_related('doctor__doctor_profile', 'patient', 'time_slot').order_by('-time_slot__date', '-time_slot__start_time')
    return Response([_serialize_appointment(appointment) for appointment in appointments])


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def api_doctor_appointments(request):
    denied = _ensure_doctor(request.user)
    if denied:
        return denied

    appointments = Appointment.objects.filter(
        doctor=request.user
    ).select_related('doctor__doctor_profile', 'patient', 'time_slot').order_by('-time_slot__date', '-time_slot__start_time')

    status_filter = (request.GET.get('status') or '').strip()
    if status_filter:
        appointments = appointments.filter(status=status_filter)

    return Response([_serialize_appointment(appointment) for appointment in appointments])


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def api_doctor_update_appointment(request, appointment_id):
    denied = _ensure_doctor(request.user)
    if denied:
        return denied

    try:
        appointment = Appointment.objects.select_related('time_slot', 'patient', 'doctor').get(
            id=appointment_id,
            doctor=request.user,
        )
    except Appointment.DoesNotExist:
        return Response({'error': 'Rendez-vous introuvable.'}, status=404)

    status_value = (request.data.get('status') or appointment.status).strip()
    notes = request.data.get('doctor_notes', appointment.doctor_notes)
    valid_statuses = {choice[0] for choice in Appointment.STATUS_CHOICES}
    if status_value not in valid_statuses:
        return Response({'error': 'Statut invalide.'}, status=400)

    appointment.status = status_value
    appointment.doctor_notes = notes
    appointment.save(update_fields=['status', 'doctor_notes', 'updated_at'])

    if status_value in [Appointment.STATUS_REJECTED, Appointment.STATUS_CANCELLED]:
        appointment.time_slot.is_booked = False
        appointment.time_slot.save(update_fields=['is_booked'])

    return Response({'success': True, 'appointment': _serialize_appointment(appointment)})


@api_view(['GET', 'POST'])
@permission_classes([IsAuthenticated])
def api_doctor_slots(request):
    denied = _ensure_doctor(request.user)
    if denied:
        return denied

    if request.method == 'GET':
        slots = TimeSlot.objects.filter(doctor=request.user).order_by('date', 'start_time')
        return Response([_serialize_slot(slot) for slot in slots])

    date = request.data.get('date')
    start_time = request.data.get('start_time')
    end_time = request.data.get('end_time')

    if not date or not start_time or not end_time:
        return Response({'error': 'date, start_time et end_time sont obligatoires.'}, status=400)

    slot, created = TimeSlot.objects.get_or_create(
        doctor=request.user,
        date=date,
        start_time=start_time,
        defaults={'end_time': end_time},
    )
    if not created:
        return Response({'error': 'Ce creneau existe deja.'}, status=400)
    return Response({'success': True, 'slot': _serialize_slot(slot)}, status=201)


@api_view(['DELETE'])
@permission_classes([IsAuthenticated])
def api_doctor_delete_slot(request, slot_id):
    denied = _ensure_doctor(request.user)
    if denied:
        return denied

    try:
        slot = TimeSlot.objects.get(id=slot_id, doctor=request.user)
    except TimeSlot.DoesNotExist:
        return Response({'error': 'Creneau introuvable.'}, status=404)

    if slot.is_booked:
        return Response({'error': 'Impossible de supprimer un creneau reserve.'}, status=400)

    slot.delete()
    return Response({'success': True})


@api_view(['GET', 'POST'])
@permission_classes([IsAuthenticated])
def api_doctor_prescription(request, appointment_id):
    denied = _ensure_doctor(request.user)
    if denied:
        return denied

    try:
        appointment = Appointment.objects.select_related('doctor', 'time_slot').get(
            id=appointment_id,
            doctor=request.user,
        )
    except Appointment.DoesNotExist:
        return Response({'error': 'Rendez-vous introuvable.'}, status=404)

    prescription = getattr(appointment, 'prescription', None)

    if request.method == 'GET':
        return Response(_serialize_prescription(prescription) if prescription else {})

    diagnosis = (request.data.get('diagnosis') or '').strip()
    if not diagnosis:
        return Response({'error': 'Le diagnostic est obligatoire.'}, status=400)

    if prescription is None:
        prescription = Prescription(appointment=appointment)

    prescription.diagnosis = diagnosis
    prescription.medications = request.data.get('medications', '')
    prescription.instructions = request.data.get('instructions', '')
    prescription.follow_up_date = request.data.get('follow_up_date') or None
    prescription.save()

    appointment.status = Appointment.STATUS_COMPLETED
    appointment.save(update_fields=['status', 'updated_at'])

    return Response({'success': True, 'prescription': _serialize_prescription(prescription)})


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def api_my_prescriptions(request):
    denied = _ensure_patient(request.user)
    if denied:
        return denied

    prescriptions = Prescription.objects.filter(
        appointment__patient=request.user
    ).select_related('appointment__doctor', 'appointment__time_slot').order_by('-created_at')

    data = []
    for prescription in prescriptions:
        row = _serialize_prescription(prescription)
        row['appointment'] = _serialize_appointment(prescription.appointment)
        data.append(row)
    return Response(data)


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def api_submit_review(request, appointment_id):
    denied = _ensure_patient(request.user)
    if denied:
        return denied

    try:
        appointment = Appointment.objects.get(id=appointment_id, patient=request.user)
    except Appointment.DoesNotExist:
        return Response({'error': 'Rendez-vous introuvable.'}, status=404)

    if appointment.status != Appointment.STATUS_COMPLETED:
        return Response({'error': 'Vous pouvez noter seulement un rendez-vous termine.'}, status=400)

    if hasattr(appointment, 'review'):
        return Response({'error': 'Un avis existe deja pour ce rendez-vous.'}, status=400)

    try:
        rating = int(request.data.get('rating'))
    except Exception:
        return Response({'error': 'La note est invalide.'}, status=400)

    if rating < 1 or rating > 5:
        return Response({'error': 'La note doit etre entre 1 et 5.'}, status=400)

    review = Review.objects.create(
        appointment=appointment,
        doctor=appointment.doctor,
        patient=request.user,
        rating=rating,
        comment=request.data.get('comment', ''),
    )
    return Response({'success': True, 'review': _serialize_review(review)}, status=201)


@api_view(['GET', 'PUT'])
@permission_classes([IsAuthenticated])
def api_profile(request):
    user = request.user

    if request.method == 'GET':
        data = {
            'username': user.username,
            'first_name': user.first_name or '',
            'last_name': user.last_name or '',
            'full_name': user.get_full_name() or user.username,
            'email': user.email or '',
            'phone_number': user.phone_number or '',
            'role': user.role,
        }
        if user.role == 'doctor' and hasattr(user, 'doctor_profile'):
            profile = user.doctor_profile
            data.update({
                'specialization': profile.specialization or '',
                'wilaya': profile.wilaya or '',
                'commune': profile.commune or '',
                'bio': profile.bio or '',
                'consultation_fee': float(profile.consultation_fee or 0),
                'is_available': bool(profile.is_available),
            })
        elif user.role == 'patient' and hasattr(user, 'patient_profile'):
            profile = user.patient_profile
            data.update({
                'wilaya': profile.wilaya or '',
                'blood_group': profile.blood_group or '',
                'allergies': profile.allergies or '',
            })
        return Response(data)

    payload = request.data
    email = (payload.get('email') or '').strip().lower()
    phone_number = (payload.get('phone_number') or '').strip()

    if email and User.objects.filter(email__iexact=email).exclude(pk=user.pk).exists():
        return Response({'error': 'Cet email est deja utilise.'}, status=400)
    if phone_number and User.objects.filter(phone_number=phone_number).exclude(pk=user.pk).exists():
        return Response({'error': 'Ce numero est deja utilise.'}, status=400)

    user.first_name = (payload.get('first_name') or '').strip()
    user.last_name = (payload.get('last_name') or '').strip()
    user.email = email
    user.phone_number = phone_number or None
    user.save(update_fields=['first_name', 'last_name', 'email', 'phone_number'])

    return Response({
        'success': True,
        'full_name': user.get_full_name() or user.username,
        'email': user.email or '',
        'phone_number': user.phone_number or '',
    })


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def api_change_password(request):
    current_password = request.data.get('current_password') or ''
    new_password = request.data.get('new_password') or ''

    if not request.user.check_password(current_password):
        return Response({'error': 'Mot de passe actuel incorrect.'}, status=400)
    if len(new_password) < 6:
        return Response({'error': 'Le nouveau mot de passe doit contenir au moins 6 caracteres.'}, status=400)

    request.user.set_password(new_password)
    request.user.save(update_fields=['password'])
    Token.objects.filter(user=request.user).delete()
    token = Token.objects.create(user=request.user)
    return Response({'success': True, 'token': token.key})
