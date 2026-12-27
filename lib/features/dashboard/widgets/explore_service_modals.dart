import 'dart:convert';
import 'dart:js_interop';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_styles.dart';
import '../../profile/providers/profile_provider.dart';
import '../../records/providers/medical_records_provider.dart';
import '../providers/explore_services_provider.dart';

import '../../../core/constants/app_localizations.dart';
@JS('maOpenUrl')
external JSBoolean _maOpenUrl(JSString url);

@JS('maFindNearbyHospitals')
external JSPromise<JSString> _maFindNearbyHospitals();

void _openUrl(BuildContext context, String url) {
  if (kIsWeb) {
    try {
      _maOpenUrl(url.toJS);
      return;
    } catch (_) {}
  }
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Open: $url'), duration: const Duration(seconds: 2)),
  );
}

class ExploreServiceModals {
  ExploreServiceModals._();

  static void show(BuildContext context, String serviceName) {
    Widget content;
    switch (serviceName) {
      case 'Find Doctors':
        content = const _FindDoctorsSheet();
        break;
      case 'Hospitals':
        content = const _HospitalsSheet();
        break;
      case 'Govt Schemes':
        content = const _GovtSchemesSheet();
        break;
      case 'Reminders':
        content = const _RemindersSheet();
        break;
      case 'Emergency SOS':
        content = const _EmergencySosSheet();
        break;
      case 'AI Assistant':
        content = const _AiAssistantSheet();
        break;
      default:
        content = _FindDoctorsSheet();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          decoration: const BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderSubtle,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Flexible(child: content),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =========================================================================
// 1. Find Doctors (Add / Save / Call / Delete — persisted in localStorage)
// =========================================================================
class _FindDoctorsSheet extends ConsumerStatefulWidget {
  const _FindDoctorsSheet();

  @override
  ConsumerState<_FindDoctorsSheet> createState() => _FindDoctorsSheetState();
}

class _FindDoctorsSheetState extends ConsumerState<_FindDoctorsSheet> {
  final _nameCtrl = TextEditingController();
  final _specCtrl = TextEditingController();
  final _hospCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _showForm = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _specCtrl.dispose();
    _hospCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    ref.read(exploreServicesProvider.notifier).addDoctor(
          name: name,
          specialty: _specCtrl.text.trim(),
          hospital: _hospCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
        );
    _nameCtrl.clear();
    _specCtrl.clear();
    _hospCtrl.clear();
    _phoneCtrl.clear();
    setState(() => _showForm = false);
  }

  @override
  Widget build(BuildContext context) {
    final doctors = ref.watch(exploreServicesProvider).savedDoctors;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(tr('Find Doctors'), style: AppStyles.heading2.copyWith(fontSize: 20)),
              FilledButton.icon(
                onPressed: () => setState(() => _showForm = !_showForm),
                icon: Icon(_showForm ? Icons.close : Icons.add, size: 16),
                label: Text(_showForm ? tr('Cancel') : tr('Add Doctor'), style: const TextStyle(fontSize: 12)),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.medicalBlue,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(tr('Save your doctors & specialists locally for quick calling.'), style: AppStyles.bodySmall),
          if (_showForm) ...[
            const SizedBox(height: 14),
            TextField(controller: _nameCtrl, decoration: InputDecoration(labelText: tr('Doctor Name *'), hintText: tr('e.g. Dr. Mehta'))),
            const SizedBox(height: 8),
            TextField(controller: _specCtrl, decoration: InputDecoration(labelText: tr('Specialty'), hintText: tr('e.g. Cardiology, General'))),
            const SizedBox(height: 8),
            TextField(controller: _hospCtrl, decoration: InputDecoration(labelText: tr('Clinic / Hospital'), hintText: tr('Optional'))),
            const SizedBox(height: 8),
            TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: tr('Phone Number'), hintText: tr('Optional'))),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(backgroundColor: AppColors.primaryTeal),
              child: Text(tr('Save Doctor')),
            ),
          ],
          const SizedBox(height: 14),
          if (doctors.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderSubtle)),
              child: Text(tr('No doctors saved yet. Tap "Add Doctor" to save your physician details.'), style: AppStyles.bodySmall, textAlign: TextAlign.center),
            )
          else
            ...doctors.map((d) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderSubtle)),
                  child: Row(
                    children: [
                      const CircleAvatar(backgroundColor: AppColors.medicalBlueSoft, child: Icon(Icons.medical_services_outlined, color: AppColors.medicalBlue, size: 18)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.name, style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                            Text('${d.specialty}${d.hospital.isNotEmpty ? ' · ${d.hospital}' : ''}', style: AppStyles.bodySmall),
                            if (d.phone.isNotEmpty) Text(d.phone, style: AppStyles.bodySmall.copyWith(color: AppColors.medicalBlue)),
                          ],
                        ),
                      ),
                      if (d.phone.isNotEmpty)
                        IconButton(
                          tooltip: tr('Call Doctor'),
                          icon: const Icon(Icons.call_rounded, color: AppColors.emeraldSuccess, size: 20),
                          onPressed: () => _openUrl(context, 'tel:${d.phone.replaceAll(' ', '')}'),
                        ),
                      IconButton(
                        tooltip: tr('Delete'),
                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.coralError, size: 20),
                        onPressed: () => ref.read(exploreServicesProvider.notifier).removeDoctor(d.id),
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }
}

// =========================================================================
// 2. Hospitals (Free GPS Overpass API Lookup + Manual Save/Delete)
// =========================================================================
class _HospitalsSheet extends ConsumerStatefulWidget {
  const _HospitalsSheet();

  @override
  ConsumerState<_HospitalsSheet> createState() => _HospitalsSheetState();
}

class _HospitalsSheetState extends ConsumerState<_HospitalsSheet> {
  final _nameCtrl = TextEditingController();
  final _addrCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _showForm = false;
  bool _isSearching = false;
  String? _searchError;
  List<Map<String, dynamic>> _nearby = [];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addrCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _findNearby() async {
    if (!kIsWeb) {
      setState(() => _searchError = 'GPS nearby search is available on Web browsers.');
      return;
    }
    setState(() {
      _isSearching = true;
      _searchError = null;
      _nearby = [];
    });
    try {
      final raw = (await _maFindNearbyHospitals().toDart).toDart;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      if (decoded['error'] != null) {
        setState(() => _searchError = decoded['error'].toString());
      } else {
        final items = (decoded['items'] as List<dynamic>? ?? [])
            .map((e) => e as Map<String, dynamic>)
            .toList();
        setState(() {
          _nearby = items;
          if (items.isEmpty) _searchError = 'No hospitals found within 6 km. Try adding manually.';
        });
      }
    } catch (_) {
      setState(() => _searchError = 'Could not look up nearby hospitals right now.');
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _saveManual() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    ref.read(exploreServicesProvider.notifier).addHospital(
          name: name,
          address: _addrCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
        );
    _nameCtrl.clear();
    _addrCtrl.clear();
    _phoneCtrl.clear();
    setState(() => _showForm = false);
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(exploreServicesProvider).savedHospitals;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr('Hospitals & Clinics'), style: AppStyles.heading2.copyWith(fontSize: 20)),
          const SizedBox(height: 6),
          Text(tr('Search real nearby hospitals via GPS (OpenStreetMap) or save your own.'), style: AppStyles.bodySmall),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _isSearching ? null : _findNearby,
                  icon: _isSearching
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.my_location_rounded, size: 16),
                  label: Text(_isSearching ? 'Searching...' : 'Find Nearby (GPS)', style: const TextStyle(fontSize: 12)),
                  style: FilledButton.styleFrom(backgroundColor: AppColors.medicalBlue),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => setState(() => _showForm = !_showForm),
                icon: Icon(_showForm ? Icons.close : Icons.add, size: 16),
                label: Text(_showForm ? 'Cancel' : 'Add', style: const TextStyle(fontSize: 12)),
              ),
            ],
          ),
          if (_searchError != null) ...[
            const SizedBox(height: 10),
            Text(_searchError!, style: AppStyles.bodySmall.copyWith(color: AppColors.coralError)),
          ],
          if (_showForm) ...[
            const SizedBox(height: 12),
            TextField(controller: _nameCtrl, decoration: InputDecoration(labelText: tr('Hospital / Clinic Name *'))),
            const SizedBox(height: 8),
            TextField(controller: _addrCtrl, decoration: InputDecoration(labelText: tr('Address / Area'))),
            const SizedBox(height: 8),
            TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: tr('Phone Number'))),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: _saveManual,
              style: FilledButton.styleFrom(backgroundColor: AppColors.primaryTeal),
              child: Text(tr('Save Hospital')),
            ),
          ],
          if (_nearby.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(tr('Nearby Results (OpenStreetMap)'), style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ..._nearby.map((h) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFF0F9FF), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFBAE6FD))),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(h['name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            Text(h['address']?.toString() ?? '', style: AppStyles.bodySmall),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: tr('Open in Maps'),
                        icon: const Icon(Icons.map_outlined, color: AppColors.medicalBlue, size: 19),
                        onPressed: () => _openUrl(context, h['mapUrl']?.toString() ?? ''),
                      ),
                      IconButton(
                        tooltip: tr('Save Hospital'),
                        icon: const Icon(Icons.bookmark_add_outlined, color: AppColors.primaryTeal, size: 19),
                        onPressed: () {
                          ref.read(exploreServicesProvider.notifier).addHospital(
                                name: h['name']?.toString() ?? '',
                                address: h['address']?.toString() ?? '',
                                phone: h['phone']?.toString() ?? '',
                                mapUrl: h['mapUrl']?.toString() ?? '',
                              );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Saved "${h['name']}"'), duration: const Duration(seconds: 1)),
                          );
                        },
                      ),
                    ],
                  ),
                )),
          ],
          const SizedBox(height: 14),
          Text('Saved Hospitals (${saved.length})', style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (saved.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderSubtle)),
              child: Text(tr('No hospitals saved yet.'), style: AppStyles.bodySmall, textAlign: TextAlign.center),
            )
          else
            ...saved.map((h) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderSubtle)),
                  child: Row(
                    children: [
                      const Icon(Icons.local_hospital_outlined, color: AppColors.coralError, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(h.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            if (h.address.isNotEmpty) Text(h.address, style: AppStyles.bodySmall),
                            if (h.phone.isNotEmpty) Text(h.phone, style: AppStyles.bodySmall.copyWith(color: AppColors.medicalBlue)),
                          ],
                        ),
                      ),
                      if (h.mapUrl.isNotEmpty)
                        IconButton(icon: const Icon(Icons.map_outlined, size: 18, color: AppColors.medicalBlue), onPressed: () => _openUrl(context, h.mapUrl)),
                      if (h.phone.isNotEmpty)
                        IconButton(icon: const Icon(Icons.call_rounded, size: 18, color: AppColors.emeraldSuccess), onPressed: () => _openUrl(context, 'tel:${h.phone.replaceAll(' ', '')}')),
                      IconButton(icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.coralError), onPressed: () => ref.read(exploreServicesProvider.notifier).removeHospital(h.id)),
                    ],
                  ),
                )),
        ],
      ),
    );
  }
}

// =========================================================================
// 3. Govt Schemes (Official Links + Quick Eligibility Checker)
// =========================================================================
class _GovtSchemesSheet extends StatefulWidget {
  const _GovtSchemesSheet();

  @override
  State<_GovtSchemesSheet> createState() => _GovtSchemesSheetState();
}

class _GovtSchemesSheetState extends State<_GovtSchemesSheet> {
  bool _senior70Plus = false;
  bool _rationCard = false;

  @override
  Widget build(BuildContext context) {
    final eligiblePmJay = _senior70Plus || _rationCard;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr('Govt Health Schemes'), style: AppStyles.heading2.copyWith(fontSize: 20)),
          const SizedBox(height: 6),
          Text(tr('Official portals & quick eligibility check (India).'), style: AppStyles.bodySmall),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFF0FDF4), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFBBF7D0))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Quick PM-JAY Eligibility Check'), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('Age 70+ (Senior Citizen)'), style: TextStyle(fontSize: 12.5)),
                  value: _senior70Plus,
                  onChanged: (v) => setState(() => _senior70Plus = v ?? false),
                ),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('Hold BPL / SECC / Priority Ration Card'), style: TextStyle(fontSize: 12.5)),
                  value: _rationCard,
                  onChanged: (v) => setState(() => _rationCard = v ?? false),
                ),
                Text(
                  eligiblePmJay
                      ? 'Likely eligible for Ayushman Bharat PM-JAY (up to ₹5L/year). Verify on the official portal below.'
                      : tr('Check exact eligibility using your Aadhaar / Ration card on pmjay.gov.in.'),
                  style: AppStyles.bodySmall.copyWith(
                    color: eligiblePmJay ? AppColors.emeraldSuccess : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SchemeLinkTile(
            title: tr('Ayushman Bharat PM-JAY'),
            subtitle: tr('₹5 Lakh/year cashless hospital coverage'),
            url: 'https://pmjay.gov.in/',
          ),
          _SchemeLinkTile(
            title: tr('ABHA Digital Health ID'),
            subtitle: tr('Create or manage your national health locker'),
            url: 'https://abha.abdm.gov.in/',
          ),
          _SchemeLinkTile(
            title: tr('Jan Aushadhi Kendra'),
            subtitle: tr('Find affordable generic medicine stores'),
            url: 'https://janaushadhi.gov.in/',
          ),
        ],
      ),
    );
  }
}

class _SchemeLinkTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String url;

  const _SchemeLinkTile({required this.title, required this.subtitle, required this.url});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderSubtle)),
      child: ListTile(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
        subtitle: Text(subtitle, style: AppStyles.bodySmall),
        trailing: const Icon(Icons.open_in_new_rounded, color: AppColors.medicalBlue, size: 18),
        onTap: () => _openUrl(context, url),
      ),
    );
  }
}

// =========================================================================
// 4. Reminders (+ Add / Delete — persisted in localStorage)
// =========================================================================
class _RemindersSheet extends ConsumerStatefulWidget {
  const _RemindersSheet();

  @override
  ConsumerState<_RemindersSheet> createState() => _RemindersSheetState();
}

class _RemindersSheetState extends ConsumerState<_RemindersSheet> {
  final _medCtrl = TextEditingController();
  final _timeCtrl = TextEditingController();

  @override
  void dispose() {
    _medCtrl.dispose();
    _timeCtrl.dispose();
    super.dispose();
  }

  void _add() {
    final med = _medCtrl.text.trim();
    if (med.isEmpty) return;
    final time = _timeCtrl.text.trim();
    final label = time.isNotEmpty ? '$med · $time' : med;
    ref.read(medicalRecordsProvider.notifier).addReminder(label);
    _medCtrl.clear();
    _timeCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final reminders = ref.watch(medicalRecordsProvider).reminders;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr('Medicine Reminders'), style: AppStyles.heading2.copyWith(fontSize: 20)),
          const SizedBox(height: 6),
          Text(tr('Add reminders manually or from any prescription (saved locally).'), style: AppStyles.bodySmall),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(controller: _medCtrl, decoration: InputDecoration(labelText: tr('Medicine Name'), hintText: tr('e.g. Paracetamol 500mg'))),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(controller: _timeCtrl, decoration: InputDecoration(labelText: tr('Time / Freq'), hintText: tr('8:00 AM'))),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _add,
            icon: const Icon(Icons.add_alarm_rounded, size: 17),
            label: Text(tr('Add Reminder')),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primaryTeal),
          ),
          const SizedBox(height: 14),
          if (reminders.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderSubtle)),
              child: Text(tr('No medicine reminders set yet.'), style: AppStyles.bodySmall, textAlign: TextAlign.center),
            )
          else
            ...reminders.map((r) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderSubtle)),
                  child: Row(
                    children: [
                      const Icon(Icons.alarm_rounded, color: AppColors.warningText, size: 19),
                      const SizedBox(width: 10),
                      Expanded(child: Text(r, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                      IconButton(
                        tooltip: tr('Remove'),
                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.coralError, size: 19),
                        onPressed: () => ref.read(medicalRecordsProvider.notifier).removeReminder(r),
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }
}

// =========================================================================
// 5. Emergency SOS (Clickable tel: links + Saved Emergency Contact)
// =========================================================================
class _EmergencySosSheet extends ConsumerWidget {
  const _EmergencySosSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).effectivePatientProfile;
    final hasContact = profile.emergencyContactPhone.trim().isNotEmpty;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.coralError, size: 24),
              const SizedBox(width: 8),
              Text(tr('Emergency SOS'), style: AppStyles.heading2.copyWith(fontSize: 20, color: AppColors.coralError)),
            ],
          ),
          const SizedBox(height: 6),
          Text(tr('Tap any helpline below to dial immediately (24/7 India).'), style: AppStyles.bodySmall),
          const SizedBox(height: 14),
          _DialTile(number: '108', label: tr('Ambulance & Emergency Medical'), color: AppColors.coralError),
          _DialTile(number: '112', label: tr('Unified National Emergency Helpline'), color: AppColors.coralError),
          _DialTile(number: '1075', label: tr('National Health Helpline (MoHFW)'), color: AppColors.medicalBlue),
          _DialTile(number: '102', label: tr('Pregnancy & Maternal Care'), color: AppColors.primaryTeal),
          const SizedBox(height: 10),
          if (hasContact)
            FilledButton.icon(
              onPressed: () => _openUrl(context, 'tel:${profile.emergencyContactPhone.replaceAll(' ', '')}'),
              icon: const Icon(Icons.phone_in_talk_rounded, size: 18),
              label: Text('Call ${profile.emergencyContactName.isNotEmpty ? profile.emergencyContactName : 'Emergency Contact'} (${profile.emergencyContactPhone})'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.emeraldSuccess, padding: const EdgeInsets.symmetric(vertical: 12)),
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderSubtle)),
              child: Text(tr('Tip: Add your personal Emergency Contact in Profile → Edit Personal Info for one-tap calling here.'), style: AppStyles.bodySmall),
            ),
        ],
      ),
    );
  }
}

class _DialTile extends StatelessWidget {
  final String number;
  final String label;
  final Color color;

  const _DialTile({required this.number, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderSubtle)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Text(number, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color)),
        ),
        title: Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
        trailing: Icon(Icons.call_rounded, color: color, size: 20),
        onTap: () => _openUrl(context, 'tel:$number'),
      ),
    );
  }
}

// =========================================================================
// 6. AI Assistant (Real Gemini Health Q&A Chat via /api/gemini-chat)
// =========================================================================
class _AiAssistantSheet extends ConsumerStatefulWidget {
  const _AiAssistantSheet();

  @override
  ConsumerState<_AiAssistantSheet> createState() => _AiAssistantSheetState();
}

class _AiAssistantSheetState extends ConsumerState<_AiAssistantSheet> {
  final _msgCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final q = _msgCtrl.text.trim();
    if (q.isEmpty || _isLoading) return;
    _msgCtrl.clear();
    final notifier = ref.read(exploreServicesProvider.notifier);
    notifier.addChatMessage(isUser: true, text: q);
    setState(() => _isLoading = true);

    try {
      final lang = ref.read(profileProvider).languagePreferences.appLanguage;
      final url = kIsWeb
          ? Uri.base.resolve('/api/gemini-chat').toString()
          : 'http://localhost:8080/api/gemini-chat';
      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 25),
      ));
      final res = await dio.post(
        url,
        data: {'question': q, 'language': lang},
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      final reply = res.data?['reply']?.toString().trim();
      notifier.addChatMessage(
        isUser: false,
        text: (reply != null && reply.isNotEmpty)
            ? reply
            : 'Sorry, I could not generate a response right now. Please try again.',
      );
    } catch (_) {
      notifier.addChatMessage(
        isUser: false,
        text: tr('Unable to reach AI assistant right now. Please check your connection and try again.'),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(exploreServicesProvider).chatMessages;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.smart_toy_outlined, color: Color(0xFF7C3AED), size: 22),
                const SizedBox(width: 8),
                Text(tr('AI Health Assistant'), style: AppStyles.heading2.copyWith(fontSize: 19)),
              ],
            ),
            if (messages.isNotEmpty)
              TextButton(
                onPressed: () => ref.read(exploreServicesProvider.notifier).clearChat(),
                child: Text(tr('Clear'), style: TextStyle(fontSize: 12)),
              ),
          ],
        ),
        Text(
          'Informational only · Not a substitute for professional medical advice.',
          style: AppStyles.bodySmall.copyWith(fontSize: 11, color: AppColors.textMuted),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 240,
          child: messages.isEmpty
              ? Center(
                  child: Text(
                    'Ask any general health question, e.g.\n"What helps with mild sore throat?"',
                    textAlign: TextAlign.center,
                    style: AppStyles.bodySmall,
                  ),
                )
              : ListView.builder(
                  itemCount: messages.length,
                  itemBuilder: (_, i) {
                    final m = messages[i];
                    return Align(
                      alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        constraints: const BoxConstraints(maxWidth: 320),
                        decoration: BoxDecoration(
                          color: m.isUser ? AppColors.medicalBlue : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          m.text,
                          style: TextStyle(
                            fontSize: 13,
                            color: m.isUser ? Colors.white : AppColors.textPrimary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (_isLoading) ...[
          const SizedBox(height: 6),
          const LinearProgressIndicator(minHeight: 2),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _msgCtrl,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: tr('Ask a health question...'),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _isLoading ? null : _send,
              icon: const Icon(Icons.send_rounded, size: 18),
              style: IconButton.styleFrom(backgroundColor: const Color(0xFF7C3AED)),
            ),
          ],
        ),
      ],
    );
  }
}
