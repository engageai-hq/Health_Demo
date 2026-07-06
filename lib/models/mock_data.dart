enum HealthStatus { normal, warning, critical }

enum AppointmentStatus { upcoming, completed, cancelled }

class Vital {
  const Vital({
    required this.id,
    required this.name,
    required this.value,
    required this.unit,
    required this.status,
    required this.recordedAt,
  });

  final String id;
  final String name;
  final String value;
  final String unit;
  final HealthStatus status;
  final DateTime recordedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'value': value,
        'unit': unit,
        'status': status.name,
        'recorded_at': recordedAt.toIso8601String(),
      };
}

class Appointment {
  const Appointment({
    required this.id,
    required this.doctorName,
    required this.specialty,
    required this.date,
    required this.time,
    required this.location,
    required this.status,
    this.notes,
    this.imageUrl,
  });

  final String id;
  final String doctorName;
  final String specialty;
  final DateTime date;
  final String time;
  final String location;
  final AppointmentStatus status;
  final String? notes;
  final String? imageUrl;

  Appointment copyWith({
    DateTime? date,
    String? time,
    AppointmentStatus? status,
  }) {
    return Appointment(
      id: id,
      doctorName: doctorName,
      specialty: specialty,
      date: date ?? this.date,
      time: time ?? this.time,
      location: location,
      status: status ?? this.status,
      notes: notes,
      imageUrl: imageUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'doctor_name': doctorName,
        'specialty': specialty,
        'date': date.toIso8601String().split('T').first,
        'time': time,
        'location': location,
        'status': status.name,
        if (notes != null) 'notes': notes,
      };
}

class Medication {
  const Medication({
    required this.id,
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.timeOfDay,
    required this.remaining,
    required this.totalPills,
    required this.prescribedBy,
    required this.condition,
    required this.takenToday,
  });

  final String id;
  final String name;
  final String dosage;
  final String frequency;
  final List<String> timeOfDay;
  final int remaining;
  final int totalPills;
  final String prescribedBy;
  final String condition;
  final bool takenToday;

  Medication copyWith({bool? takenToday}) {
    return Medication(
      id: id,
      name: name,
      dosage: dosage,
      frequency: frequency,
      timeOfDay: timeOfDay,
      remaining: remaining,
      totalPills: totalPills,
      prescribedBy: prescribedBy,
      condition: condition,
      takenToday: takenToday ?? this.takenToday,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'dosage': dosage,
        'frequency': frequency,
        'time_of_day': timeOfDay,
        'remaining': remaining,
        'total_pills': totalPills,
        'prescribed_by': prescribedBy,
        'condition': condition,
        'taken_today': takenToday,
      };
}

class Symptom {
  const Symptom({
    required this.id,
    required this.description,
    required this.severity,
    required this.loggedAt,
  });

  final String id;
  final String description;
  final int severity;
  final DateTime loggedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'description': description,
        'severity': severity,
        'logged_at': loggedAt.toIso8601String(),
      };
}

class Doctor {
  const Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.nextAvailable,
    required this.imageUrl,
  });

  final String id;
  final String name;
  final String specialty;
  final DateTime nextAvailable;
  final String imageUrl;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'specialty': specialty,
        'next_available': nextAvailable.toIso8601String().split('T').first,
      };
}

const patient = {
  'id': 'p001',
  'name': 'Alex Johnson',
  'age': 34,
  'blood_type': 'A+',
  'height': '5 ft 10 in',
  'weight': '172 lbs',
  'allergies': ['Penicillin', 'Sulfa drugs'],
  'primary_doctor': 'Dr. Sarah Chen',
  'member_since': 'Jan 2022',
};

final vitals = [
  Vital(
    id: 'v1',
    name: 'Heart Rate',
    value: '72',
    unit: 'bpm',
    status: HealthStatus.normal,
    recordedAt: DateTime(2026, 6, 25, 8, 30),
  ),
  Vital(
    id: 'v2',
    name: 'Blood Pressure',
    value: '118/76',
    unit: 'mmHg',
    status: HealthStatus.normal,
    recordedAt: DateTime(2026, 6, 25, 8, 30),
  ),
  Vital(
    id: 'v3',
    name: 'Blood Glucose',
    value: '105',
    unit: 'mg/dL',
    status: HealthStatus.normal,
    recordedAt: DateTime(2026, 6, 25, 7),
  ),
  Vital(
    id: 'v4',
    name: 'Temperature',
    value: '98.6',
    unit: 'F',
    status: HealthStatus.normal,
    recordedAt: DateTime(2026, 6, 25, 8, 30),
  ),
  Vital(
    id: 'v5',
    name: 'Oxygen Level',
    value: '98',
    unit: '%',
    status: HealthStatus.normal,
    recordedAt: DateTime(2026, 6, 25, 8, 30),
  ),
  Vital(
    id: 'v6',
    name: 'Weight',
    value: '172',
    unit: 'lbs',
    status: HealthStatus.normal,
    recordedAt: DateTime(2026, 6, 24, 9),
  ),
];

final doctors = [
  Doctor(
    id: 'd1',
    name: 'Dr. Sarah Chen',
    specialty: 'Primary Care',
    nextAvailable: DateTime(2026, 7, 2),
    imageUrl:
        'https://images.unsplash.com/photo-1559839734-2b71ea197ec2?auto=format&fit=crop&w=600&q=80',
  ),
  Doctor(
    id: 'd2',
    name: 'Dr. Mark Rivera',
    specialty: 'Cardiology',
    nextAvailable: DateTime(2026, 7, 6),
    imageUrl:
        'https://images.unsplash.com/photo-1622253692010-333f2da6031d?auto=format&fit=crop&w=600&q=80',
  ),
  Doctor(
    id: 'd3',
    name: 'Dr. Aisha Patel',
    specialty: 'Dermatology',
    nextAvailable: DateTime(2026, 7, 8),
    imageUrl:
        'https://images.unsplash.com/photo-1612349317150-e413f6a5b16d?auto=format&fit=crop&w=600&q=80',
  ),
  Doctor(
    id: 'd4',
    name: 'Dr. James Liu',
    specialty: 'Ophthalmology',
    nextAvailable: DateTime(2026, 7, 12),
    imageUrl:
        'https://images.unsplash.com/photo-1582750433449-648ed127bb54?auto=format&fit=crop&w=600&q=80',
  ),
];

final appointments = [
  Appointment(
    id: 'a1',
    doctorName: 'Dr. Sarah Chen',
    specialty: 'Primary Care',
    date: DateTime(2026, 7, 2),
    time: '10:30 AM',
    location: 'Westside Medical Center, Room 204',
    status: AppointmentStatus.upcoming,
    notes: 'Annual check-up. Bring insurance card.',
    imageUrl: doctors[0].imageUrl,
  ),
  Appointment(
    id: 'a2',
    doctorName: 'Dr. Mark Rivera',
    specialty: 'Cardiology',
    date: DateTime(2026, 7, 10),
    time: '2:00 PM',
    location: 'Heart & Vascular Institute, Suite 310',
    status: AppointmentStatus.upcoming,
    notes: 'Follow-up on last EKG results.',
    imageUrl: doctors[1].imageUrl,
  ),
  Appointment(
    id: 'a3',
    doctorName: 'Dr. Aisha Patel',
    specialty: 'Dermatology',
    date: DateTime(2026, 5, 10),
    time: '11:00 AM',
    location: 'Skin Health Clinic',
    status: AppointmentStatus.completed,
    notes: 'Mole check was all clear.',
    imageUrl: doctors[2].imageUrl,
  ),
];

final medications = [
  Medication(
    id: 'm1',
    name: 'Lisinopril',
    dosage: '10mg',
    frequency: 'Once daily',
    timeOfDay: ['Morning'],
    remaining: 18,
    totalPills: 30,
    prescribedBy: 'Dr. Sarah Chen',
    condition: 'Blood Pressure',
    takenToday: true,
  ),
  Medication(
    id: 'm2',
    name: 'Metformin',
    dosage: '500mg',
    frequency: 'Twice daily',
    timeOfDay: ['Morning', 'Evening'],
    remaining: 24,
    totalPills: 60,
    prescribedBy: 'Dr. Sarah Chen',
    condition: 'Blood Sugar',
    takenToday: false,
  ),
  Medication(
    id: 'm3',
    name: 'Atorvastatin',
    dosage: '20mg',
    frequency: 'Once daily',
    timeOfDay: ['Evening'],
    remaining: 7,
    totalPills: 30,
    prescribedBy: 'Dr. Mark Rivera',
    condition: 'Cholesterol',
    takenToday: false,
  ),
  Medication(
    id: 'm4',
    name: 'Vitamin D3',
    dosage: '2000 IU',
    frequency: 'Once daily',
    timeOfDay: ['Morning'],
    remaining: 45,
    totalPills: 90,
    prescribedBy: 'Dr. Sarah Chen',
    condition: 'Supplement',
    takenToday: true,
  ),
];

final symptoms = [
  Symptom(
    id: 's1',
    description: 'Mild headache, right side',
    severity: 2,
    loggedAt: DateTime(2026, 6, 25, 7, 45),
  ),
  Symptom(
    id: 's2',
    description: 'Slight fatigue after lunch',
    severity: 1,
    loggedAt: DateTime(2026, 6, 24, 14),
  ),
  Symptom(
    id: 's3',
    description: 'Shortness of breath during stairs',
    severity: 3,
    loggedAt: DateTime(2026, 6, 23, 18, 30),
  ),
];
