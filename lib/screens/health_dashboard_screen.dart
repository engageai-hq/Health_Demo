import 'package:engageai_sdk/engageai_sdk.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/mock_data.dart';
import '../services/health_service.dart';
import '../theme/health_theme.dart';

class HealthDashboardScreen extends StatefulWidget {
  const HealthDashboardScreen({
    super.key,
    required this.healthService,
    required this.engageAI,
    required this.voiceService,
    required this.streamingService,
    required this.engageReady,
    this.engageError,
  });

  final HealthService healthService;
  final EngageAI engageAI;
  final EngageVoiceService voiceService;
  final EngageStreamingService streamingService;
  final bool engageReady;
  final String? engageError;

  @override
  State<HealthDashboardScreen> createState() => _HealthDashboardScreenState();
}

class _HealthDashboardScreenState extends State<HealthDashboardScreen> {
  int _tab = 0;
  late bool _engageReady;
  String? _engageError;
  bool _isRetryingEngage = false;

  static const _tabs = [
    _TabSpec('Home', 'My Health', Icons.home_rounded),
    _TabSpec('Schedule', 'Appointments', Icons.calendar_month_rounded),
    _TabSpec('Meds', 'Medications', Icons.medication_rounded),
    _TabSpec('Profile', 'Profile', Icons.person_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _engageReady = widget.engageReady;
    _engageError = widget.engageError;
  }

  Future<void> _retryEngageAI() async {
    if (_isRetryingEngage || widget.engageAI.isInitialized) {
      setState(() {
        _engageReady = true;
        _engageError = null;
      });
      return;
    }

    setState(() {
      _isRetryingEngage = true;
      _engageError = null;
    });

    try {
      await widget.engageAI.initialize();
      if (!mounted) return;
      setState(() => _engageReady = true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _engageError = e.toString());
    } finally {
      if (mounted) setState(() => _isRetryingEngage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.healthService,
      builder: (context, _) {
        final title = _tabs[_tab].title;
        final screens = [
          _HomeTab(service: widget.healthService),
          _AppointmentsTab(service: widget.healthService),
          _MedicationsTab(service: widget.healthService),
          _ProfileTab(service: widget.healthService),
        ];

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 18,
            centerTitle: false,
            backgroundColor: HealthTheme.surface,
            surfaceTintColor: Colors.transparent,
            title: Text(
              title,
              style: const TextStyle(
                color: HealthTheme.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Notifications',
                onPressed: () {},
                icon: const Icon(Icons.notifications_none_rounded),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Stack(
            children: [
              Positioned.fill(child: screens[_tab]),
              Positioned(
                right: 16,
                bottom: 90,
                child: _engageReady
                    ? EngageCharacterFab(
                        engageAI: widget.engageAI,
                        voiceService: widget.voiceService,
                        streamingService: widget.streamingService,
                        voiceChatTitle: 'CareFlow AI',
                        voiceChatWelcomeMessage:
                            'Hi Alex. I can help review vitals, appointments, medications, or log symptoms.',
                        primaryColor: HealthTheme.primary,
                        size: 76,
                        characterUrl: widget.engageAI.characterUrl,
                        apiKey: widget.engageAI.config.apiKey,
                      )
                    : _OfflineAssistant(
                        error: _engageError,
                        isRetrying: _isRetryingEngage,
                        onRetry: _retryEngageAI,
                      ),
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            height: 70,
            backgroundColor: HealthTheme.surface,
            indicatorColor: HealthTheme.mint,
            onDestinationSelected: (index) => setState(() => _tab = index),
            destinations: [
              for (final tab in _tabs)
                NavigationDestination(
                  icon: Icon(tab.icon),
                  selectedIcon: Icon(tab.icon, color: HealthTheme.primaryDark),
                  label: tab.label,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab({required this.service});

  final HealthService service;

  @override
  Widget build(BuildContext context) {
    final patient = service.patientProfile;
    final next = service.upcomingAppointments.firstOrNull;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
      children: [
        _HeroPanel(patientName: patient['name'] as String),
        const SizedBox(height: 14),
        if (service.dueMedications.isNotEmpty)
          _AlertBanner(
            icon: Icons.medication_liquid_rounded,
            color: HealthTheme.amber,
            text:
                '${service.dueMedications.length} medication${service.dueMedications.length == 1 ? '' : 's'} not yet taken today',
          ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                icon: Icons.calendar_today_rounded,
                label: 'Upcoming',
                value: '${service.upcomingAppointments.length}',
                sub: 'visits',
                color: HealthTheme.blue,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                icon: Icons.medication_rounded,
                label: 'Due',
                value: '${service.dueMedications.length}',
                sub: 'meds today',
                color: HealthTheme.amber,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                icon: Icons.inventory_2_rounded,
                label: 'Refills',
                value: '${service.lowStockMedications().length}',
                sub: 'needed',
                color: HealthTheme.danger,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (next != null) ...[
          _SectionHeader(
            title: 'Next appointment',
            action: IconButton(
              tooltip: 'Book appointment',
              onPressed: () => _showBookSheet(context, service),
              icon: const Icon(Icons.add_circle_outline_rounded),
            ),
          ),
          _AppointmentCard(appointment: next, service: service, compact: true),
          const SizedBox(height: 18),
        ],
        _SectionHeader(
          title: "Today's vitals",
          action: IconButton(
            tooltip: 'Log symptom',
            onPressed: () => _showSymptomSheet(context, service),
            icon: const Icon(Icons.add_rounded),
          ),
        ),
        GridView.builder(
          itemCount: service.vitals.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.24,
          ),
          itemBuilder: (_, index) => _VitalCard(vital: service.vitals[index]),
        ),
      ],
    );
  }
}

class _AppointmentsTab extends StatefulWidget {
  const _AppointmentsTab({required this.service});

  final HealthService service;

  @override
  State<_AppointmentsTab> createState() => _AppointmentsTabState();
}

class _AppointmentsTabState extends State<_AppointmentsTab> {
  var _showUpcoming = true;

  @override
  Widget build(BuildContext context) {
    final appointments = _showUpcoming
        ? widget.service.upcomingAppointments
        : widget.service.pastAppointments;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: true,
                label: Text('Upcoming (${widget.service.upcomingAppointments.length})'),
                icon: const Icon(Icons.event_available_rounded),
              ),
              ButtonSegment(
                value: false,
                label: Text('Past (${widget.service.pastAppointments.length})'),
                icon: const Icon(Icons.history_rounded),
              ),
            ],
            selected: {_showUpcoming},
            onSelectionChanged: (selected) =>
                setState(() => _showUpcoming = selected.first),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
            children: [
              _PhotoBand(
                imageUrl: HealthTheme.careImage,
                title: 'Care team schedule',
                subtitle: 'Coordinate visits, follow-ups, and specialist care.',
                icon: Icons.local_hospital_rounded,
              ),
              const SizedBox(height: 14),
              for (final appointment in appointments)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _AppointmentCard(
                    appointment: appointment,
                    service: widget.service,
                    compact: false,
                  ),
                ),
              if (appointments.isEmpty)
                const _EmptyState(
                  icon: Icons.event_busy_rounded,
                  text: 'No appointments in this view.',
                ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: FilledButton.icon(
              onPressed: () => _showBookSheet(context, widget.service),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Book appointment'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                backgroundColor: HealthTheme.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MedicationsTab extends StatelessWidget {
  const _MedicationsTab({required this.service});

  final HealthService service;

  @override
  Widget build(BuildContext context) {
    final dueCount = service.dueMedications.length;
    final allTaken = dueCount == 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
      children: [
        _PhotoBand(
          imageUrl: HealthTheme.medicationImage,
          title: allTaken ? 'Medication plan complete' : '$dueCount remaining today',
          subtitle: allTaken
              ? 'All recorded doses are marked as taken.'
              : 'Stay on track with doses and refill timing.',
          icon: allTaken ? Icons.check_circle_rounded : Icons.medication_rounded,
        ),
        const SizedBox(height: 14),
        if (service.lowStockMedications().isNotEmpty)
          _AlertBanner(
            icon: Icons.warning_amber_rounded,
            color: HealthTheme.danger,
            text:
                '${service.lowStockMedications().map((m) => m.name).join(', ')} refill soon',
          ),
        const SizedBox(height: 14),
        for (final medication in service.medications)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _MedicationCard(
              medication: medication,
              onMarkTaken: () => service.markMedicationTaken(medication.id),
            ),
          ),
      ],
    );
  }
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({required this.service});

  final HealthService service;

  @override
  Widget build(BuildContext context) {
    final patient = service.patientProfile;
    final allergies = (patient['allergies'] as List).cast<String>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              SizedBox(
                height: 150,
                width: double.infinity,
                child: Image.network(HealthTheme.profileImage, fit: BoxFit.cover),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      patient['name'] as String,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: HealthTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Age ${patient['age']} • ${patient['blood_type']} • Member since ${patient['member_since']}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: HealthTheme.muted),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: _ProfileFact('Height', patient['height'] as String)),
                        Expanded(child: _ProfileFact('Weight', patient['weight'] as String)),
                        Expanded(child: _ProfileFact('Blood', patient['blood_type'] as String)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _InfoCard(
          title: 'Primary care',
          icon: Icons.medical_services_rounded,
          child: _DoctorRow(
            name: patient['primary_doctor'] as String,
            specialty: 'Primary Care',
            imageUrl: service.availableDoctors.first.imageUrl,
            trailing: IconButton(
              tooltip: 'Call doctor',
              onPressed: () {},
              icon: const Icon(Icons.call_rounded),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _InfoCard(
          title: 'Allergies',
          icon: Icons.warning_rounded,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final allergy in allergies)
                Chip(
                  avatar: const Icon(Icons.error_outline_rounded, size: 18),
                  label: Text(allergy),
                  backgroundColor: const Color(0xFFFFF1F2),
                  side: const BorderSide(color: Color(0xFFFFCDD2)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _InfoCard(
          title: 'Recent symptoms',
          icon: Icons.monitor_heart_rounded,
          child: Column(
            children: [
              for (final symptom in service.recentSymptoms())
                _SymptomRow(symptom: symptom),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({required this.patientName});

  final String patientName;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 220,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(HealthTheme.heroImage, fit: BoxFit.cover),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withOpacity(0.58),
                    Colors.black.withOpacity(0.12),
                  ],
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white.withOpacity(0.22)),
                    ),
                    child: const Text(
                      'Personal care companion',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Good morning, $patientName',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      height: 1.06,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Vitals are stable. You still have care tasks pending today.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      height: 1.4,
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

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final String sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _IconFrame(icon: icon, color: color),
            const SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w900,
                fontSize: 25,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: HealthTheme.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: HealthTheme.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _VitalCard extends StatelessWidget {
  const _VitalCard({required this.vital});

  final Vital vital;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(vital.status);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _IconFrame(icon: _vitalIcon(vital.name), color: color, compact: true),
                const Spacer(),
                _StatusPill(text: vital.status.name, color: color),
              ],
            ),
            const Spacer(),
            Text(
              vital.value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: HealthTheme.ink,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              '${vital.name} • ${vital.unit}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: HealthTheme.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({
    required this.appointment,
    required this.service,
    required this.compact,
  });

  final Appointment appointment;
  final HealthService service;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final statusColor = appointment.status == AppointmentStatus.upcoming
        ? HealthTheme.blue
        : appointment.status == AppointmentStatus.completed
            ? HealthTheme.success
            : HealthTheme.danger;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AvatarImage(
              imageUrl: appointment.imageUrl ?? HealthTheme.profileImage,
              size: compact ? 58 : 70,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          appointment.doctorName,
                          style: const TextStyle(
                            color: HealthTheme.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      _StatusPill(text: appointment.status.name, color: statusColor),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    appointment.specialty,
                    style: const TextStyle(color: HealthTheme.muted),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _TinyMeta(
                        icon: Icons.event_rounded,
                        text: DateFormat('MMM d, y').format(appointment.date),
                      ),
                      _TinyMeta(icon: Icons.schedule_rounded, text: appointment.time),
                      if (!compact)
                        _TinyMeta(
                          icon: Icons.location_on_rounded,
                          text: appointment.location,
                        ),
                    ],
                  ),
                  if (appointment.notes != null && !compact) ...[
                    const SizedBox(height: 8),
                    Text(
                      appointment.notes!,
                      style: const TextStyle(color: HealthTheme.muted, fontSize: 13),
                    ),
                  ],
                  if (appointment.status == AppointmentStatus.upcoming && !compact) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => service.cancelAppointment(appointment.id),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('Cancel'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MedicationCard extends StatelessWidget {
  const _MedicationCard({
    required this.medication,
    required this.onMarkTaken,
  });

  final Medication medication;
  final VoidCallback onMarkTaken;

  @override
  Widget build(BuildContext context) {
    final stock = medication.remaining / medication.totalPills;
    final stockColor = stock > .3
        ? HealthTheme.success
        : stock > .1
            ? HealthTheme.amber
            : HealthTheme.danger;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _IconFrame(
                  icon: Icons.medication_liquid_rounded,
                  color: medication.takenToday ? HealthTheme.success : HealthTheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        medication.name,
                        style: const TextStyle(
                          color: HealthTheme.ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${medication.dosage} • ${medication.frequency}',
                        style: const TextStyle(color: HealthTheme.muted),
                      ),
                    ],
                  ),
                ),
                if (medication.takenToday)
                  const _StatusPill(text: 'taken', color: HealthTheme.success),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _TinyMeta(icon: Icons.schedule_rounded, text: medication.timeOfDay.join(', ')),
                _TinyMeta(icon: Icons.monitor_heart_rounded, text: medication.condition),
                _TinyMeta(icon: Icons.person_rounded, text: medication.prescribedBy),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Stock ${medication.remaining}/${medication.totalPills}',
                  style: const TextStyle(color: HealthTheme.muted, fontSize: 12),
                ),
                const Spacer(),
                if (medication.remaining <= 10)
                  Text(
                    'Refill soon',
                    style: TextStyle(
                      color: stockColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                minHeight: 7,
                value: stock.clamp(0, 1),
                color: stockColor,
                backgroundColor: HealthTheme.border,
              ),
            ),
            if (!medication.takenToday) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onMarkTaken,
                icon: const Icon(Icons.check_rounded),
                label: const Text('Mark as taken'),
                style: FilledButton.styleFrom(
                  backgroundColor: HealthTheme.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PhotoBand extends StatelessWidget {
  const _PhotoBand({
    required this.imageUrl,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String imageUrl;
  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 150,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(imageUrl, fit: BoxFit.cover),
            Container(color: Colors.black.withOpacity(0.36)),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _IconFrame(icon: icon, color: Colors.white, onDark: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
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

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _IconFrame(icon: icon, color: HealthTheme.primary, compact: true),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    color: HealthTheme.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _DoctorRow extends StatelessWidget {
  const _DoctorRow({
    required this.name,
    required this.specialty,
    required this.imageUrl,
    this.trailing,
    this.selected = false,
    this.onTap,
  });

  final String name;
  final String specialty;
  final String imageUrl;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: selected ? HealthTheme.mint : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? HealthTheme.primary : HealthTheme.border,
          ),
        ),
        child: Row(
          children: [
            _AvatarImage(imageUrl: imageUrl, size: 52),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      color: HealthTheme.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    specialty,
                    style: const TextStyle(color: HealthTheme.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class _ProfileFact extends StatelessWidget {
  const _ProfileFact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: HealthTheme.ink,
            fontWeight: FontWeight.w900,
            fontSize: 17,
          ),
        ),
        Text(label, style: const TextStyle(color: HealthTheme.muted, fontSize: 12)),
      ],
    );
  }
}

class _SymptomRow extends StatelessWidget {
  const _SymptomRow({required this.symptom});

  final Symptom symptom;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: _severityColor(symptom.severity),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  symptom.description,
                  style: const TextStyle(
                    color: HealthTheme.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${DateFormat.MMMd().add_jm().format(symptom.loggedAt)} • Severity ${symptom.severity}/5',
                  style: const TextStyle(color: HealthTheme.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.action});

  final String title;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: HealthTheme.ink,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        action,
      ],
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.22)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _IconFrame extends StatelessWidget {
  const _IconFrame({
    required this.icon,
    required this.color,
    this.compact = false,
    this.onDark = false,
  });

  final IconData icon;
  final Color color;
  final bool compact;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 36.0 : 44.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: onDark ? Colors.white.withOpacity(0.16) : color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: onDark ? Colors.white.withOpacity(0.24) : color.withOpacity(0.22),
        ),
      ),
      child: Icon(icon, color: color, size: compact ? 19 : 23),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _TinyMeta extends StatelessWidget {
  const _TinyMeta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 260),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F7FA),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: HealthTheme.muted),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: HealthTheme.muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarImage extends StatelessWidget {
  const _AvatarImage({required this.imageUrl, required this.size});

  final String imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        imageUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: size,
          height: size,
          color: HealthTheme.mint,
          child: const Icon(Icons.person_rounded, color: HealthTheme.primary),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(icon, color: HealthTheme.muted, size: 42),
          const SizedBox(height: 10),
          Text(text, style: const TextStyle(color: HealthTheme.muted)),
        ],
      ),
    );
  }
}

class _OfflineAssistant extends StatelessWidget {
  const _OfflineAssistant({
    this.error,
    required this.isRetrying,
    required this.onRetry,
  });

  final String? error;
  final bool isRetrying;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showAssistantUnavailableSheet(context),
      child: Tooltip(
        message: error == null ? 'EngageAI unavailable' : 'EngageAI unavailable: $error',
        child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: HealthTheme.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
          child: isRetrying
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: HealthTheme.primary,
                  ),
                )
              : const Icon(
                  Icons.smart_toy_outlined,
                  color: HealthTheme.primary,
                  size: 30,
                ),
        ),
      ),
    );
  }

  void _showAssistantUnavailableSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const _IconFrame(
                      icon: Icons.smart_toy_outlined,
                      color: HealthTheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CareFlow AI is not connected',
                            style: TextStyle(
                              color: HealthTheme.ink,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'The demo is still usable, but voice and chat need EngageAI registration.',
                            style: TextStyle(
                              color: HealthTheme.muted.withValues(alpha: 0.95),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (error != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFFCDD2)),
                    ),
                    child: Text(
                      error!,
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF9F1239),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: isRetrying
                      ? null
                      : () async {
                          Navigator.of(context).pop();
                          await onRetry();
                        },
                  icon: isRetrying
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded),
                  label: Text(isRetrying ? 'Connecting...' : 'Retry connection'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: HealthTheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

void _showBookSheet(BuildContext context, HealthService service) {
  Doctor? selected = service.availableDoctors.first;
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Book appointment',
                    style: TextStyle(
                      color: HealthTheme.ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Choose a clinician and we will use their next opening.',
                    style: TextStyle(color: HealthTheme.muted),
                  ),
                  const SizedBox(height: 14),
                  for (final doctor in service.availableDoctors)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _DoctorRow(
                        name: doctor.name,
                        specialty:
                            '${doctor.specialty} • ${DateFormat.MMMd().format(doctor.nextAvailable)}',
                        imageUrl: doctor.imageUrl,
                        selected: selected?.id == doctor.id,
                        onTap: () => setModalState(() => selected = doctor),
                        trailing: selected?.id == doctor.id
                            ? const Icon(Icons.check_circle_rounded,
                                color: HealthTheme.primary)
                            : null,
                      ),
                    ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: selected == null
                        ? null
                        : () {
                            final doctor = selected!;
                            service.bookAppointment(
                              doctorId: doctor.id,
                              doctorName: doctor.name,
                              specialty: doctor.specialty,
                              date: doctor.nextAvailable
                                  .toIso8601String()
                                  .split('T')
                                  .first,
                              time: '10:00 AM',
                              notes: 'Booked from CareFlow.',
                            );
                            Navigator.of(context).pop();
                          },
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Confirm booking'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: HealthTheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

void _showSymptomSheet(BuildContext context, HealthService service) {
  final controller = TextEditingController();
  var severity = 2.0;

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                MediaQuery.viewInsetsOf(context).bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Log symptom',
                    style: TextStyle(
                      color: HealthTheme.ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: controller,
                    minLines: 3,
                    maxLines: 5,
                    decoration: InputDecoration(
                      hintText: 'Describe what you are feeling...',
                      filled: true,
                      fillColor: const Color(0xFFF2F7FA),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: HealthTheme.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Severity ${severity.round()}/5',
                    style: const TextStyle(
                      color: HealthTheme.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Slider(
                    value: severity,
                    min: 1,
                    max: 5,
                    divisions: 4,
                    label: '${severity.round()}',
                    activeColor: _severityColor(severity.round()),
                    onChanged: (value) => setModalState(() => severity = value),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () {
                      final text = controller.text.trim();
                      if (text.isEmpty) return;
                      service.logSymptom(text, severity.round());
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Save symptom'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: HealthTheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Color _statusColor(HealthStatus status) {
  return switch (status) {
    HealthStatus.normal => HealthTheme.success,
    HealthStatus.warning => HealthTheme.amber,
    HealthStatus.critical => HealthTheme.danger,
  };
}

Color _severityColor(int severity) {
  if (severity <= 1) return HealthTheme.success;
  if (severity <= 3) return HealthTheme.amber;
  return HealthTheme.danger;
}

IconData _vitalIcon(String name) {
  final lower = name.toLowerCase();
  if (lower.contains('heart')) return Icons.favorite_rounded;
  if (lower.contains('pressure')) return Icons.speed_rounded;
  if (lower.contains('glucose')) return Icons.bloodtype_rounded;
  if (lower.contains('temperature')) return Icons.thermostat_rounded;
  if (lower.contains('oxygen')) return Icons.air_rounded;
  return Icons.monitor_weight_rounded;
}

class _TabSpec {
  const _TabSpec(this.label, this.title, this.icon);

  final String label;
  final String title;
  final IconData icon;
}
