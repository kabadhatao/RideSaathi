import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/verification_helpers.dart';
import 'verification_sheet_shell.dart';

Future<void> showWorkEmailVerificationSheet(BuildContext context) {
  return showVerificationSheet<void>(
    context: context,
    child: const _WorkEmailSheetBody(),
  );
}

class _WorkEmailSheetBody extends StatefulWidget {
  const _WorkEmailSheetBody();

  @override
  State<_WorkEmailSheetBody> createState() => _WorkEmailSheetBodyState();
}

class _WorkEmailSheetBodyState extends State<_WorkEmailSheetBody> {
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  String? _pendingOtp;
  String? _pendingEmail;
  bool _otpSent = false;
  bool _busy = false;
  String _status = '';
  bool _statusError = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  void _setStatus(String msg, {bool error = false}) {
    setState(() {
      _status = msg;
      _statusError = error;
    });
  }

  Future<void> _sendOtp() async {
    final email = _emailCtrl.text.trim();
    if (!VerificationHelpers.isAllowedWorkOrCollegeEmail(email)) {
      _setStatus(
        'Use a work/college email (.edu.in / .ac.in / company domain). '
        'Gmail, Yahoo, Outlook, Hotmail & Rediffmail are blocked.',
        error: true,
      );
      return;
    }

    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 450));

    // Zero-cost local OTP. Swap this block for Firebase / SMTP later.
    final otp = VerificationHelpers.generateOtp();
    setState(() {
      _pendingOtp = otp;
      _pendingEmail = email.toLowerCase();
      _otpSent = true;
      _busy = false;
    });
    _setStatus(
      'OTP sent to $email (demo code: $otp). Enter it below to verify.',
    );
  }

  Future<void> _verifyOtp() async {
    final entered = _otpCtrl.text.trim();
    if (_pendingOtp == null || _pendingEmail == null) {
      _setStatus('Send an OTP first.', error: true);
      return;
    }
    if (entered.length != 6 || entered != _pendingOtp) {
      _setStatus('Invalid OTP. Check the 6-digit code and try again.', error: true);
      return;
    }

    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    context.read<AppState>().completeWorkEmailVerification(_pendingEmail!);
    setState(() => _busy = false);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const VerificationSheetHeader(
            title: 'Work / College Email',
            subtitle:
                'Corporate or campus domains only — free public inboxes are blocked to stop fake accounts.',
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            enabled: !_otpSent,
            decoration: const InputDecoration(
              labelText: 'Work or college email',
              hintText: 'you@company.com / you@college.edu.in',
            ),
          ),
          if (_otpSent) ...[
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
            label: _otpSent ? 'Verify email' : 'Send OTP',
            loading: _busy,
            onPressed: _otpSent ? _verifyOtp : _sendOtp,
          ),
          if (_otpSent)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _otpSent = false;
                        _pendingOtp = null;
                        _otpCtrl.clear();
                        _status = '';
                      }),
              child: const Text('Change email',
                  style: TextStyle(color: AppColors.muted)),
            ),
        ],
      ),
    );
  }
}
