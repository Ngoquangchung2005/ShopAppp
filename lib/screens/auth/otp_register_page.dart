import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../widgets/gradient_button.dart';

class OtpRegisterPage extends StatefulWidget {
  final String email;
  final String password;
  final String phoneNumber;
  final String verificationId;

  const OtpRegisterPage({
    super.key,
    required this.email,
    required this.password,
    required this.phoneNumber,
    required this.verificationId,
  });

  @override
  State<OtpRegisterPage> createState() => _OtpRegisterPageState();
}

class _OtpRegisterPageState extends State<OtpRegisterPage> {
  final _codeController = TextEditingController();
  final _authService = AuthService();
  bool _loading = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = _codeController.text.trim();
    if (code.length < 6) {
      _showSnack('Nhap ma OTP 6 chu so');
      return;
    }

    setState(() => _loading = true);
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: widget.verificationId,
        smsCode: code,
      );

      await _authService.signInWithPhoneCredential(credential);
      await _authService.linkEmailPassword(
        email: widget.email,
        password: widget.password,
      );
      await _authService.sendEmailVerification();

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final navigator = Navigator.of(context);
      navigator.popUntil((route) => route.isFirst);
      messenger.showSnackBar(
        const SnackBar(content: Text('Dang ky OTP thanh cong.')),
      );
    } on FirebaseAuthException catch (e) {
      _showSnack(e.message ?? 'Xac minh OTP that bai');
    } catch (_) {
      _showSnack('Co loi xay ra khi xac minh OTP.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nhap ma OTP')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Xac minh so dien thoai',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text('So nhan OTP: ${widget.phoneNumber}'),
            const SizedBox(height: 20),
            TextField(
              controller: _codeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Ma OTP',
                hintText: 'Nhap 6 chu so',
                prefixIcon: Icon(Icons.password_outlined),
              ),
            ),
            const SizedBox(height: 24),
            GradientButton(
              text: _loading ? 'Dang xac minh...' : 'Xac minh va tao tai khoan',
              onPressed: _loading ? null : _verify,
            ),
          ],
        ),
      ),
    );
  }
}
