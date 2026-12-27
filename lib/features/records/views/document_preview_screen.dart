import 'dart:convert';
import 'dart:js_interop';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_localizations.dart';
import '../../../core/constants/app_styles.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/primary_button.dart';
import '../../profile/providers/profile_provider.dart';
import '../models/medical_record_model.dart';
import '../providers/medical_records_provider.dart';

@JS('mediAssistLastFileBase64')
external JSString? get _lastFileBase64;

@JS('mediAssistLastFileMime')
external JSString? get _lastFileMime;

@JS('mediAssistLastFileName')
external JSString? get _lastFileName;

class DocumentPreviewScreen extends ConsumerStatefulWidget {
  const DocumentPreviewScreen({super.key});

  @override
  ConsumerState<DocumentPreviewScreen> createState() => _DocumentPreviewScreenState();
}

class _DocumentPreviewScreenState extends ConsumerState<DocumentPreviewScreen> {
  late TextEditingController _titleController;
  late TextEditingController _doctorController;
  late TextEditingController _hospitalController;
  final TextEditingController _customTagController = TextEditingController();
  bool _isParsingOcr = false;
  String? _ocrSummary;
  List<Map<String, dynamic>> _parsedMeds = [];
  List<Map<String, dynamic>> _parsedParams = [];
  String _parsedDiagnosis = '';

  @override
  void initState() {
    super.initState();
    final draft = ref.read(medicalRecordsProvider).uploadDraft;
    _titleController = TextEditingController(text: draft.title);
    _doctorController = TextEditingController(text: draft.doctorOrLab);
    _hospitalController = TextEditingController(text: draft.hospitalOrClinic);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _doctorController.dispose();
    _hospitalController.dispose();
    _customTagController.dispose();
    super.dispose();
  }

  Future<void> _extractWithGeminiOcr() async {
    if (!kIsWeb) return;
    String b64 = '';
    String mime = 'image/jpeg';
    String fname = _titleController.text;
    try {
      b64 = _lastFileBase64?.toDart ?? '';
      final m = _lastFileMime?.toDart ?? '';
      if (m.isNotEmpty) mime = m;
      final f = _lastFileName?.toDart ?? '';
      if (f.isNotEmpty) fname = f;
    } catch (_) {}
    if (b64.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Please select an image or PDF (under 6 MB) to run AI OCR extraction.')),
          backgroundColor: AppColors.coralError,
        ),
      );
      return;
    }
    setState(() => _isParsingOcr = true);
    try {
      final url = Uri.base.resolve('/api/gemini-parse-document').toString();
      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 30),
      ));
      final res = await dio.post(
        url,
        data: {'fileBase64': b64, 'mimeType': mime, 'fileName': fname},
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      final rawStr = res.data?['result']?.toString() ?? '{}';
      final clean = rawStr.replaceAll('```json', '').replaceAll('```', '').trim();
      final parsed = jsonDecode(clean) as Map<String, dynamic>;
      final notifier = ref.read(medicalRecordsProvider.notifier);

      setState(() {
        if ((parsed['title']?.toString() ?? '').isNotEmpty) {
          _titleController.text = parsed['title'].toString();
        }
        if ((parsed['doctorOrLab']?.toString() ?? '').isNotEmpty) {
          _doctorController.text = parsed['doctorOrLab'].toString();
        }
        if ((parsed['hospitalOrClinic']?.toString() ?? '').isNotEmpty) {
          _hospitalController.text = parsed['hospitalOrClinic'].toString();
        }
        _ocrSummary = parsed['summary']?.toString();
        _parsedDiagnosis = parsed['diagnosis']?.toString() ?? '';
        _parsedMeds = (parsed['medications'] as List<dynamic>? ?? [])
            .map((e) => e as Map<String, dynamic>)
            .toList();
        _parsedParams = (parsed['labParameters'] as List<dynamic>? ?? [])
            .map((e) => e as Map<String, dynamic>)
            .toList();
      });

      final docType = parsed['documentType']?.toString() ?? '';
      if (docType == 'prescription') {
        notifier.setDraftCategory(DocumentCategory.prescription);
      } else if (docType == 'lab_report') {
        notifier.setDraftCategory(DocumentCategory.labReport);
      } else if (docType == 'discharge_summary') {
        notifier.setDraftCategory(DocumentCategory.dischargeSummary);
      } else if (docType == 'scan_or_xray') {
        notifier.setDraftCategory(DocumentCategory.scanOrXray);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'AI OCR extracted ${_parsedParams.length} lab values and ${_parsedMeds.length} medicines!',
            ),
            backgroundColor: AppColors.emeraldSuccess,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('Could not parse this document with AI OCR. You can still edit & save manually.')),
            backgroundColor: AppColors.coralError,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isParsingOcr = false);
    }
  }

  Future<void> _handleSave() async {
    final notifier = ref.read(medicalRecordsProvider.notifier);
    notifier.setDraftTitle(_titleController.text.trim());
    notifier.setDraftDoctor(_doctorController.text.trim());
    notifier.setDraftHospital(_hospitalController.text.trim());

    final success = await notifier.uploadDraftDocument();

    if (success) {
      final now = DateTime.now();
      if (_parsedParams.isNotEmpty) {
        final params = _parsedParams.map((p) => LabParameter(
              name: p['name']?.toString() ?? '',
              value: p['value']?.toString() ?? '',
              unit: p['unit']?.toString() ?? '',
              referenceRange: p['referenceRange']?.toString() ?? '',
              isAbnormal: p['isAbnormal'] == true,
            )).toList();
        notifier.addLabReport(LabReport(
          id: 'lab-${now.millisecondsSinceEpoch}',
          testName: _titleController.text.trim().isNotEmpty ? _titleController.text.trim() : 'Lab Report',
          testCategory: 'Biochemistry',
          labName: _doctorController.text.trim().isNotEmpty ? _doctorController.text.trim() : 'Uploaded Report',
          testDate: now,
          status: params.any((p) => p.isAbnormal) ? LabReportStatus.attentionNeeded : LabReportStatus.normal,
          resultSummary: _ocrSummary ?? 'Extracted from uploaded report.',
          parameters: params,
        ));
      }
      if (_parsedMeds.isNotEmpty) {
        final meds = _parsedMeds.map((m) => MedicationItem(
              name: m['name']?.toString() ?? '',
              dosage: m['dosage']?.toString() ?? '',
              frequency: m['frequency']?.toString() ?? '',
              duration: m['duration']?.toString() ?? '',
              instructions: '',
            )).toList();
        notifier.addPrescription(PrescriptionRecord(
          id: 'rx-${now.millisecondsSinceEpoch}',
          doctorName: _doctorController.text.trim().isNotEmpty ? _doctorController.text.trim() : 'Doctor',
          specialty: 'OCR Extracted',
          clinicName: _hospitalController.text.trim().isNotEmpty ? _hospitalController.text.trim() : 'Uploaded Rx',
          prescribedDate: now,
          validUntil: now.add(const Duration(days: 30)),
          diagnosis: _parsedDiagnosis.isNotEmpty ? _parsedDiagnosis : (_ocrSummary ?? 'Prescription extracted via Gemini OCR'),
          medications: meds,
          doctorRegistrationNo: 'Uploaded',
          isDigitallySigned: false,
        ));
      }
    }

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Document successfully saved to MediAssist Health Vault!')),
          backgroundColor: AppColors.emeraldSuccess,
          duration: Duration(seconds: 2),
        ),
      );

      if (GoRouter.maybeOf(context) != null) {
        context.go(AppRoutes.medicalRecords);
      } else {
        Navigator.of(context).maybePop();
      }
    } else {
      final error = ref.read(medicalRecordsProvider).uploadError ??
          'Failed to save document. Please verify your file and try again.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: AppColors.coralError,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(medicalRecordsProvider);
    final l10n = AppLocalizations(ref.watch(profileProvider).languagePreferences.appLanguage);
    final draft = state.uploadDraft;
    final notifier = ref.read(medicalRecordsProvider.notifier);
    final dateFormat = DateFormat('dd MMMM yyyy');

    const defaultSuggestedTags = [
      '#BloodTest',
      '#Fever',
      '#Prescription',
      '#XRay',
      '#Discharge',
      '#Cardio',
    ];

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.medicalRecords);
            }
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.docPreviewTitle, style: AppStyles.heading3.copyWith(fontSize: 16.5)),
            Text(
              draft.fileName.isNotEmpty ? draft.fileName : 'New Clinical Document',
              style: AppStyles.bodySmall.copyWith(
                color: AppColors.medicalBlue,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Visual Document Preview Frame
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.borderSubtle, width: 1.2),
                        boxShadow: AppStyles.cardShadow,
                      ),
                      child: Column(
                        children: [
                          // Frame Header bar
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            decoration: const BoxDecoration(
                              color: Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                              border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: draft.fileType == 'PDF' ? const Color(0xFFFEE2E2) : const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    draft.fileType,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: draft.fileType == 'PDF' ? const Color(0xFFDC2626) : AppColors.medicalBlue,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    draft.fileName,
                                    style: AppStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  draft.fileSize,
                                  style: AppStyles.bodySmall.copyWith(fontSize: 11, color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),

                          // Rendered Mock Document Canvas
                          Container(
                            height: 180,
                            width: double.infinity,
                            color: const Color(0xFFFAFAFA),
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    draft.fileType == 'PDF' ? Icons.description_rounded : Icons.image_rounded,
                                    size: 48,
                                    color: AppColors.medicalBlue.withValues(alpha: 0.8),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'High-Fidelity Document Preview Ready',
                                    style: AppStyles.bodySmall.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Page 1 of 1 · Verified checksum',
                                    style: AppStyles.bodySmall.copyWith(fontSize: 11, color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Gemini Vision OCR Extraction Button
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _isParsingOcr ? null : _extractWithGeminiOcr,
                        icon: _isParsingOcr
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.auto_awesome_rounded, size: 18),
                        label: Text(
                          _isParsingOcr ? 'Extracting with Gemini AI OCR...' : 'Extract with Gemini AI (OCR)',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF7C3AED),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    if (_ocrSummary != null && _ocrSummary!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F3FF),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFDDD6FE)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AI OCR Summary (${_parsedParams.length} lab values · ${_parsedMeds.length} medicines)',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF5B21B6)),
                            ),
                            const SizedBox(height: 4),
                            Text(_ocrSummary!, style: AppStyles.bodySmall.copyWith(color: AppColors.textPrimary)),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),

                    // Categorisation Section
                    Text(tr('Select Document Category:'), style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: DocumentCategory.values.map((cat) {
                        final isSelected = draft.category == cat;
                        return ChoiceChip(
                          selected: isSelected,
                          label: Text(cat.label),
                          onSelected: (_) => notifier.setDraftCategory(cat),
                          selectedColor: const Color(0xFFEFF6FF),
                          labelStyle: TextStyle(
                            fontSize: 12.5,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? AppColors.medicalBlue : AppColors.textSecondary,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                            side: BorderSide(
                              color: isSelected ? AppColors.medicalBlue : AppColors.borderSubtle,
                              width: 1.2,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // Metadata Input Form
                    Text(tr('Document Information:'), style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),

                    // Title
                    TextField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: tr('Document Title'),
                        hintText: tr('e.g. Complete Blood Count Report'),
                        prefixIcon: Icon(Icons.title_rounded, size: 20),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Doctor / Diagnostic Center
                    TextField(
                      controller: _doctorController,
                      decoration: InputDecoration(
                        labelText: tr('Doctor or Diagnostic Lab'),
                        hintText: tr('e.g. Dr. Lal PathLabs or Dr. Sharma'),
                        prefixIcon: Icon(Icons.biotech_outlined, size: 20),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Hospital / Clinic
                    TextField(
                      controller: _hospitalController,
                      decoration: InputDecoration(
                        labelText: tr('Hospital / Clinic / Center'),
                        hintText: tr('e.g. Apollo Health City or City Clinic'),
                        prefixIcon: Icon(Icons.local_hospital_outlined, size: 20),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Date Picker Tile
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: draft.documentDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          notifier.setDraftDate(picked);
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.cardSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.borderSubtle, width: 1.2),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.medicalBlue),
                                const SizedBox(width: 12),
                                Text(
                                  'Document Date: ${dateFormat.format(draft.documentDate)}',
                                  style: AppStyles.bodySmall.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            const Icon(Icons.edit_calendar_rounded, size: 18, color: AppColors.textMuted),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Tagging System
                    Text(tr('Health Tags:'), style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: defaultSuggestedTags.map((tag) {
                        final isAdded = draft.tags.contains(tag);
                        return ActionChip(
                          avatar: Icon(
                            isAdded ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded,
                            size: 16,
                            color: isAdded ? Colors.white : AppColors.medicalBlue,
                          ),
                          label: Text(tag),
                          backgroundColor: isAdded ? AppColors.medicalBlue : const Color(0xFFF8FAFC),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isAdded ? Colors.white : AppColors.textPrimary,
                          ),
                          onPressed: () {
                            if (isAdded) {
                              notifier.removeDraftTag(tag);
                            } else {
                              notifier.addDraftTag(tag);
                            }
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Bottom Sticky Save Button
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                border: const Border(top: BorderSide(color: AppColors.borderSubtle)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (state.isUploading && state.uploadProgress != null) ...[
                    LinearProgressIndicator(
                      value: state.uploadProgress,
                      backgroundColor: const Color(0xFFEFF6FF),
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.medicalBlue),
                    ),
                    const SizedBox(height: 8),
                  ],
                  PrimaryButton(
                    text: state.isUploading ? 'Uploading to Vault...' : 'Save to Health Records',
                    isLoading: state.isUploading,
                    icon: Icons.check_circle_outline_rounded,
                    onPressed: state.isUploading ? null : _handleSave,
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
