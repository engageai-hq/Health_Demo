import 'package:engageai_sdk/engageai_sdk.dart';

import 'health_service.dart';

class EngageAISetup {
  static EngageAI create({
    required String serverUrl,
    required HealthService healthService,
    String? apiKey,
  }) {
    final engageAI = EngageAI(
      config: EngageAIConfig(
        serverUrl: serverUrl,
        appId: 'health_care_demo',
        appName: 'CareFlow',
        apiKey: apiKey,
        domain: 'health',
        description:
            'A patient health companion for tracking vitals, appointments, medications, symptoms, and profile details. '
            'The app can help patients review care tasks and manage scheduling. It is a demo and does not provide medical diagnosis.',
        debug: true,
      ),
    );

    engageAI.setUserContext(EngageUserContext(
      userId: healthService.patientProfile['id'] as String,
      displayName: healthService.patientProfile['name'] as String,
      data: {
        'blood_type': healthService.patientProfile['blood_type'],
        'allergies': healthService.patientProfile['allergies'],
        'primary_doctor': healthService.patientProfile['primary_doctor'],
        'safety_note':
            'For urgent or severe symptoms, advise the user to contact emergency services or a clinician.',
      },
    ));

    engageAI.registerFunctions([
      AppFunction(
        name: 'get_vitals',
        description: 'Retrieve all current vital signs for the patient.',
        parameters: {'type': 'object', 'properties': {}},
        examples: ['show my vitals', 'what are my vital signs'],
        handler: (_) async => healthService.vitals.map((v) => v.toJson()).toList(),
      ),
      AppFunction(
        name: 'get_vital',
        description: 'Look up a specific vital sign by name.',
        parameters: {
          'type': 'object',
          'required': ['name'],
          'properties': {
            'name': {
              'type': 'string',
              'description':
                  'Name of the vital sign, such as blood pressure, heart rate, temperature, oxygen, glucose, or weight.',
            },
          },
        },
        examples: ['what is my blood pressure', 'show me my heart rate'],
        handler: (params) async =>
            healthService.getVital(params['name'] as String)?.toJson(),
      ),
      AppFunction(
        name: 'get_upcoming_appointments',
        description: 'Show all scheduled upcoming appointments.',
        parameters: {'type': 'object', 'properties': {}},
        examples: ['what appointments do I have coming up'],
        handler: (_) async =>
            healthService.upcomingAppointments.map((a) => a.toJson()).toList(),
      ),
      AppFunction(
        name: 'get_past_appointments',
        description: 'Show completed or cancelled past appointments.',
        parameters: {'type': 'object', 'properties': {}},
        examples: ['show my past appointments'],
        handler: (_) async =>
            healthService.pastAppointments.map((a) => a.toJson()).toList(),
      ),
      AppFunction(
        name: 'get_available_doctors',
        description:
            'List available doctors and specialties for booking appointments.',
        parameters: {'type': 'object', 'properties': {}},
        examples: ['which doctors are available', 'find a cardiologist'],
        handler: (_) async =>
            healthService.availableDoctors.map((d) => d.toJson()).toList(),
      ),
      AppFunction(
        name: 'book_appointment',
        description:
            'Schedule a new appointment with a doctor. Confirm with the user before booking.',
        parameters: {
          'type': 'object',
          'required': ['doctorName', 'specialty', 'date', 'time'],
          'properties': {
            'doctorId': {'type': 'string', 'description': 'Optional doctor ID.'},
            'doctorName': {'type': 'string', 'description': 'Doctor full name.'},
            'specialty': {'type': 'string', 'description': 'Medical specialty.'},
            'date': {'type': 'string', 'description': 'Date in YYYY-MM-DD format.'},
            'time': {'type': 'string', 'description': 'Human-readable appointment time.'},
            'notes': {'type': 'string', 'description': 'Optional visit reason or notes.'},
          },
        },
        requiresConfirmation: true,
        sideEffects: ['creates_record'],
        examples: ['book a cardiology appointment for next Tuesday at 10'],
        handler: (params) async => healthService.bookAppointment(
          doctorId: params['doctorId'] as String?,
          doctorName: params['doctorName'] as String,
          specialty: params['specialty'] as String,
          date: params['date'] as String,
          time: params['time'] as String,
          notes: params['notes'] as String?,
        ).toJson(),
      ),
      AppFunction(
        name: 'cancel_appointment',
        description: 'Cancel an existing appointment by appointment ID.',
        parameters: {
          'type': 'object',
          'required': ['id'],
          'properties': {
            'id': {'type': 'string', 'description': 'Appointment ID.'},
          },
        },
        requiresConfirmation: true,
        sideEffects: ['modifies_data'],
        handler: (params) async =>
            healthService.cancelAppointment(params['id'] as String),
      ),
      AppFunction(
        name: 'reschedule_appointment',
        description: 'Change the date and time of an existing appointment.',
        parameters: {
          'type': 'object',
          'required': ['id', 'newDate', 'newTime'],
          'properties': {
            'id': {'type': 'string', 'description': 'Appointment ID.'},
            'newDate': {'type': 'string', 'description': 'New date in YYYY-MM-DD format.'},
            'newTime': {'type': 'string', 'description': 'New appointment time.'},
          },
        },
        requiresConfirmation: true,
        sideEffects: ['modifies_data'],
        examples: ['move my doctor visit to next Friday at 9am'],
        handler: (params) async => healthService.rescheduleAppointment(
          params['id'] as String,
          params['newDate'] as String,
          params['newTime'] as String,
        )?.toJson(),
      ),
      AppFunction(
        name: 'get_medications',
        description: 'Show all current medications.',
        parameters: {'type': 'object', 'properties': {}},
        examples: ['list my medications'],
        handler: (_) async =>
            healthService.medications.map((m) => m.toJson()).toList(),
      ),
      AppFunction(
        name: 'mark_medication_taken',
        description: 'Mark a medication as taken today.',
        parameters: {
          'type': 'object',
          'required': ['id'],
          'properties': {
            'id': {'type': 'string', 'description': 'Medication ID.'},
          },
        },
        sideEffects: ['modifies_data'],
        examples: ['mark metformin as taken'],
        handler: (params) async =>
            healthService.markMedicationTaken(params['id'] as String),
      ),
      AppFunction(
        name: 'get_medications_due_today',
        description: 'Show medications not yet taken today.',
        parameters: {'type': 'object', 'properties': {}},
        examples: ['what meds do I still need to take today'],
        handler: (_) async =>
            healthService.dueMedications.map((m) => m.toJson()).toList(),
      ),
      AppFunction(
        name: 'get_low_stock_medications',
        description: 'Show medications running low on supply.',
        parameters: {
          'type': 'object',
          'properties': {
            'threshold': {
              'type': 'number',
              'description': 'Minimum remaining pill count threshold.',
              'default': 10,
            },
          },
        },
        examples: ['which medications need refills'],
        handler: (params) async => healthService
            .lowStockMedications((params['threshold'] as num?)?.toInt() ?? 10)
            .map((m) => m.toJson())
            .toList(),
      ),
      AppFunction(
        name: 'get_recent_symptoms',
        description: 'Show symptoms logged in the last several days.',
        parameters: {
          'type': 'object',
          'properties': {
            'limitDays': {
              'type': 'number',
              'description': 'Number of past days to include.',
              'default': 7,
            },
          },
        },
        examples: ['what symptoms have I logged recently'],
        handler: (params) async => healthService
            .recentSymptoms((params['limitDays'] as num?)?.toInt() ?? 7)
            .map((s) => s.toJson())
            .toList(),
      ),
      AppFunction(
        name: 'log_symptom',
        description:
            'Record a symptom with a severity level from 1 mild to 5 severe.',
        parameters: {
          'type': 'object',
          'required': ['description', 'severity'],
          'properties': {
            'description': {'type': 'string', 'description': 'Symptom description.'},
            'severity': {'type': 'number', 'description': 'Severity from 1 to 5.'},
          },
        },
        examples: ['log a headache severity 3'],
        sideEffects: ['creates_record'],
        handler: (params) async => healthService.logSymptom(
          params['description'] as String,
          (params['severity'] as num).toInt(),
        ).toJson(),
      ),
      AppFunction(
        name: 'get_patient_profile',
        description: 'Retrieve patient demographic and profile information.',
        parameters: {'type': 'object', 'properties': {}},
        examples: ['show my patient profile'],
        handler: (_) async => healthService.patientProfile,
      ),
      AppFunction(
        name: 'get_health_summary',
        description: 'Get a concise overview of health status and pending tasks.',
        parameters: {'type': 'object', 'properties': {}},
        examples: ['give me a health overview', 'what do I need to do today'],
        handler: (_) async => healthService.getHealthSummary(),
      ),
    ]);

    return engageAI;
  }
}
