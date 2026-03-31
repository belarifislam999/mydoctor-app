from django.contrib import admin
from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static
from django.views.i18n import set_language

from appointments import views as appt_views
from accounts.statistics import statistics_view
from appointments.api import (
    api_book_appointment,
    api_change_password,
    api_doctor_appointments,
    api_doctor_delete_slot,
    api_doctor_prescription,
    api_doctor_slots,
    api_doctor_update_appointment,
    api_doctors,
    api_login,
    api_my_appointments,
    api_my_prescriptions,
    api_profile,
    api_slots,
    api_submit_review,
)

admin.site.site_header = "My Doctor"
admin.site.site_title = "My Doctor"
admin.site.index_title = "Administration"

urlpatterns = [
    path('statistiques/', statistics_view, name='statistics'),
    path('admin/', admin.site.urls),
    path('i18n/setlang/', set_language, name='set_language'),
    path('', appt_views.home, name='home'),
    path('tableau-de-bord/', appt_views.dashboard, name='dashboard'),
    path('', include('accounts.urls')),
    path('', include('appointments.urls')),
    path('api/login/', api_login, name='api_login'),
    path('api/doctors/', api_doctors, name='api_doctors'),
    path('api/appointments/', api_my_appointments, name='api_appointments'),
    path('api/book/', api_book_appointment, name='api_book'),
    path('api/slots/<int:doctor_id>/', api_slots, name='api_slots'),
    path('api/profile/', api_profile, name='api_profile'),
    path('api/change-password/', api_change_password, name='api_change_password'),
    path('api/prescriptions/', api_my_prescriptions, name='api_my_prescriptions'),
    path('api/appointments/<int:appointment_id>/review/', api_submit_review, name='api_submit_review'),
    path('api/doctor/appointments/', api_doctor_appointments, name='api_doctor_appointments'),
    path('api/doctor/appointments/<int:appointment_id>/status/', api_doctor_update_appointment, name='api_doctor_update_appointment'),
    path('api/doctor/appointments/<int:appointment_id>/prescription/', api_doctor_prescription, name='api_doctor_prescription'),
    path('api/doctor/slots/', api_doctor_slots, name='api_doctor_slots'),
    path('api/doctor/slots/<int:slot_id>/', api_doctor_delete_slot, name='api_doctor_delete_slot'),
] + static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
