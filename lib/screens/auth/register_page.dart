import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gradient_button.dart';
import 'otp_register_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _phoneController = TextEditingController(text: '+84');
  final _authService = AuthService();

  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final phone = _phoneController.text.trim();

    try {
      await _authService.startPhoneVerification(
        phoneNumber: phone,
        verificationCompleted: (credential) async {
          try {
            await _authService.signInWithPhoneCredential(credential);
            await _authService.linkEmailPassword(
              email: email,
              password: password,
            );
            await _authService.sendEmailVerification();
            if (!mounted) return;
            final messenger = ScaffoldMessenger.of(context);
            final navigator = Navigator.of(context);
            navigator.popUntil((route) => route.isFirst);
            messenger.showSnackBar(
              const SnackBar(
                content: Text('Đăng ký thành công .Bạn có thể đăng nhập ngay.'),
              ),
            );
          } on FirebaseAuthException catch (e) {
            _showSnack(e.message ?? 'Liên kết OTP thật bại');
          }
        },
        verificationFailed: (error) {
          _showSnack(error.message ?? 'Khong gui duoc OTP');
        },
        codeSent: (verificationId, resendToken) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OtpRegisterPage(
                email: email,
                password: password,
                phoneNumber: phone,
                verificationId: verificationId,
              ),
            ),
          );
        },
      );
    } on FirebaseAuthException catch (e) {
      _showSnack(e.message ?? 'Khong gui duoc OTP');
    } catch (_) {
      _showSnack('Co loi xay ra khi gui OTP.');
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
      appBar: AppBar(title: const Text('Dang ky tai khoan')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tao tai khoan admin',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Nhap email, mat khau va so dien thoai de dang ky bang OTP.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) return 'Nhap email';
                        if (!text.contains('@')) return 'Email khong hop le';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Mat khau',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) {
                        final text = value ?? '';
                        if (text.length < 6) {
                          return 'Mat khau toi thieu 6 ky tu';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: _obscureConfirm,
                      decoration: InputDecoration(
                        labelText: 'Nhap lai mat khau',
                        prefixIcon: const Icon(Icons.lock_reset_outlined),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscureConfirm = !_obscureConfirm,
                          ),
                          icon: Icon(
                            _obscureConfirm
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value != _passwordController.text) {
                          return 'Mat khau xac nhan khong trung';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'So dien thoai nhan OTP',
                        hintText: '+84901234567',
                        prefixIcon: Icon(Icons.phone_iphone_outlined),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.length < 10 || !text.startsWith('+')) {
                          return 'Nhap so dien thoai dung dinh dang quoc te, vd +84...';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    GradientButton(
                      text: _loading ? 'Dang gui OTP...' : 'Gui OTP dang ky',
                      icon: Icons.sms_outlined,
                      onPressed: _loading ? null : _sendOtp,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Meo: Ban nen test OTP bang thiet bi Android that de de nhan ma xac minh.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
