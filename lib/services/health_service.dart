import 'package:flutter/foundation.dart';

import '../models/mock_data.dart' as data;
import '../models/mock_data.dart';

class HealthService extends ChangeNotifier {
  HealthService()
      : _appointments = List.of(data.appointments),
        _medications = List.of(data.medications),
        _symptoms = List.of(data.symptoms),
        _vitals = List.of(data.vitals);

  final List<Vital> _vitals;
  List<Appointment> _appointments;
  List<Medication> _medications;
  List<Symptom> _symptoms;

  Map<String, dynamic> get patientProfile => Map.of(data.patient);
  List<Doctor> get availableDoctors => List.unmodifiable(data.doctors);
  List<Vital> get vitals => List.unmodifiable(_vitals);
  List<Medication> get medications => List.unmodifiable(_medications);

  List<Appointment> get upcomingAppointments {
    final list = _appointments
        .where((a) => a.status == AppointmentStatus.upcoming)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  List<Appointment> get pastAppointments {
    final list = _appointments
        .where((a) => a.status != AppointmentStatus.upcoming)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  List<Medication> get dueMedications =>
      _medications.where((m) => !m.takenToday).toList();

  List<Medication> lowStockMedications([int threshold = 10]) =>
      _medications.where((m) => m.remaining <= threshold).toList();

  List<Symptom> recentSymptoms([int limitDays = 7]) {
    final cutoff = DateTime.now().subtract(Duration(days: limitDays));
    final list = _symptoms.where((s) => s.loggedAt.isAfter(cutoff)).toList()
      ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    return list;
  }

  Vital? getVital(String name) {
    final needle = name.trim().toLowerCase();
    for (final vital in _vitals) {
      if (vital.name.toLowerCase() == needle ||
          vital.name.toLowerCase().contains(needle) ||
          needle.contains(vital.name.toLowerCase())) {
        return vital;
      }
    }
    return null;
  }

  Appointment? getAppointmentById(String id) {
    try {
      return _appointments.firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }

  Medication? getMedicationById(String id) {
    try {
      return _medications.firstWhere((m) => m.id == id);
    } catch (_) {
      return null;
    }
  }

  Appointment bookAppointment({
    String? doctorId,
    required String doctorName,
    required String specialty,
    required String date,
    required String time,
    String? notes,
  }) {
    final doctor = _findDoctor(
      doctorId: doctorId,
      doctorName: doctorName,
      specialty: specialty,
    );
    final appointment = Appointment(
      id: 'a${DateTime.now().millisecondsSinceEpoch}',
      doctorName: doctor?.name ?? doctorName,
      specialty: doctor?.specialty ?? specialty,
      date: DateTime.tryParse(date) ?? doctor?.nextAvailable ?? DateTime.now(),
      time: time,
      location: 'Westside Medical Center',
      status: AppointmentStatus.upcoming,
      notes: notes?.trim().isEmpty == true ? null : notes,
      imageUrl: doctor?.imageUrl,
    );
    _appointments = [appointment, ..._appointments];
    notifyListeners();
    return appointment;
  }

  bool cancelAppointment(String id) {
    final idx = _appointments.indexWhere((a) => a.id == id);
    if (idx == -1) return false;
    _appointments[idx] = _appointments[idx].copyWith(
      status: AppointmentStatus.cancelled,
    );
    notifyListeners();
    return true;
  }

  Appointment? rescheduleAppointment(
    String id,
    String newDate,
    String newTime,
  ) {
    final idx = _appointments.indexWhere((a) => a.id == id);
    if (idx == -1) return null;
    _appointments[idx] = _appointments[idx].copyWith(
      date: DateTime.tryParse(newDate),
      time: newTime,
    );
    notifyListeners();
    return _appointments[idx];
  }

  bool markMedicationTaken(String id) {
    final idx = _medications.indexWhere((m) => m.id == id);
    if (idx == -1) return false;
    _medications[idx] = _medications[idx].copyWith(takenToday: true);
    notifyListeners();
    return true;
  }

  Symptom logSymptom(String description, int severity) {
    final symptom = Symptom(
      id: 's${DateTime.now().millisecondsSinceEpoch}',
      description: description,
      severity: severity.clamp(1, 5),
      loggedAt: DateTime.now(),
    );
    _symptoms = [symptom, ..._symptoms];
    notifyListeners();
    return symptom;
  }

  Map<String, dynamic> getHealthSummary() {
    final upcoming = upcomingAppointments;
    return {
      'next_appointment': upcoming.isEmpty ? null : upcoming.first.toJson(),
      'upcoming_count': upcoming.length,
      'medications_due_count': dueMedications.length,
      'low_stock_count': lowStockMedications().length,
      'symptoms_logged_today': recentSymptoms(1).length,
      'vitals': _vitals.map((v) => v.toJson()).toList(),
    };
  }

  Doctor? _findDoctor({
    String? doctorId,
    String? doctorName,
    String? specialty,
  }) {
    final normalizedName = doctorName?.toLowerCase().trim();
    final normalizedSpecialty = specialty?.toLowerCase().trim();
    for (final doctor in data.doctors) {
      if (doctor.id == doctorId ||
          doctor.name.toLowerCase() == normalizedName ||
          doctor.specialty.toLowerCase() == normalizedSpecialty) {
        return doctor;
      }
    }
    return null;
  }
}
