import 'dart:io';

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/verification_helpers.dart';
import 'verification_sheet_shell.dart';

Future<void> showSelfieVerificationSheet(BuildContext context) {
  return showVerificationSheet<void>(
    context: context,
    child: const _SelfieVerificationBody(),
  );
}

class _SelfieVerificationBody extends StatefulWidget {
  const _SelfieVerificationBody();

  @override
  State<_SelfieVerificationBody> createState() =>
      _SelfieVerificationBodyState();
}

class _SelfieVerificationBodyState extends State<_SelfieVerificationBody> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _picker = ImagePicker();

  String? _pendingOtp;
  String? _pendingPhone;
  bool _phoneVerified = false;
  bool _busy = false;
  File? _selfie;
  String _status = '';
  bool _statusError = false;

  late final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      enableClassification: true,
      enableLandmarks: false,
      enableContours: false,
    ),
  );

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _faceDetector.close();
    super.dispose();
  }

  void _setStatus(String msg, {bool error = false}) {
    setState(() {
      _status = msg;
      _statusError = error;
    });
  }

  String? _normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) return '+91$digits';
    if (digits.length == 12 && digits.startsWith('91')) return '+$digits';
    if (raw.trim().startsWith('+') && digits.length >= 10) return '+$digits';
    return null;
  }

  /// Structured for Firebase Auth Phone OTP — currently local zero-cost OTP.
  Future<void> _sendPhoneOtp() async {
    final phone = _normalizePhone(_phoneCtrl.text);
    if (phone == null) {
      _setStatus('Enter a valid 10-digit Indian mobile number.', error: true);
      return;
    }

    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 450));

    // TODO(firebase): replace with FirebaseAuth.verifyPhoneNumber(...)
    final otp = VerificationHelpers.generateOtp();
    setState(() {
      _pendingOtp = otp;
      _pendingPhone = phone;
      _busy = false;
    });
    _setStatus('OTP sent to $phone (demo code: $otp).');
  }

  Future<void> _confirmPhoneOtp() async {
    final entered = _otpCtrl.text.trim();
    if (_pendingOtp == null || entered != _pendingOtp) {
      _setStatus('Invalid phone OTP.', error: true);
      return;
    }
    setState(() {
      _phoneVerified = true;
      _status = 'Phone verified. Next: capture a live selfie (camera only).';
      _statusError = false;
    });
  }

  Future<void> _captureAndValidateSelfie() async {
    if (!_phoneVerified) {
      _setStatus('Verify your phone with OTP first.', error: true);
      return;
    }

    try {
      // Camera-only — gallery disabled to block downloaded fake selfies.
      final shot = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 90,
        maxWidth: 1600,
      );
      if (shot == null) return;

      setState(() {
        _busy = true;
        _selfie = File(shot.path);
      });
      _setStatus('Checking for a real face with eyes open…');

      final input = InputImage.fromFilePath(shot.path);
      final faces = await _faceDetector.processImage(input);

      if (faces.length != 1) {
        _setStatus(
          faces.isEmpty
              ? 'No face detected. Hold the phone steady and retake.'
              : 'Multiple faces detected. Only you should be in frame.',
          error: true,
        );
        setState(() => _busy = false);
        return;
      }

      final face = faces.first;
      final left = face.leftEyeOpenProbability;
      final right = face.rightEyeOpenProbability;
      if (left == null ||
          right == null ||
          left <= 0.5 ||
          right <= 0.5) {
        _setStatus(
          'Eyes must be open (live check). Look at the camera and retake.',
          error: true,
        );
        setState(() => _busy = false);
        return;
      }

      if (!mounted) return;
      final masked = _maskPhone(_pendingPhone!);
      context.read<AppState>().completePhoneSelfieVerification(
            phoneMasked: masked,
          );
      setState(() => _busy = false);
      Navigator.of(context).pop();
    } catch (e) {
      _setStatus('Camera / face check failed: $e', error: true);
      setState(() => _busy = false);
    }
  }

  String _maskPhone(String phone) {
    final d = phone.replaceAll(RegExp(r'\D'), '');
    if (d.length < 4) return phone;
    final last4 = d.substring(d.length - 4);
    return '+91 XXXXXX$last4';
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const VerificationSheetHeader(
            title: 'Phone & Live Selfie',
            subtitle:
                'OTP your number, then capture a camera-only selfie. Gallery uploads are blocked. Eyes must be open.',
          ),
          const SizedBox(height: 18),
          if (!_phoneVerified) ...[
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Mobile number',
                hintText: '10-digit Indian number',
                prefixText: '+91 ',
              ),
            ),
            if (_pendingOtp != null) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _otpCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: '6-digit OTP',
                  counterText: '',
                ),
              ),
            ],
            VerificationStatusBanner(message: _status, isError: _statusError),
            const SizedBox(height: 18),
            VerificationPrimaryButton(
              label: _pendingOtp == null ? 'Send phone OTP' : 'Confirm OTP',
              loading: _busy,
              onPressed:
                  _pendingOtp == null ? _sendPhoneOtp : _confirmPhoneOtp,
            ),
          ] else ...[
            if (_selfie != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.lg),
                child: Image.file(
                  _selfie!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            VerificationStatusBanner(message: _status, isError: _statusError),
            const SizedBox(height: 18),
            VerificationPrimaryButton(
              label: 'Capture live selfie',
              loading: _busy,
              onPressed: _captureAndValidateSelfie,
            ),
            const SizedBox(height: 8),
            Text(
              'Camera only · 1 face · both eyes open (> 0.5)',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}
