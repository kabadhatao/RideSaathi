import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/verification_helpers.dart';
import 'verification_sheet_shell.dart';

Future<void> showRcVerificationSheet(BuildContext context) {
  return showVerificationSheet<void>(
    context: context,
    child: const _RcVerificationBody(),
  );
}

class _RcVerificationBody extends StatefulWidget {
  const _RcVerificationBody();

  @override
  State<_RcVerificationBody> createState() => _RcVerificationBodyState();
}

class _RcVerificationBodyState extends State<_RcVerificationBody> {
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
    final state = context.read<AppState>();
    final profileName = state.profileName;

    try {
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
      _setStatus('Reading RC with on-device OCR…');

      final input = InputImage.fromFilePath(shot.path);
      final result = await _recognizer.processImage(input);
      final text = result.text;

      if (text.trim().isEmpty) {
        _setStatus('No text found. Retake RC in good light.', error: true);
        setState(() => _busy = false);
        return;
      }

      if (!VerificationHelpers.looksLikeRcDocument(text)) {
        _setStatus(
          'Could not find an Indian vehicle registration pattern '
          '(e.g. DL01AB1234) on an RC. Retake a clear photo.',
          error: true,
        );
        setState(() => _busy = false);
        return;
      }

      final plate = VerificationHelpers.extractVehicleReg(text);
      if (plate == null) {
        _setStatus('Registration number could not be parsed.', error: true);
        setState(() => _busy = false);
        return;
      }

      if (!VerificationHelpers.profileNameMatchesDocument(
        profileName: profileName,
        documentText: text,
      )) {
        _setStatus(
          'Owner name on RC does not match your profile ("$profileName").',
          error: true,
        );
        setState(() => _busy = false);
        return;
      }

      if (!mounted) return;
      state.completeRcVerification(
        plateMasked: VerificationHelpers.maskPlate(plate),
      );
      setState(() => _busy = false);
      Navigator.of(context).pop();
    } catch (e) {
      _setStatus('RC scan failed: $e', error: true);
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
            title: 'RC Verified',
            subtitle:
                'Camera-only capture of your Vehicle Registration Certificate. OCR validates Indian plate format and owner name.',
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
                'No RC capture yet',
                style: TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          VerificationStatusBanner(message: _status, isError: _statusError),
          const SizedBox(height: 18),
          VerificationPrimaryButton(
            label: 'Capture RC (camera only)',
            loading: _busy,
            onPressed: _captureAndValidate,
          ),
          const SizedBox(height: 8),
          Text(
            'Gallery disabled · plate stored masked only',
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
