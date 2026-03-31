from django.urls import path
from . import views

urlpatterns = [
    # Auth
    path('login/', views.login_view, name='api-login'),

    # Doctors
    path('doctors/', views.doctors_list, name='api-doctors'),

    # Slots — ✅ URL corrigée
    path('slots/<int:doctor_id>/', views.slots_list, name='api-slots'),

    # Booking
    path('book/', views.book_appointment, name='api-book'),

    # Patient appointments
    path('appointments/', views.my_appointments, name='api-appointments'),

    # Doctor endpoints — ✅ nouveaux URLs
    path('doctor/appointments/', views.doctor_appointments, name='api-doctor-appointments'),
    path('doctor/appointments/<int:appointment_id>/accept/', views.accept_appointment, name='api-accept'),
    path('doctor/appointments/<int:appointment_id>/reject/', views.reject_appointment, name='api-reject'),

    # Profile
    path('profile/', views.profile_view, name='api-profile'),
]
