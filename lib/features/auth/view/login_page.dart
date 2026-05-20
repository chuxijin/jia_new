import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:jia/core/auth/auth_repository.dart';
import 'package:jia/core/ui/snackbar_service.dart';
import 'package:jia/features/auth/cubit/auth_cubit.dart';
import 'package:jia/features/auth/cubit/auth_state.dart';

/// 登录页面
class LoginPage extends StatefulWidget {
  /// 创建页面
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _captchaController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  // 验证码
  CaptchaResult? _captcha;
  bool _captchaLoading = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadCaptcha());
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _captchaController.dispose();
    super.dispose();
  }

  Future<void> _loadCaptcha() async {
    setState(() => _captchaLoading = true);
    final captcha = await context.read<AuthCubit>().getCaptcha();
    if (mounted) {
      setState(() {
        _captcha = captcha;
        _captchaLoading = false;
        _captchaController.clear();
      });
    }
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    await context.read<AuthCubit>().login(
      username: _usernameController.text.trim(),
      password: _passwordController.text,
      uuid: _captcha?.uuid,
      captcha: _captchaController.text.trim(),
    );

    if (mounted) {
      setState(() => _isLoading = false);
      // 登录失败刷新验证码
      if (context.read<AuthCubit>().state.status != AuthStatus.authenticated) {
        unawaited(_loadCaptcha());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (p, c) =>
          c.errorMessage != null && c.errorMessage!.isNotEmpty,
      listener: (context, state) {
        showSnackbar(
          SnackbarMessage.error(
            title: '登录失败',
            description: state.errorMessage,
          ),
          clearIfQueue: true,
        );
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Logo
                    Icon(
                      Icons.home_rounded,
                      size: 80,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '家',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '登录以同步您的数据',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colorScheme.outline,
                      ),
                    ),
                    const SizedBox(height: 48),

                    // 用户名
                    TextFormField(
                      controller: _usernameController,
                      decoration: const InputDecoration(
                        labelText: '用户名',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return '请输入用户名';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // 密码
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: '密码',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () {
                            setState(
                              () => _obscurePassword = !_obscurePassword,
                            );
                          },
                        ),
                      ),
                      textInputAction: _captcha?.isEnabled ?? false
                          ? TextInputAction.next
                          : TextInputAction.done,
                      onFieldSubmitted: _captcha?.isEnabled ?? false
                          ? null
                          : (_) => unawaited(_handleLogin()),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return '请输入密码';
                        }
                        return null;
                      },
                    ),

                    // 验证码（如果启用）
                    if (_captcha?.isEnabled ?? false) ...[
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 验证码输入框
                          Expanded(
                            child: TextFormField(
                              controller: _captchaController,
                              decoration: const InputDecoration(
                                labelText: '验证码',
                                prefixIcon: Icon(Icons.security),
                              ),
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) =>
                                  unawaited(_handleLogin()),
                              validator: (value) {
                                if ((_captcha?.isEnabled ?? false) &&
                                    (value == null || value.trim().isEmpty)) {
                                  return '请输入验证码';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          // 验证码图片
                          GestureDetector(
                            onTap: _captchaLoading
                                ? null
                                : () => unawaited(_loadCaptcha()),
                            child: Container(
                              width: 130,
                              height: 56,
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: _captchaLoading
                                  ? const Center(
                                      child: SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    )
                                  : _captcha?.image.isNotEmpty ?? false
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.memory(
                                        base64Decode(
                                          _captcha!.image.replaceFirst(
                                            RegExp(r'data:image/\w+;base64,'),
                                            '',
                                          ),
                                        ),
                                        fit: BoxFit.contain,
                                      ),
                                    )
                                  : Center(
                                      child: Icon(
                                        Icons.refresh,
                                        color: colorScheme.outline,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 32),

                    // 登录按钮
                    FilledButton(
                      onPressed: _isLoading
                          ? null
                          : () => unawaited(_handleLogin()),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isLoading
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colorScheme.onPrimary,
                              ),
                            )
                          : const Text('登录'),
                    ),
                    const SizedBox(height: 16),

                    // 跳过登录（离线模式）
                    TextButton(
                      onPressed: () {
                        // TODO(offline): 实现离线模式
                      },
                      child: Text(
                        '离线使用',
                        style: TextStyle(color: colorScheme.outline),
                      ),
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
