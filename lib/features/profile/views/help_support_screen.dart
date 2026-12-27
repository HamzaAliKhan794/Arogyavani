import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_styles.dart';
import '../../../core/utils/local_storage_bridge.dart';

import '../../../core/constants/app_localizations.dart';
class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final TextEditingController _queryController = TextEditingController();
  String _selectedTopic = 'Voice Intake & Speech';
  final List<Map<String, String>> _submittedTickets = [];

  @override
  void initState() {
    super.initState();
    final raw = LocalStorageBridge.load('support_tickets');
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        for (final item in decoded) {
          final m = item as Map<String, dynamic>;
          _submittedTickets.add({
            'id': m['id']?.toString() ?? '',
            'topic': m['topic']?.toString() ?? '',
            'message': m['message']?.toString() ?? '',
            'status': m['status']?.toString() ?? 'Submitted',
          });
        }
      } catch (_) {}
    }
  }

  static const List<Map<String, String>> faqs = [
    {
      'q': 'How does MediAssist\'s AI Clinical Voice Intake work?',
      'a': 'When you speak into the microphone, our speech engine processes your natural words in Hindi, English or regional languages. It structures your symptoms into standard clinical SOAP sections (Subjective symptoms, HPI narrative, and Provisional Assessment) so your doctor can review your story before your turn.',
    },
    {
      'q': 'Does the AI replace the doctor\'s consultation?',
      'a': 'Never. MediAssist\'s summaries are strictly provisional intake notes for doctor review. Only your licensed consulting physician can evaluate vitals, perform physical examinations, confirm diagnoses, and prescribe treatments.',
    },
    {
      'q': 'How do I share my health summary with the doctor?',
      'a': 'Tap the "Doctor QR" tile on your dashboard or in Medical Records. Show the generated high-contrast QR code (or read out your 6-digit PIN) to the doctor or nurse at the consultation desk. The pass automatically expires after 15 minutes.',
    },
    {
      'q': 'What is an ABHA Health ID?',
      'a': 'Ayushman Bharat Health Account (ABHA) is India\'s national digital health identifier. It lets you link verified lab reports and hospital consultation records across all public and private ABDM-compliant health providers.',
    },
    {
      'q': 'Can I revoke the doctor\'s access to my records?',
      'a': 'Yes, at any time. Go to Doctor QR -> Revoke Doctor Access Now, or visit the Access Logs screen to instantly terminate the active consultation token.',
    },
  ];

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _handleSubmitTicket() {
    if (_queryController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Please describe your query before submitting.'))),
      );
      return;
    }

    final ticketId = 'MA-${1000 + (DateTime.now().millisecondsSinceEpoch % 8999)}';
    setState(() {
      _submittedTickets.insert(0, {
        'id': ticketId,
        'topic': _selectedTopic,
        'message': _queryController.text.trim(),
        'status': 'Submitted',
      });
    });
    LocalStorageBridge.save('support_tickets', jsonEncode(_submittedTickets));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Support ticket submitted! Ticket #$ticketId created.'),
        backgroundColor: AppColors.primaryTeal,
        duration: const Duration(seconds: 3),
      ),
    );
    _queryController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('Help & Support'), style: AppStyles.heading3.copyWith(fontSize: 16.5)),
            Text(
              'FAQs, 24/7 Helplines & Patient Assistance',
              style: AppStyles.bodySmall.copyWith(
                color: AppColors.medicalBlue,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          children: [
            // National Emergency Helpline Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.emergency_outlined, color: AppColors.coralError, size: 22),
                      SizedBox(width: 8),
                      Text(
                        '24/7 National Emergency Helplines',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: AppColors.coralError),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _HelplinePill(number: '1075', label: tr('National Health')),
                      _HelplinePill(number: '108', label: tr('Ambulance SOS')),
                      _HelplinePill(number: '102', label: tr('Pregnancy Care')),
                      _HelplinePill(number: '112', label: tr('Emergency All')),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // FAQs Accordion
            Text(tr('Frequently Asked Questions'), style: AppStyles.heading3.copyWith(fontSize: 15)),
            const SizedBox(height: 10),
            ...faqs.map((faq) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderSubtle, width: 1),
                  boxShadow: AppStyles.cardShadow,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      title: Text(
                        faq['q']!,
                        style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                      children: [
                        Text(
                          faq['a']!,
                          style: AppStyles.bodySmall.copyWith(fontSize: 12.5, color: AppColors.textSecondary, height: 1.45),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 24),

            // Contact Support Desk
            Text(tr('Submit a Support Query'), style: AppStyles.heading3.copyWith(fontSize: 15)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.borderSubtle, width: 1.2),
                boxShadow: AppStyles.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _selectedTopic,
                    decoration: InputDecoration(labelText: tr('Topic')),
                    items: [
                      'Voice Intake & Speech',
                      'Doctor QR Sharing',
                      'ABHA Card Linking',
                      'Lab Reports Download',
                      'Other Feedback',
                    ].map((t) => DropdownMenuItem(value: t, child: Text(t, style: const TextStyle(fontSize: 13)))).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedTopic = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _queryController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: tr('Describe your issue or suggestion'),
                      hintText: tr('Tell us how we can assist you...'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _handleSubmitTicket,
                      icon: const Icon(Icons.send_rounded, size: 16),
                      label: Text(tr('Submit Support Request')),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.medicalBlue,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_submittedTickets.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(tr('Your Recent Support Tickets'), style: AppStyles.heading3.copyWith(fontSize: 15)),
              const SizedBox(height: 10),
              ..._submittedTickets.map((t) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('#${t['id']} · ${t['topic']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.emeraldBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(t['status']!, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.emeraldSuccess)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(t['message']!, style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary)),
                      ],
                    ),
                  )),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _HelplinePill extends StatelessWidget {
  final String number;
  final String label;

  const _HelplinePill({required this.number, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Column(
        children: [
          Text(number, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppColors.coralError)),
          Text(label, style: const TextStyle(fontSize: 9.5, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
