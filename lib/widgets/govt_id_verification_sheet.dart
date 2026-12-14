import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/verification_helpers.dart';
import 'verification_sheet_shell.dart';

Future<void> showGovtIdVerificationSheet(BuildContext context) {
  return showVerificationSheet<void>(
    context: context,
    child: const _GovtIdVerificationBody(),
  );
}

class _GovtIdVerificationBody extends StatefulWidget {
  const _GovtIdVerificationBody();

  @override
  State<_GovtIdVerificationBody> createState() =>
      _GovtIdVerificationBodyState();
}

class _GovtIdVerificationBodyState extends State<_GovtIdVerificationBody> {
  final _picker = ImagePicker();
  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  bool _busy = false;
  File? _preview;
  String _status = '';
  bool _statusError = false;

  @override
  void dispose() {
    _recognizer.close();
    super.dispose();
  }

  void _setStatus(String msg, {bool error = false}) {
    setState(() {
      _status = msg;
      _statusError = error;
    });
  }

  Future<void> _captureAndValidate() async {
    final profileName = context.read<AppState>().profileName;

    try {
      // Camera-only — no gallery to block downloaded / photoshopped IDs.
      final shot = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 92,
        maxWidth: 2000,
      );
      if (shot == null) return;

      setState(() {
        _busy = true;
        _preview = File(shot.path);
      });
      _setStatus('Reading ID with on-device OCR…');

      final input = InputImage.fromFilePath(shot.path);
      final result = await _recognizer.processImage(input);
      final text = result.text;

      if (text.trim().isEmpty) {
        _setStatus('No text found. Retake with brighter lighting.', error: true);
        setState(() => _busy = false);
        return;
      }

      final aadhaarMasked = VerificationHelpers.extractAadhaarMasked(text);
      final isAadhaar = aadhaarMasked != null &&
          VerificationHelpers.looksLikeAadhaarDocument(text);
      final isDl = VerificationHelpers.looksLikeDrivingLicence(text);
      final dlNumber = VerificationHelpers.extractDlNumber(text);

      if (!isAadhaar && !isDl) {
        _setStatus(
          'Could not validate as Aadhaar (Verhoeff) or Indian DL (RTO format). '
          'Retake a clear photo of the original ID.',
          error: true,
        );
        setState(() => _busy = false);
        return;
      }

      if (!VerificationHelpers.profileNameMatchesDocument(
        profileName: profileName,
        documentText: text,
      )) {
        _setStatus(
          'Name on ID does not match your RideSaathi profile ("$profileName"). '
          'Update your profile name or retake a clearer photo.',
          error: true,
        );
        setState(() => _busy = false);
        return;
      }

      // Never store raw Aadhaar — only masked reference + verified flag.
      final String maskedRef = aadhaarMasked ??
          VerificationHelpers.maskPlate(dlNumber ?? 'DL');
      final kind = isAadhaar ? 'aadhaar' : 'dl';

      if (!mounted) return;
      context.read<AppState>().completeGovtIdVerification(
            maskedRef: maskedRef,
            idKind: kind,
          );
      setState(() => _busy = false);
      Navigator.of(context).pop();
    } catch (e) {
      _setStatus('ID scan failed: $e', error: true);
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const VerificationSheetHeader(
            title: 'Govt ID (Aadhaar / DL)',
            subtitle:
                'Camera-only capture. On-device OCR checks Aadhaar Verhoeff / DL RTO format and matches your profile name. Raw Aadhaar is never stored.',
          ),
          const SizedBox(height: 18),
          if (_preview != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.lg),
              child: Image.file(
                _preview!,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            )
          else
            Container(
              height: 120,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(color: AppColors.softGray),
              ),
              child: const Text(
                'No capture yet',
                style: TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          VerificationStatusBanner(message: _status, isError: _statusError),
          const SizedBox(height: 18),
          VerificationPrimaryButton(
            label: 'Capture ID (camera only)',
            loading: _busy,
            onPressed: _captureAndValidate,
          ),
          const SizedBox(height: 8),
          Text(
            'Gallery uploads disabled · Aadhaar stored as XXXX XXXX 1234 only',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
