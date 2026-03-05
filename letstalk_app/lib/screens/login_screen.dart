import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  final ValueChanged<String> onSubmit;

  const LoginScreen({super.key, required this.onSubmit});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final nickname = _controller.text.trim();
    if (nickname.isEmpty) {
      setState(() => _error = '닉네임을 입력해주세요.');
      return;
    }
    widget.onSubmit(nickname);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              Text('어르신, 대화명을 입력해주세요', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Text('닉네임은 앱 재실행 후에도 유지됩니다.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.textSecondaryLight)),
              const SizedBox(height: 28),
              TextField(
                controller: _controller,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  hintText: '예: 홍길동',
                  errorText: _error,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submit,
                  child: const Text('입장하기'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
