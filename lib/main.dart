import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const LelushApp());
}

Future<bool> _showBackConfirmation(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmText,
}) async {
  final bool? shouldProceed = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        backgroundColor: const Color(0xFF1A2B47),
        title: Text(title, style: const TextStyle(color: LoginPage._textMain)),
        content: Text(
          message,
          style: const TextStyle(color: LoginPage._textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(
              'Bekor qilish',
              style: TextStyle(color: LoginPage._textMuted),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: LoginPage._accent,
              foregroundColor: const Color(0xFF082038),
            ),
            child: Text(confirmText),
          ),
        ],
      );
    },
  );

  return shouldProceed ?? false;
}

String _ensureUzPhonePrefix(String input) {
  final String digits = input.replaceAll(RegExp(r'\D'), '');
  String rest = digits;
  if (rest.startsWith('998')) {
    rest = rest.substring(3);
  }
  if (rest.length > 9) {
    rest = rest.substring(0, 9);
  }
  return '+998 $rest';
}

const List<String> _clientNavLabels = <String>[
  'Home',
  'Chat',
  'Zakaz',
  'Profile',
];

const List<IconData> _clientNavIcons = <IconData>[
  Icons.home_rounded,
  Icons.chat_bubble_outline_rounded,
  Icons.add_box_outlined,
  Icons.person_outline_rounded,
];

Widget _buildClientBottomNavBar(
  BuildContext context, {
  required String active,
  required String clientId,
  required String clientName,
}) {
  return _BottomNavBar(
    active: active,
    labels: _clientNavLabels,
    icons: _clientNavIcons,
    onTap: (int index) {
      final String target = _clientNavLabels[index];
      if (target == active) {
        return;
      }

      final UserAccount? account = SessionStore.currentUser.value;
      if (index == 0) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                ClientHomePage(clientId: clientId, clientName: clientName),
          ),
        );
      } else if (index == 1) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                ClientChatsPage(clientId: clientId, clientName: clientName),
          ),
        );
      } else if (index == 2) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CreateOrderPage(
              clientId: clientId,
              clientName: clientName,
              city: account?.city ?? 'Toshkent',
            ),
          ),
        );
      } else if (index == 3 && account != null) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => ClientProfilePage(account: account)),
        );
      }
    },
  );
}

const List<String> _professionalNavLabels = <String>[
  'Home',
  'Chat',
  'Smeta',
  'Profile',
];

const List<IconData> _professionalNavIcons = <IconData>[
  Icons.home_rounded,
  Icons.chat_bubble_outline_rounded,
  Icons.assignment_outlined,
  Icons.person_outline_rounded,
];

Widget _buildProfessionalBottomNavBar(
  BuildContext context, {
  required String active,
  required String professionalId,
  required String professionalName,
}) {
  final ValueNotifier<int> unreadNotifier =
      LocalChatStore.unreadCountNotifierForProfessional(professionalId);
  return ValueListenableBuilder<int>(
    valueListenable: unreadNotifier,
    builder: (BuildContext context, int unreadCount, _) {
      final Set<String> badges = unreadCount > 0
          ? const <String>{'Chat', 'Profile'}
          : const <String>{};
      return _BottomNavBar(
        active: active,
        labels: _professionalNavLabels,
        icons: _professionalNavIcons,
        badgeLabels: badges,
        onTap: (int index) {
          final String target = _professionalNavLabels[index];
          if (target == active) {
            return;
          }

          if (index == 0) {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProfessionalOrdersPage(
                  professionalId: professionalId,
                  professionalName: professionalName,
                ),
              ),
            );
          } else if (index == 1) {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProfessionalChatsPage(
                  professionalId: professionalId,
                  professionalName: professionalName,
                ),
              ),
            );
          } else if (index == 2) {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SmetaCalculatorPage(
                  professionalId: professionalId,
                  professionalName: professionalName,
                ),
              ),
            );
          } else if (index == 3) {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProfessionalProfilePage(
                  professionalId: professionalId,
                  professionalName: professionalName,
                ),
              ),
            );
          }
        },
      );
    },
  );
}

class LelushApp extends StatelessWidget {
  const LelushApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Lelush',
      theme: ThemeData(
        useMaterial3: true,
        textTheme: GoogleFonts.exo2TextTheme(),
      ),
      home: const AppBootstrap(),
    );
  }
}

class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key});

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  late final Future<UserAccount?> _sessionFuture;

  @override
  void initState() {
    super.initState();
    _sessionFuture = _initialize();
  }

  Future<UserAccount?> _initialize() async {
    await MarketplaceStore.loadOrders();
    await MarketplaceStore.loadProfessionals();
    final UserAccount? session = await LocalAuthService.getSessionUser();
    if (session != null && session.role == RegisterType.professional) {
      SessionStore.setUser(session);
      MarketplaceStore.registerProfessional(
        profileId: session.id,
        name: session.firstName,
        speciality: session.speciality ?? 'Usta',
        city: session.city,
        experienceYears: session.experienceYears ?? 0,
      );
    }
    if (session != null && session.role == RegisterType.client) {
      SessionStore.setUser(session);
    }
    return session;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserAccount?>(
      future: _sessionFuture,
      builder: (BuildContext context, AsyncSnapshot<UserAccount?> snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: Color(0xFF0A1730),
            body: Center(
              child: CircularProgressIndicator(color: LoginPage._accent),
            ),
          );
        }

        final UserAccount? sessionUser = snapshot.data;
        if (sessionUser == null) {
          return const LoginPage();
        }

        if (sessionUser.role == RegisterType.professional) {
          return ProfessionalOrdersPage(
            professionalId: sessionUser.id,
            professionalName: sessionUser.firstName,
          );
        }

        return ClientHomePage(
          clientId: sessionUser.id,
          clientName: sessionUser.firstName,
        );
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  static const Color _card = Color(0x132D5A74);
  static const Color _line = Color(0x334DA3B0);
  static const Color _textMain = Color(0xFFE8F3F5);
  static const Color _textMuted = Color(0xFF8FA8B8);
  static const Color _accent = Color(0xFF68D7C6);

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _phoneController.text = '+998 ';
  }

  void _onPhoneChanged(String _) {
    final String fixed = _ensureUzPhonePrefix(_phoneController.text);
    if (_phoneController.text == fixed) {
      return;
    }
    _phoneController.value = TextEditingValue(
      text: fixed,
      selection: TextSelection.collapsed(offset: fixed.length),
    );
  }

  Future<bool> _onWillPop(BuildContext context) {
    return _showBackConfirmation(
      context,
      title: 'Ilovadan chiqish',
      message: 'Rostdan ham ilovadan chiqmoqchimisiz?',
      confirmText: 'Chiqish',
    );
  }

  Future<void> _submitLogin() async {
    if (_isSubmitting) {
      return;
    }

    final String phone = _phoneController.text.trim();
    final String password = _passwordController.text.trim();
    if (phone.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Telefon va parolni kiriting')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final UserAccount account = await LocalAuthService.login(
        phone: phone,
        password: password,
      );

      SessionStore.setUser(account);

      if (!mounted) {
        return;
      }

      if (account.role == RegisterType.professional) {
        MarketplaceStore.registerProfessional(
          profileId: account.id,
          name: account.firstName,
          speciality: account.speciality ?? 'Usta',
          city: account.city,
          experienceYears: account.experienceYears ?? 0,
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ProfessionalOrdersPage(
              professionalId: account.id,
              professionalName: account.firstName,
            ),
          ),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ClientHomePage(
              clientId: account.id,
              clientName: account.firstName,
            ),
          ),
        );
      }
    } on AuthException catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _showForgotPasswordDialog() {
    final TextEditingController newPasswordController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A2B47),
          title: const Text('Parolni tiklash', style: TextStyle(color: LoginPage._textMain)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Yangi parolni kiriting. Telefon raqamingiz orqali parolingiz o\'zgaradi.', style: TextStyle(color: LoginPage._textMuted)),
              const SizedBox(height: 16),
              _InputField(
                controller: newPasswordController,
                hint: 'Yangi parol',
                icon: Icons.lock_outline,
                obscureText: true,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Bekor qilish', style: TextStyle(color: LoginPage._textMuted)),
            ),
            FilledButton(
              onPressed: () async {
                final String phone = _phoneController.text.trim();
                final String newPassword = newPasswordController.text.trim();
                if (phone.isEmpty || newPassword.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Telefon va yangi parolni kiriting')),
                  );
                  return;
                }
                try {
                  await LocalAuthService.updatePassword(phone: phone, newPassword: newPassword);
                  if (context.mounted) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Parol muvaffaqiyatli o\'zgartirildi')),
                    );
                  }
                } on AuthException catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(e.message)),
                    );
                  }
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: LoginPage._accent,
                foregroundColor: const Color(0xFF082038),
              ),
              child: const Text('Saqlash'),
            ),
          ],
        );
      },
    );
  }

  void _submitGoogleLogin() {
    final TextEditingController googleAccountController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A2B47),
          title: const Text('Google orqali kirish', style: TextStyle(color: LoginPage._textMain)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Profilingizga biriktirilgan Google hisob nomini kiriting.', style: TextStyle(color: LoginPage._textMuted)),
              const SizedBox(height: 16),
              _InputField(
                controller: googleAccountController,
                hint: 'Google hisob',
                icon: Icons.email_outlined,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Bekor qilish', style: TextStyle(color: LoginPage._textMuted)),
            ),
            FilledButton(
              onPressed: () async {
                final String googleAccount = googleAccountController.text.trim();
                if (googleAccount.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Google hisobni kiriting')),
                  );
                  return;
                }
                try {
                  final UserAccount account = await LocalAuthService.loginWithGoogle(googleAccount: googleAccount);
                  SessionStore.setUser(account);
                  if (context.mounted) {
                    Navigator.of(ctx).pop();
                    if (account.role == RegisterType.professional) {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => ProfessionalOrdersPage(
                            professionalId: account.id,
                            professionalName: account.firstName,
                          ),
                        ),
                      );
                    } else {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => ClientHomePage(
                            clientId: account.id,
                            clientName: account.firstName,
                          ),
                        ),
                      );
                    }
                  }
                } on AuthException catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(e.message)),
                    );
                  }
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: LoginPage._accent,
                foregroundColor: const Color(0xFF082038),
              ),
              child: const Text('Kirish'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (didPop) {
          return;
        }

        final bool shouldPop = await _onWillPop(context);
        if (context.mounted && shouldPop) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(child: Image.asset('jj.jpg', fit: BoxFit.cover)),
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xC0081A37), Color(0xE0031029)],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            color: const Color(0xFF24395B),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          clipBehavior: Clip.hardEdge,
                          child: Image.asset(
                            'mm.jpg',
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Lelush',
                          style: TextStyle(
                            fontSize: 44,
                            height: 1,
                            fontWeight: FontWeight.w700,
                            color: LoginPage._textMain,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Qurilish loyihalaringizni boshqarish uchun tizimga kiring',
                          style: TextStyle(
                            color: LoginPage._textMuted,
                            fontSize: 18,
                            height: 1.35,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 30),
                        const Text(
                          'Telefon raqam',
                          style: TextStyle(
                            color: LoginPage._textMain,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _InputField(
                          controller: _phoneController,
                          hint: '90 123 45 67',
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          onChanged: _onPhoneChanged,
                        ),
                        const SizedBox(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Parol',
                              style: TextStyle(
                                color: LoginPage._textMain,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            GestureDetector(
                              onTap: _showForgotPasswordDialog,
                              child: const Text(
                                'Unutdingizmi?',
                                style: TextStyle(
                                  color: LoginPage._accent,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _InputField(
                          controller: _passwordController,
                          hint: 'Parolingizni kiriting',
                          icon: Icons.lock_outline,
                          obscureText: true,
                        ),
                        const SizedBox(height: 36),
                        SizedBox(
                          height: 52,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF3B5375),
                              foregroundColor: LoginPage._textMain,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            onPressed: _isSubmitting ? null : _submitLogin,
                            child: _isSubmitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: LoginPage._textMain,
                                    ),
                                  )
                                : const Text(
                                    'Kirish',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 30),
                        Row(
                          children: [
                            const Expanded(
                              child: Divider(color: LoginPage._line),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                'yoki davom eting',
                                style: TextStyle(
                                  color: LoginPage._textMuted.withValues(
                                    alpha: 0.8,
                                  ),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const Expanded(
                              child: Divider(color: LoginPage._line),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: _SocialButton(
                                iconText: 'G',
                                label: 'Google',
                                iconColor: const Color(0xFF4FA5FF),
                                onTap: _submitGoogleLogin,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _SocialButton(
                                iconText: 'WK',
                                label: 'WK',
                                iconColor: LoginPage._accent,
                                onTap: () {},
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 34),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              "Hisobingiz yo'qmi? ",
                              style: TextStyle(
                                color: LoginPage._textMuted,
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const RegisterPage(),
                                  ),
                                );
                              },
                              child: Text(
                                'Ro\'yxatdan o\'ting',
                                style: TextStyle(
                                  color: LoginPage._accent.withValues(
                                    alpha: 0.9,
                                  ),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleSwitcher extends StatelessWidget {
  const _RoleSwitcher({required this.selected, required this.onChanged});

  final RegisterType selected;
  final ValueChanged<RegisterType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: LoginPage._card.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LoginPage._line),
      ),
      child: Row(
        children: [
          Expanded(
            child: _RoleChip(
              label: 'Client',
              isSelected: selected == RegisterType.client,
              onTap: () => onChanged(RegisterType.client),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _RoleChip(
              label: 'Professional',
              isSelected: selected == RegisterType.professional,
              onTap: () => onChanged(RegisterType.professional),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF3D536F) : const Color(0x00000000),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? LoginPage._textMain : LoginPage._textMuted,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _LabeledInput extends StatelessWidget {
  const _LabeledInput({
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.maxLines = 1,
    this.validator,
    this.onChanged,
  });

  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final int maxLines;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: LoginPage._textMain,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        _InputField(
          controller: controller,
          hint: hint,
          icon: icon,
          keyboardType: keyboardType,
          obscureText: obscureText,
          maxLines: maxLines,
          validator: validator,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _CityDropdown extends StatelessWidget {
  const _CityDropdown({
    required this.value,
    required this.cities,
    required this.onChanged,
    this.validator,
  });

  final String? value;
  final List<String> cities;
  final ValueChanged<String?> onChanged;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      dropdownColor: const Color(0xFF24395B),
      iconEnabledColor: LoginPage._textMuted,
      style: const TextStyle(
        color: LoginPage._textMain,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: 'Shaharni tanlang',
        hintStyle: const TextStyle(color: LoginPage._textMuted),
        filled: true,
        fillColor: LoginPage._card,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LoginPage._line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LoginPage._accent),
        ),
      ),
      items: cities
          .map(
            (city) => DropdownMenuItem<String>(value: city, child: Text(city)),
          )
          .toList(),
      validator: validator,
      onChanged: onChanged,
    );
  }
}

class _SpecialityDropdown extends StatelessWidget {
  const _SpecialityDropdown({
    required this.value,
    required this.options,
    required this.onChanged,
    this.validator,
  });

  final String? value;
  final List<String> options;
  final ValueChanged<String?> onChanged;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      dropdownColor: const Color(0xFF24395B),
      iconEnabledColor: LoginPage._textMuted,
      style: const TextStyle(
        color: LoginPage._textMain,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: 'Yo\'nalishni tanlang',
        hintStyle: const TextStyle(color: LoginPage._textMuted),
        filled: true,
        fillColor: LoginPage._card,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LoginPage._line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LoginPage._accent),
        ),
      ),
      items: options
          .map(
            (String item) =>
                DropdownMenuItem<String>(value: item, child: Text(item)),
          )
          .toList(),
      validator: validator,
      onChanged: onChanged,
    );
  }
}

class _InputField extends StatefulWidget {
  const _InputField({
    required this.hint,
    required this.icon,
    this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.maxLines = 1,
    this.validator,
    this.onChanged,
  });

  final TextEditingController? controller;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final int maxLines;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  @override
  State<_InputField> createState() => _InputFieldState();
}

class _InputFieldState extends State<_InputField> {
  late bool _obscureNow;

  @override
  void initState() {
    super.initState();
    _obscureNow = widget.obscureText;
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      keyboardType: widget.keyboardType,
      obscureText: _obscureNow,
      maxLines: widget.maxLines,
      validator: widget.validator,
      onChanged: widget.onChanged,
      style: const TextStyle(
        color: LoginPage._textMain,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: const TextStyle(
          color: LoginPage._textMuted,
          fontWeight: FontWeight.w500,
        ),
        prefixIcon: Icon(widget.icon, color: LoginPage._textMain),
        suffixIcon: widget.obscureText
            ? IconButton(
                onPressed: () {
                  setState(() {
                    _obscureNow = !_obscureNow;
                  });
                },
                icon: Icon(
                  _obscureNow ? Icons.visibility_off : Icons.visibility,
                  color: LoginPage._textMuted,
                ),
              )
            : null,
        filled: true,
        fillColor: LoginPage._card,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LoginPage._line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LoginPage._accent),
        ),
      ),
    );
  }
}

class RegisterApiService {
  static const String _registerUrl = String.fromEnvironment('REGISTER_API_URL');
  static Map<String, dynamic>? lastPayload;

  static void reset() {
    lastPayload = null;
  }

  static Future<void> register(Map<String, dynamic> payload) async {
    lastPayload = Map<String, dynamic>.from(payload);

    if (_registerUrl.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 700));
      debugPrint('REGISTER PAYLOAD => ${jsonEncode(payload)}');
      return;
    }

    final http.Response response = await http.post(
      Uri.parse(_registerUrl),
      headers: const <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    String message = 'Ro\'yxatdan o\'tishda xatolik yuz berdi';
    final Map<String, String> fieldErrors = <String, String>{};

    try {
      final dynamic body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) {
        final dynamic msg = body['message'];
        if (msg is String && msg.trim().isNotEmpty) {
          message = msg;
        }

        final dynamic errors = body['errors'];
        if (errors is Map<String, dynamic>) {
          errors.forEach((String key, dynamic value) {
            if (value is String && value.trim().isNotEmpty) {
              fieldErrors[key] = value;
            } else if (value is List && value.isNotEmpty) {
              final dynamic first = value.first;
              if (first is String && first.trim().isNotEmpty) {
                fieldErrors[key] = first;
              }
            }
          });
        }
      }
    } catch (_) {
      // Keep default message when response body is not JSON.
    }

    throw RegisterSubmissionException(
      message: message,
      fieldErrors: fieldErrors,
    );
  }
}

class RegisterSubmissionException implements Exception {
  RegisterSubmissionException({
    required this.message,
    this.fieldErrors = const <String, String>{},
  });

  final String message;
  final Map<String, String> fieldErrors;
}

class AuthException implements Exception {
  AuthException(this.message);

  final String message;
}

class UserAccount {
  const UserAccount({
    required this.id,
    required this.role,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.password,
    required this.city,
    this.speciality,
    this.experienceYears,
    this.serviceArea,
    this.about,
    this.avatarBase64,
    this.googleAccount,
  });

  final String id;
  final RegisterType role;
  final String firstName;
  final String lastName;
  final String phone;
  final String password;
  final String city;
  final String? speciality;
  final int? experienceYears;
  final String? serviceArea;
  final String? about;
  final String? avatarBase64;
  final String? googleAccount;

  UserAccount copyWith({
    String? firstName,
    String? lastName,
    String? phone,
    String? password,
    String? city,
    String? speciality,
    int? experienceYears,
    String? serviceArea,
    String? about,
    String? avatarBase64,
    String? googleAccount,
  }) {
    return UserAccount(
      id: id,
      role: role,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phone: phone ?? this.phone,
      password: password ?? this.password,
      city: city ?? this.city,
      speciality: speciality ?? this.speciality,
      experienceYears: experienceYears ?? this.experienceYears,
      serviceArea: serviceArea ?? this.serviceArea,
      about: about ?? this.about,
      avatarBase64: avatarBase64 ?? this.avatarBase64,
      googleAccount: googleAccount ?? this.googleAccount,
    );
  }

  factory UserAccount.fromJson(Map<String, dynamic> json) {
    final String role = (json['role'] as String?) ?? 'client';
    return UserAccount(
      id: (json['id'] as String?) ?? '',
      role: role == 'professional'
          ? RegisterType.professional
          : RegisterType.client,
      firstName: (json['firstName'] as String?) ?? '',
      lastName: (json['lastName'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      password: (json['password'] as String?) ?? '',
      city: (json['city'] as String?) ?? '',
      speciality: json['speciality'] as String?,
      experienceYears: json['experienceYears'] is int
          ? json['experienceYears'] as int
          : int.tryParse('${json['experienceYears'] ?? ''}'),
      serviceArea: json['serviceArea'] as String?,
      about: json['about'] as String?,
      avatarBase64: json['avatarBase64'] as String?,
      googleAccount: json['googleAccount'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'role': role == RegisterType.professional ? 'professional' : 'client',
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
      'password': password,
      'city': city,
      'speciality': speciality,
      'experienceYears': experienceYears,
      'serviceArea': serviceArea,
      'about': about,
      'avatarBase64': avatarBase64,
      'googleAccount': googleAccount,
    };
  }
}

class LocalAuthService {
  static const String _usersKey = 'lelush_users';
  static const String _sessionKey = 'lelush_session_user_id';

  static String normalizePhone(String input) {
    final String digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 9) {
      return '+998$digits';
    }

    if (digits.length == 12 && digits.startsWith('998')) {
      return '+$digits';
    }

    return input.trim();
  }

  static Future<List<UserAccount>> loadUsers() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String raw = prefs.getString(_usersKey) ?? '';
    if (raw.isEmpty) {
      return <UserAccount>[];
    }

    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(UserAccount.fromJson)
        .toList();
  }

  static Future<void> _saveUsers(List<UserAccount> users) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String payload = jsonEncode(
      users.map((UserAccount user) => user.toJson()).toList(),
    );
    await prefs.setString(_usersKey, payload);
  }

  static Future<UserAccount> registerUser({
    required RegisterType role,
    required String firstName,
    required String lastName,
    required String phone,
    required String password,
    required String city,
    String? speciality,
    int? experienceYears,
    String? serviceArea,
    String? about,
  }) async {
    final List<UserAccount> users = await loadUsers();
    final String normalizedPhone = normalizePhone(phone);
    final bool exists = users.any((UserAccount user) {
      return user.phone == normalizedPhone;
    });
    if (exists) {
      throw AuthException('Bu telefon raqam bilan hisob mavjud');
    }

    final UserAccount account = UserAccount(
      id: 'user-${DateTime.now().millisecondsSinceEpoch}',
      role: role,
      firstName: firstName,
      lastName: lastName,
      phone: normalizedPhone,
      password: password,
      city: city,
      speciality: speciality,
      experienceYears: experienceYears,
      serviceArea: serviceArea,
      about: about,
    );

    users.add(account);
    await _saveUsers(users);
    await setSession(account.id);
    return account;
  }

  static Future<UserAccount> login({
    required String phone,
    required String password,
  }) async {
    final List<UserAccount> users = await loadUsers();
    final String normalizedPhone = normalizePhone(phone);
    for (final UserAccount user in users) {
      if (user.phone == normalizedPhone) {
        if (user.password != password) {
          throw AuthException('Parol noto\'g\'ri');
        }

        await setSession(user.id);
        return user;
      }
    }

    throw AuthException('Bu telefon raqam bilan hisob topilmadi');
  }

  static Future<UserAccount> loginWithGoogle({
    required String googleAccount,
  }) async {
    final List<UserAccount> users = await loadUsers();
    for (final UserAccount user in users) {
      if (user.googleAccount == googleAccount) {
        await setSession(user.id);
        return user;
      }
    }
    throw AuthException('Bu Google hisob bilan bog\'langan profil topilmadi');
  }

  static Future<void> updatePassword({
    required String phone,
    required String newPassword,
  }) async {
    final List<UserAccount> users = await loadUsers();
    final String normalizedPhone = normalizePhone(phone);
    final int index = users.indexWhere((UserAccount user) => user.phone == normalizedPhone);
    if (index == -1) {
      throw AuthException('Bu telefon raqam bilan hisob topilmadi');
    }

    final UserAccount updated = users[index].copyWith(password: newPassword);
    users[index] = updated;
    await _saveUsers(users);
  }

  static Future<UserAccount?> getSessionUser() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? userId = prefs.getString(_sessionKey);
    if (userId == null) {
      return null;
    }

    final List<UserAccount> users = await loadUsers();
    for (final UserAccount user in users) {
      if (user.id == userId) {
        return user;
      }
    }

    return null;
  }

  static Future<UserAccount?> getUserById(String userId) async {
    final List<UserAccount> users = await loadUsers();
    for (final UserAccount user in users) {
      if (user.id == userId) {
        return user;
      }
    }

    return null;
  }

  static Future<void> setSession(String userId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, userId);
  }

  static Future<void> clearSession() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  static Future<UserAccount> updateUser({
    required String userId,
    required String firstName,
    required String lastName,
    required String phone,
    required String password,
    String? avatarBase64,
    String? googleAccount,
  }) async {
    final List<UserAccount> users = await loadUsers();
    final int index = users.indexWhere((UserAccount user) => user.id == userId);
    if (index == -1) {
      throw AuthException('Foydalanuvchi topilmadi');
    }

    final String normalizedPhone = normalizePhone(phone);
    final bool phoneInUse = users.any((UserAccount user) {
      return user.id != userId && user.phone == normalizedPhone;
    });
    if (phoneInUse) {
      throw AuthException('Bu telefon raqam bilan boshqa hisob mavjud');
    }

    final UserAccount updated = users[index].copyWith(
      firstName: firstName,
      lastName: lastName,
      phone: normalizedPhone,
      password: password,
      avatarBase64: avatarBase64,
      googleAccount: googleAccount ?? users[index].googleAccount,
    );
    users[index] = updated;
    await _saveUsers(users);
    await setSession(updated.id);
    return updated;
  }
}

class SessionStore {
  static final ValueNotifier<UserAccount?> currentUser =
      ValueNotifier<UserAccount?>(null);

  static void setUser(UserAccount user) {
    currentUser.value = user;
  }

  static void clear() {
    currentUser.value = null;
  }
}

class ProfessionalReview {
  const ProfessionalReview({
    required this.clientName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  final String clientName;
  final int rating;
  final String comment;
  final DateTime createdAt;

  factory ProfessionalReview.fromJson(Map<String, dynamic> json) {
    return ProfessionalReview(
      clientName: (json['clientName'] as String?) ?? '',
      rating: json['rating'] is int
          ? json['rating'] as int
          : int.tryParse('${json['rating'] ?? 0}') ?? 0,
      comment: (json['comment'] as String?) ?? '',
      createdAt:
          DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'clientName': clientName,
      'rating': rating,
      'comment': comment,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class ProfessionalProfile {
  const ProfessionalProfile({
    required this.id,
    required this.name,
    required this.speciality,
    required this.city,
    required this.experienceYears,
    required this.projectsDone,
    required this.ratingSum,
    required this.ratingCount,
    required this.reviews,
  });

  final String id;
  final String name;
  final String speciality;
  final String city;
  final int experienceYears;
  final int projectsDone;
  final int ratingSum;
  final int ratingCount;
  final List<ProfessionalReview> reviews;

  double get rating =>
      ratingCount == 0 ? 0 : ratingSum / ratingCount.toDouble();

  ProfessionalProfile copyWith({
    String? name,
    String? speciality,
    String? city,
    int? experienceYears,
    int? projectsDone,
    int? ratingSum,
    int? ratingCount,
    List<ProfessionalReview>? reviews,
  }) {
    return ProfessionalProfile(
      id: id,
      name: name ?? this.name,
      speciality: speciality ?? this.speciality,
      city: city ?? this.city,
      experienceYears: experienceYears ?? this.experienceYears,
      projectsDone: projectsDone ?? this.projectsDone,
      ratingSum: ratingSum ?? this.ratingSum,
      ratingCount: ratingCount ?? this.ratingCount,
      reviews: reviews ?? this.reviews,
    );
  }

  factory ProfessionalProfile.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawReviews =
        (json['reviews'] as List<dynamic>?) ?? const <dynamic>[];
    return ProfessionalProfile(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      speciality: (json['speciality'] as String?) ?? '',
      city: (json['city'] as String?) ?? '',
      experienceYears: json['experienceYears'] is int
          ? json['experienceYears'] as int
          : int.tryParse('${json['experienceYears'] ?? 0}') ?? 0,
      projectsDone: json['projectsDone'] is int
          ? json['projectsDone'] as int
          : int.tryParse('${json['projectsDone'] ?? 0}') ?? 0,
      ratingSum: json['ratingSum'] is int
          ? json['ratingSum'] as int
          : int.tryParse('${json['ratingSum'] ?? 0}') ?? 0,
      ratingCount: json['ratingCount'] is int
          ? json['ratingCount'] as int
          : int.tryParse('${json['ratingCount'] ?? 0}') ?? 0,
      reviews: rawReviews
          .whereType<Map<String, dynamic>>()
          .map(ProfessionalReview.fromJson)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'speciality': speciality,
      'city': city,
      'experienceYears': experienceYears,
      'projectsDone': projectsDone,
      'ratingSum': ratingSum,
      'ratingCount': ratingCount,
      'reviews': reviews
          .map((ProfessionalReview review) => review.toJson())
          .toList(),
    };
  }
}

class ClientOrder {
  const ClientOrder({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.title,
    required this.description,
    required this.city,
    required this.budget,
    required this.createdAt,
  });

  final String id;
  final String clientId;
  final String clientName;
  final String title;
  final String description;
  final String city;
  final String budget;
  final DateTime createdAt;

  factory ClientOrder.fromJson(Map<String, dynamic> json) {
    return ClientOrder(
      id: (json['id'] as String?) ?? '',
      clientId: (json['clientId'] as String?) ?? '',
      clientName: (json['clientName'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      city: (json['city'] as String?) ?? '',
      budget: (json['budget'] as String?) ?? '',
      createdAt:
          DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'clientId': clientId,
      'clientName': clientName,
      'title': title,
      'description': description,
      'city': city,
      'budget': budget,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class MarketplaceStore {
  static const String _ordersKey = 'lelush_orders';
  static const String _professionalsKey = 'lelush_professionals';

  static final ValueNotifier<List<ProfessionalProfile>> professionalsNotifier =
      ValueNotifier<List<ProfessionalProfile>>(<ProfessionalProfile>[]);

  static final ValueNotifier<List<ClientOrder>> ordersNotifier =
      ValueNotifier<List<ClientOrder>>(<ClientOrder>[]);

  static int _nextOrder = 1;
  static int _nextProfessionalId = 1;

  static Future<void> loadOrders() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String raw = prefs.getString(_ordersKey) ?? '';
    if (raw.isEmpty) {
      ordersNotifier.value = <ClientOrder>[];
      return;
    }

    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    final List<ClientOrder> orders = decoded
        .whereType<Map<String, dynamic>>()
        .map(ClientOrder.fromJson)
        .toList();
    ordersNotifier.value = orders;

    int maxId = 0;
    for (final ClientOrder order in orders) {
      final List<String> parts = order.id.split('-');
      if (parts.length == 2) {
        final int? parsed = int.tryParse(parts[1]);
        if (parsed != null && parsed > maxId) {
          maxId = parsed;
        }
      }
    }
    _nextOrder = maxId + 1;
  }

  static Future<void> _saveOrders() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String payload = jsonEncode(
      ordersNotifier.value.map((ClientOrder order) => order.toJson()).toList(),
    );
    await prefs.setString(_ordersKey, payload);
  }

  static Future<void> loadProfessionals() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String raw = prefs.getString(_professionalsKey) ?? '';
    if (raw.isEmpty) {
      professionalsNotifier.value = <ProfessionalProfile>[];
      return;
    }

    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    final List<ProfessionalProfile> profiles = decoded
        .whereType<Map<String, dynamic>>()
        .map(ProfessionalProfile.fromJson)
        .toList();
    professionalsNotifier.value = profiles;
  }

  static Future<void> _saveProfessionals() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String payload = jsonEncode(
      professionalsNotifier.value
          .map((ProfessionalProfile profile) => profile.toJson())
          .toList(),
    );
    await prefs.setString(_professionalsKey, payload);
  }

  static void registerProfessional({
    required String profileId,
    required String name,
    required String speciality,
    required String city,
    required int experienceYears,
  }) {
    final List<ProfessionalProfile> current = List<ProfessionalProfile>.from(
      professionalsNotifier.value,
    );
    final int index = current.indexWhere(
      (ProfessionalProfile profile) => profile.id == profileId,
    );

    final ProfessionalProfile profile = ProfessionalProfile(
      id: profileId,
      name: name,
      speciality: speciality,
      city: city,
      experienceYears: experienceYears,
      projectsDone: index == -1 ? 0 : current[index].projectsDone,
      ratingSum: index == -1 ? 0 : current[index].ratingSum,
      ratingCount: index == -1 ? 0 : current[index].ratingCount,
      reviews: index == -1
          ? const <ProfessionalReview>[]
          : current[index].reviews,
    );

    if (index == -1) {
      current.insert(0, profile);
    } else {
      current[index] = profile;
    }

    professionalsNotifier.value = current;
    _saveProfessionals();
  }

  static void addReview({
    required String profileId,
    required int rating,
    required String clientName,
    required String comment,
  }) {
    final List<ProfessionalProfile> current = List<ProfessionalProfile>.from(
      professionalsNotifier.value,
    );
    final int index = current.indexWhere((profile) => profile.id == profileId);
    if (index == -1) {
      return;
    }

    final ProfessionalProfile existing = current[index];
    final ProfessionalReview review = ProfessionalReview(
      clientName: clientName,
      rating: rating,
      comment: comment,
      createdAt: DateTime.now(),
    );

    current[index] = existing.copyWith(
      ratingSum: existing.ratingSum + rating,
      ratingCount: existing.ratingCount + 1,
      reviews: <ProfessionalReview>[...existing.reviews, review],
    );

    professionalsNotifier.value = current;
    _saveProfessionals();
  }

  static void createOrder({
    required String clientId,
    required String clientName,
    required String title,
    required String description,
    required String city,
    required String budget,
  }) {
    final ClientOrder order = ClientOrder(
      id: 'ORD-${_nextOrder++}',
      clientId: clientId,
      clientName: clientName,
      title: title,
      description: description,
      city: city,
      budget: budget,
      createdAt: DateTime.now(),
    );

    ordersNotifier.value = <ClientOrder>[order, ...ordersNotifier.value];
    _saveOrders();
  }

  static void updateOrder({
    required String orderId,
    required String title,
    required String description,
    required String budget,
  }) {
    final List<ClientOrder> current = List<ClientOrder>.from(
      ordersNotifier.value,
    );
    final int index = current.indexWhere((order) => order.id == orderId);
    if (index == -1) {
      return;
    }

    final ClientOrder existing = current[index];
    current[index] = ClientOrder(
      id: existing.id,
      clientId: existing.clientId,
      clientName: existing.clientName,
      title: title,
      description: description,
      city: existing.city,
      budget: budget,
      createdAt: existing.createdAt,
    );

    ordersNotifier.value = current;
    _saveOrders();
  }

  static void deleteOrder(String orderId) {
    final List<ClientOrder> current = List<ClientOrder>.from(
      ordersNotifier.value,
    );
    current.removeWhere((order) => order.id == orderId);
    ordersNotifier.value = current;
    _saveOrders();
  }

  static void seedDemoOrder() {
    if (ordersNotifier.value.isNotEmpty) {
      return;
    }

    createOrder(
      clientId: 'demo-client',
      clientName: 'Akmal',
      title: '2 xonali uy elektr montaj',
      description:
          'Yangi kvartirada toliq elektr sim va avtomatlarni ornatish.',
      city: 'Toshkent',
      budget: '8 000 000',
    );
  }

  static void resetForTest() {
    ordersNotifier.value = <ClientOrder>[];
    _nextOrder = 1;
    professionalsNotifier.value = <ProfessionalProfile>[];
    _nextProfessionalId = 1;
  }
}

class ClientHomePage extends StatefulWidget {
  const ClientHomePage({
    super.key,
    required this.clientId,
    required this.clientName,
  });

  final String clientId;
  final String clientName;

  @override
  State<ClientHomePage> createState() => _ClientHomePageState();
}

class _ClientHomePageState extends State<ClientHomePage> {
  String _selectedCity = 'Toshkent';
  String _selectedCategory = 'Barchasi';
  late String _clientName;

  static const List<String> _cities = <String>[
    'Toshkent',
    'Samarqand',
    'Buxoro',
    'Andijon',
  ];

  static const List<String> _categories = <String>[
    'Barchasi',
    'Plumber',
    'Electrician',
    'Interior',
  ];

  @override
  void initState() {
    super.initState();
    _clientName = widget.clientName;
  }

  Future<bool> _onWillPop() {
    return _showBackConfirmation(
      context,
      title: 'Hisobdan chiqish',
      message: 'Login sahifasiga qaytmoqchimisiz?',
      confirmText: 'Qaytish',
    );
  }

  List<ProfessionalProfile> get _filteredMasters {
    return MarketplaceStore.professionalsNotifier.value.where((profile) {
      final bool cityOk = profile.city == _selectedCity;
      final bool categoryOk =
          _selectedCategory == 'Barchasi' ||
          profile.speciality.toLowerCase().contains(
            _selectedCategory.toLowerCase(),
          );
      return cityOk && categoryOk;
    }).toList();
  }

  Future<void> _openClientOrders() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ClientOrdersPage(
          clientId: widget.clientId,
          clientName: _clientName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (didPop) {
          return;
        }

        final bool shouldPop = await _onWillPop();
        if (context.mounted && shouldPop) {
          await LocalAuthService.clearSession();
          SessionStore.clear();
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute<void>(builder: (_) => const LoginPage()),
            (Route<void> route) => false,
          );
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0A1730),
        body: SafeArea(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                decoration: const BoxDecoration(
                  color: Color(0xFF1A2B47),
                  border: Border(bottom: BorderSide(color: Color(0x334DA3B0))),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Salom, $_clientName',
                      style: const TextStyle(
                        color: LoginPage._textMain,
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Ustani toping va zakaz qoldiring',
                      style: TextStyle(
                        color: LoginPage._textMuted,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10213B),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: LoginPage._line),
                            ),
                            child: DropdownButton<String>(
                              value: _selectedCity,
                              isExpanded: true,
                              underline: const SizedBox.shrink(),
                              dropdownColor: const Color(0xFF1A2B47),
                              iconEnabledColor: LoginPage._textMuted,
                              style: const TextStyle(
                                color: LoginPage._textMain,
                                fontWeight: FontWeight.w600,
                              ),
                              items: _cities
                                  .map(
                                    (String city) => DropdownMenuItem<String>(
                                      value: city,
                                      child: Text(city),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (String? value) {
                                if (value == null) {
                                  return;
                                }

                                setState(() {
                                  _selectedCity = value;
                                });
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _openClientOrders,
                        icon: const Icon(Icons.assignment_outlined, size: 18),
                        label: const Text('Mening zakazlarim'),
                        style: TextButton.styleFrom(
                          foregroundColor: LoginPage._textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 42,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemBuilder: (BuildContext context, int index) {
                    final String category = _categories[index];
                    final bool selected = category == _selectedCategory;
                    return ChoiceChip(
                      label: Text(category),
                      selected: selected,
                      onSelected: (_) {
                        setState(() {
                          _selectedCategory = category;
                        });
                      },
                      labelStyle: TextStyle(
                        color: selected
                            ? LoginPage._textMain
                            : LoginPage._textMuted,
                        fontWeight: FontWeight.w700,
                      ),
                      backgroundColor: const Color(0xFF1A2B47),
                      selectedColor: const Color(0xFF314A6C),
                      side: const BorderSide(color: LoginPage._line),
                    );
                  },
                  separatorBuilder: (BuildContext context, int index) =>
                      const SizedBox(width: 8),
                  itemCount: _categories.length,
                ),
              ),
              const SizedBox(height: 8),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Ustalar ro\'yxati',
                      style: TextStyle(
                        color: LoginPage._textMain,
                        fontSize: 31,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Barchasi',
                      style: TextStyle(
                        color: LoginPage._textMuted,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ValueListenableBuilder<List<ProfessionalProfile>>(
                  valueListenable: MarketplaceStore.professionalsNotifier,
                  builder:
                      (BuildContext context, List<ProfessionalProfile> _, __) {
                        final List<ProfessionalProfile> filtered =
                            _filteredMasters;
                        if (filtered.isEmpty) {
                          return const Center(
                            child: Text(
                              'Hozircha ro\'yxatdan o\'tgan ustalar yo\'q',
                              style: TextStyle(
                                color: LoginPage._textMuted,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }

                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                          itemBuilder: (BuildContext context, int index) {
                            return _MasterCard(
                              profile: filtered[index],
                              clientId: widget.clientId,
                              clientName: _clientName,
                            );
                          },
                          separatorBuilder: (BuildContext context, int index) =>
                              const SizedBox(height: 14),
                          itemCount: filtered.length,
                        );
                      },
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: _buildClientBottomNavBar(
          context,
          active: 'Home',
          clientId: widget.clientId,
          clientName: _clientName,
        ),
      ),
    );
  }
}

class SmetaCalculatorPage extends StatefulWidget {
  const SmetaCalculatorPage({
    super.key,
    required this.professionalId,
    required this.professionalName,
  });

  final String professionalId;
  final String professionalName;

  @override
  State<SmetaCalculatorPage> createState() => _SmetaCalculatorPageState();
}

class _SmetaCalculatorPageState extends State<SmetaCalculatorPage> {
  static const int _pishganBrickPrice = 1000;
  static const int _oqBrickPrice = 500;
  static const int _plasterPerKgPrice = 700;
  static const int _laborPerM2Price = 40000;
  static const int _bagWeightKg = 25;

  final TextEditingController _lengthController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  String _brickType = 'Pishgan g\'isht';
  String _layingType = '1 g\'isht (25 cm)';
  _CalcResult? _result;

  @override
  void dispose() {
    _lengthController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  int _brickPriceByType(String type) {
    return type == 'Pishgan g\'isht' ? _pishganBrickPrice : _oqBrickPrice;
  }

  double _brickVolumeByType(String type) {
    if (type == 'Pishgan g\'isht') {
      return 0.25 * 0.12 * 0.065;
    }
    return 0.25 * 0.12 * 0.088;
  }

  double _wallThickness(String layingType) {
    return layingType.startsWith('1.5') ? 0.38 : 0.25;
  }

  String _formatMoney(num value) {
    final String raw = value.round().toString();
    final String formatted = raw.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (Match m) => ' ',
    );
    return '$formatted so\'m';
  }

  void _calculate() {
    final double length = double.tryParse(_lengthController.text.trim()) ?? 0;
    final double height = double.tryParse(_heightController.text.trim()) ?? 0;
    if (length <= 0 || height <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Uzunlik va balandlikni to\'g\'ri kiriting')),
      );
      return;
    }

    final double wallArea = length * height;
    final double plasterArea = wallArea * 2;
    final double wallVolume = wallArea * _wallThickness(_layingType);
    final double brickVolume = _brickVolumeByType(_brickType);
    final int brickCount = ((wallVolume / brickVolume) * 1.05).ceil();

    final double plasterMinKg = plasterArea * 20;
    final double plasterMaxKg = plasterArea * 25;
    final double plasterAvgKg = (plasterMinKg + plasterMaxKg) / 2;
    final int plasterBags = (plasterAvgKg / _bagWeightKg).ceil();

    final int brickCost = brickCount * _brickPriceByType(_brickType);
    final int plasterCost = (plasterAvgKg * _plasterPerKgPrice).round();
    final int laborCost = (wallArea * _laborPerM2Price).round();
    final int totalCost = brickCost + plasterCost + laborCost;

    setState(() {
      _result = _CalcResult(
        brickType: _brickType,
        brickCount: brickCount,
        wallArea: wallArea,
        plasterArea: plasterArea,
        plasterMinKg: plasterMinKg,
        plasterMaxKg: plasterMaxKg,
        plasterBags: plasterBags,
        brickCost: brickCost,
        plasterCost: plasterCost,
        laborCost: laborCost,
        totalCost: totalCost,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1730),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2B47),
        title: const Text(
          'G\'isht va Suvoq hisoblagichi',
          style: TextStyle(
            color: LoginPage._textMain,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: const IconThemeData(color: LoginPage._textMain),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          const Text(
            'Kirish ma\'lumotlari',
            style: TextStyle(
              color: LoginPage._textMain,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          _InputField(
            controller: _lengthController,
            hint: 'Devor uzunligi L (metr)',
            icon: Icons.straighten_outlined,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 10),
          _InputField(
            controller: _heightController,
            hint: 'Devor balandligi H (metr)',
            icon: Icons.height_rounded,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF10213B),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: LoginPage._line),
            ),
            child: DropdownButton<String>(
              value: _brickType,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              dropdownColor: const Color(0xFF1A2B47),
              iconEnabledColor: LoginPage._textMuted,
              style: const TextStyle(
                color: LoginPage._textMain,
                fontWeight: FontWeight.w600,
              ),
              items: const <String>[
                'Pishgan g\'isht',
                'Oq g\'isht',
              ].map((String type) {
                return DropdownMenuItem<String>(value: type, child: Text(type));
              }).toList(),
              onChanged: (String? value) {
                if (value == null) {
                  return;
                }
                setState(() {
                  _brickType = value;
                });
              },
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF10213B),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: LoginPage._line),
            ),
            child: DropdownButton<String>(
              value: _layingType,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              dropdownColor: const Color(0xFF1A2B47),
              iconEnabledColor: LoginPage._textMuted,
              style: const TextStyle(
                color: LoginPage._textMain,
                fontWeight: FontWeight.w600,
              ),
              items: const <String>[
                '1 g\'isht (25 cm)',
                '1.5 g\'isht (38 cm)',
              ].map((String type) {
                return DropdownMenuItem<String>(value: type, child: Text(type));
              }).toList(),
              onChanged: (String? value) {
                if (value == null) {
                  return;
                }
                setState(() {
                  _layingType = value;
                });
              },
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _calculate,
            style: FilledButton.styleFrom(
              backgroundColor: LoginPage._accent,
              foregroundColor: const Color(0xFF082038),
              minimumSize: const Size.fromHeight(48),
            ),
            child: const Text('Hisoblash'),
          ),
          if (_result != null) ...<Widget>[
            const SizedBox(height: 14),
            _CostCard(
              title: 'Natija',
              lines: <String>[
                'G\'isht turi: ${_result!.brickType}',
                'Jami g\'isht soni: ${_result!.brickCount} dona (5% zapas bilan)',
                'Suvoq yuzasi: ${_result!.plasterArea.toStringAsFixed(2)} m²',
                'Suvoq miqdori: ${_result!.plasterMinKg.toStringAsFixed(0)} - ${_result!.plasterMaxKg.toStringAsFixed(0)} kg',
                'Qoplar (25 kg): ${_result!.plasterBags} ta',
              ],
            ),
            const SizedBox(height: 10),
            _CostCard(
              title: 'Xarajatlar',
              lines: <String>[
                'G\'isht materiali: ${_formatMoney(_result!.brickCost)}',
                'Suvoq qorishmasi: ${_formatMoney(_result!.plasterCost)}',
                'Usta haqi (${_result!.wallArea.toStringAsFixed(2)} m²): ${_formatMoney(_result!.laborCost)}',
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF214062),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: LoginPage._line),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Umumiy summa',
                    style: TextStyle(
                      color: LoginPage._textMain,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    _formatMoney(_result!.totalCost),
                    style: const TextStyle(
                      color: LoginPage._accent,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: _buildProfessionalBottomNavBar(
        context,
        active: 'Smeta',
        professionalId: widget.professionalId,
        professionalName: widget.professionalName,
      ),
    );
  }
}

class _CalcResult {
  const _CalcResult({
    required this.brickType,
    required this.brickCount,
    required this.wallArea,
    required this.plasterArea,
    required this.plasterMinKg,
    required this.plasterMaxKg,
    required this.plasterBags,
    required this.brickCost,
    required this.plasterCost,
    required this.laborCost,
    required this.totalCost,
  });

  final String brickType;
  final int brickCount;
  final double wallArea;
  final double plasterArea;
  final double plasterMinKg;
  final double plasterMaxKg;
  final int plasterBags;
  final int brickCost;
  final int plasterCost;
  final int laborCost;
  final int totalCost;
}

class _CostCard extends StatelessWidget {
  const _CostCard({
    required this.title,
    required this.lines,
  });

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2B47),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: LoginPage._line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: LoginPage._textMain,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          ...lines.map(
            (String line) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                line,
                style: const TextStyle(
                  color: LoginPage._textMuted,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CreateOrderPage extends StatefulWidget {
  const CreateOrderPage({
    super.key,
    required this.clientId,
    required this.clientName,
    required this.city,
  });

  final String clientId;
  final String clientName;
  final String city;

  @override
  State<CreateOrderPage> createState() => _CreateOrderPageState();
}

class _CreateOrderPageState extends State<CreateOrderPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _budgetController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  void _submitOrder() {
    final String title = _titleController.text.trim();
    final String description = _descriptionController.text.trim();
    final String budget = _budgetController.text.trim();
    if (title.isEmpty || description.isEmpty || budget.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Barcha maydonlarni to\'ldiring')),
      );
      return;
    }

    MarketplaceStore.createOrder(
      clientId: widget.clientId,
      clientName: widget.clientName,
      title: title,
      description: description,
      city: widget.city,
      budget: budget,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Zakaz joylandi')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1730),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2B47),
        title: const Text(
          'Zakaz qo\'shish',
          style: TextStyle(
            color: LoginPage._textMain,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: const IconThemeData(color: LoginPage._textMain),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          _InputField(
            controller: _titleController,
            hint: 'Sarlavha',
            icon: Icons.title_outlined,
          ),
          const SizedBox(height: 12),
          _InputField(
            controller: _descriptionController,
            hint: 'Ish tafsiloti',
            icon: Icons.description_outlined,
            maxLines: 4,
          ),
          const SizedBox(height: 12),
          _InputField(
            controller: _budgetController,
            hint: 'Byudjet (so\'m)',
            icon: Icons.payments_outlined,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _submitOrder,
            style: FilledButton.styleFrom(
              backgroundColor: LoginPage._accent,
              foregroundColor: const Color(0xFF082038),
              minimumSize: const Size.fromHeight(48),
            ),
            child: const Text('Zakazni joylash'),
          ),
        ],
      ),
      bottomNavigationBar: _buildClientBottomNavBar(
        context,
        active: 'Zakaz',
        clientId: widget.clientId,
        clientName: widget.clientName,
      ),
    );
  }
}

class ClientChatsPage extends StatelessWidget {
  const ClientChatsPage({
    super.key,
    required this.clientId,
    required this.clientName,
  });

  final String clientId;
  final String clientName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1730),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2B47),
        title: const Text(
          'Chatlar',
          style: TextStyle(
            color: LoginPage._textMain,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: const IconThemeData(color: LoginPage._textMain),
      ),
      body: ValueListenableBuilder<List<ProfessionalProfile>>(
        valueListenable: MarketplaceStore.professionalsNotifier,
        builder: (BuildContext context, List<ProfessionalProfile> profiles, _) {
          if (profiles.isEmpty) {
            return const Center(
              child: Text(
                'Hozircha chat uchun ustalar yo\'q',
                style: TextStyle(
                  color: LoginPage._textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            itemBuilder: (BuildContext context, int index) {
              final ProfessionalProfile profile = profiles[index];
              return ListTile(
                tileColor: const Color(0xFF1B2D48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: LoginPage._line),
                ),
                title: Text(
                  profile.name,
                  style: const TextStyle(
                    color: LoginPage._textMain,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  profile.speciality,
                  style: const TextStyle(color: LoginPage._textMuted),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: LoginPage._textMuted,
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ChatPage(
                        clientId: clientId,
                        clientName: clientName,
                        professionalId: profile.id,
                        professionalName: profile.name,
                        viewerRole: ChatRole.client,
                      ),
                    ),
                  );
                },
              );
            },
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(height: 10),
            itemCount: profiles.length,
          );
        },
      ),
      bottomNavigationBar: _buildClientBottomNavBar(
        context,
        active: 'Chat',
        clientId: clientId,
        clientName: clientName,
      ),
    );
  }
}

class ClientProfilePage extends StatefulWidget {
  const ClientProfilePage({super.key, required this.account});

  final UserAccount account;

  @override
  State<ClientProfilePage> createState() => _ClientProfilePageState();
}

class _ClientProfilePageState extends State<ClientProfilePage> {
  final ImagePicker _picker = ImagePicker();
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _passwordController;
  late final TextEditingController _googleAccountController;
  String? _avatarBase64;
  bool _saving = false;
  bool _phoneFormatting = false;

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController(text: widget.account.firstName);
    _lastNameController = TextEditingController(text: widget.account.lastName);
    _phoneController = TextEditingController(
      text: _ensureUzPhonePrefix(widget.account.phone),
    );
    _passwordController = TextEditingController(text: widget.account.password);
    _googleAccountController = TextEditingController(text: widget.account.googleAccount);
    _avatarBase64 = widget.account.avatarBase64;
  }

  void _onPhoneChanged(String _) {
    if (_phoneFormatting) {
      return;
    }
    _phoneFormatting = true;
    final String fixed = _ensureUzPhonePrefix(_phoneController.text);
    if (_phoneController.text != fixed) {
      _phoneController.value = TextEditingValue(
        text: fixed,
        selection: TextSelection.collapsed(offset: fixed.length),
      );
    }
    _phoneFormatting = false;
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _googleAccountController.dispose();
    super.dispose();
  }

  Uint8List? _avatarBytes() {
    if (_avatarBase64 == null || _avatarBase64!.isEmpty) {
      return null;
    }
    try {
      return base64Decode(_avatarBase64!);
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickAvatar() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) {
      return;
    }
    final Uint8List bytes = await image.readAsBytes();
    setState(() {
      _avatarBase64 = base64Encode(bytes);
    });
  }

  Future<void> _saveProfile() async {
    if (_saving) {
      return;
    }
    final String first = _firstNameController.text.trim();
    final String last = _lastNameController.text.trim();
    final String phone = _phoneController.text.trim();
    final String password = _passwordController.text.trim();
    final String googleAccount = _googleAccountController.text.trim();
    if (first.isEmpty || last.isEmpty || phone.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Barcha maydonlarni to\'ldiring')),
      );
      return;
    }

    setState(() {
      _saving = true;
    });
    try {
      final UserAccount updated = await LocalAuthService.updateUser(
        userId: widget.account.id,
        firstName: first,
        lastName: last,
        phone: phone,
        password: password,
        avatarBase64: _avatarBase64,
        googleAccount: googleAccount.isEmpty ? null : googleAccount,
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(updated);
    } on AuthException catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Uint8List? bytes = _avatarBytes();
    return Scaffold(
      backgroundColor: const Color(0xFF0A1730),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2B47),
        title: const Text(
          'Profile',
          style: TextStyle(
            color: LoginPage._textMain,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: const IconThemeData(color: LoginPage._textMain),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Center(
            child: GestureDetector(
              onTap: _pickAvatar,
              child: CircleAvatar(
                radius: 46,
                backgroundColor: const Color(0xFF1A2B47),
                backgroundImage: bytes == null ? null : MemoryImage(bytes),
                child: bytes == null
                    ? const Icon(Icons.person, color: LoginPage._textMuted, size: 40)
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'Rasmni o\'zgartirish uchun bosing',
              style: TextStyle(color: LoginPage._textMuted),
            ),
          ),
          const SizedBox(height: 16),
          _InputField(
            controller: _firstNameController,
            hint: 'Ism',
            icon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 10),
          _InputField(
            controller: _lastNameController,
            hint: 'Familiya',
            icon: Icons.badge_outlined,
          ),
          const SizedBox(height: 10),
          _InputField(
            controller: _phoneController,
            hint: '90 123 45 67',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            onChanged: _onPhoneChanged,
          ),
          const SizedBox(height: 10),
          _InputField(
            controller: _passwordController,
            hint: 'Yangi parol',
            icon: Icons.lock_outline,
            obscureText: true,
          ),
          const SizedBox(height: 10),
          _InputField(
            controller: _googleAccountController,
            hint: 'Google hisob (ixtiyoriy)',
            icon: Icons.email_outlined,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _saveProfile,
            style: FilledButton.styleFrom(
              backgroundColor: LoginPage._accent,
              foregroundColor: const Color(0xFF082038),
              minimumSize: const Size.fromHeight(48),
            ),
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Saqlash'),
          ),
        ],
      ),
      bottomNavigationBar: _buildClientBottomNavBar(
        context,
        active: 'Profile',
        clientId: widget.account.id,
        clientName: widget.account.firstName,
      ),
    );
  }
}

class ClientOrdersPage extends StatefulWidget {
  const ClientOrdersPage({
    super.key,
    required this.clientId,
    required this.clientName,
  });

  final String clientId;
  final String clientName;

  @override
  State<ClientOrdersPage> createState() => _ClientOrdersPageState();
}

class _ClientOrdersPageState extends State<ClientOrdersPage> {
  List<ClientOrder> _filterOrders(List<ClientOrder> orders) {
    return orders
        .where((ClientOrder order) => order.clientId == widget.clientId)
        .toList();
  }

  Future<void> _editOrder(ClientOrder order) async {
    final TextEditingController titleController = TextEditingController(
      text: order.title,
    );
    final TextEditingController descController = TextEditingController(
      text: order.description,
    );
    final TextEditingController budgetController = TextEditingController(
      text: order.budget,
    );

    final bool? saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF182E4D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            16 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Zakazni tahrirlash',
                style: TextStyle(
                  color: LoginPage._textMain,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              _InputField(
                controller: titleController,
                hint: 'Sarlavha',
                icon: Icons.title_outlined,
              ),
              const SizedBox(height: 10),
              _InputField(
                controller: descController,
                hint: 'Izoh',
                icon: Icons.description_outlined,
                maxLines: 3,
              ),
              const SizedBox(height: 10),
              _InputField(
                controller: budgetController,
                hint: 'Byudjet (so\'m)',
                icon: Icons.payments_outlined,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () {
                  final String title = titleController.text.trim();
                  final String desc = descController.text.trim();
                  final String budget = budgetController.text.trim();
                  if (title.isEmpty || desc.isEmpty || budget.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Barcha maydonlarni to\'ldiring'),
                      ),
                    );
                    return;
                  }

                  MarketplaceStore.updateOrder(
                    orderId: order.id,
                    title: title,
                    description: desc,
                    budget: budget,
                  );
                  Navigator.of(context).pop(true);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: LoginPage._accent,
                  foregroundColor: const Color(0xFF082038),
                  minimumSize: const Size.fromHeight(46),
                ),
                child: const Text('Saqlash'),
              ),
            ],
          ),
        );
      },
    );

    titleController.dispose();
    descController.dispose();
    budgetController.dispose();

    if (saved == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Zakaz yangilandi')));
    }
  }

  Future<void> _deleteOrder(ClientOrder order) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A2B47),
          title: const Text(
            'Zakazni o\'chirish',
            style: TextStyle(color: LoginPage._textMain),
          ),
          content: const Text(
            'Ushbu zakazni o\'chirmoqchimisiz?',
            style: TextStyle(color: LoginPage._textMuted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(
                'Bekor qilish',
                style: TextStyle(color: LoginPage._textMuted),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: LoginPage._accent,
                foregroundColor: const Color(0xFF082038),
              ),
              child: const Text('O\'chirish'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      MarketplaceStore.deleteOrder(order.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1730),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2B47),
        title: const Text(
          'Mening zakazlarim',
          style: TextStyle(
            color: LoginPage._textMain,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: const IconThemeData(color: LoginPage._textMain),
      ),
      body: ValueListenableBuilder<List<ClientOrder>>(
        valueListenable: MarketplaceStore.ordersNotifier,
        builder: (BuildContext context, List<ClientOrder> orders, _) {
          final List<ClientOrder> clientOrders = _filterOrders(orders);
          if (clientOrders.isEmpty) {
            return const Center(
              child: Text(
                'Sizda hozircha zakaz yo\'q',
                style: TextStyle(
                  color: LoginPage._textMuted,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            itemBuilder: (BuildContext context, int index) {
              final ClientOrder order = clientOrders[index];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B2D48),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: LoginPage._line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            order.title,
                            style: const TextStyle(
                              color: LoginPage._textMain,
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          '${order.budget} so\'m',
                          style: const TextStyle(
                            color: LoginPage._accent,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      order.description,
                      style: const TextStyle(
                        color: LoginPage._textMuted,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _MetaText(
                      icon: Icons.location_on_outlined,
                      text: order.city,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _editOrder(order),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: LoginPage._line),
                              foregroundColor: LoginPage._textMain,
                            ),
                            child: const Text('Tahrirlash'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => _deleteOrder(order),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF3B5375),
                              foregroundColor: LoginPage._textMain,
                            ),
                            child: const Text('O\'chirish'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(height: 12),
            itemCount: clientOrders.length,
          );
        },
      ),
      bottomNavigationBar: _buildClientBottomNavBar(
        context,
        active: 'Zakaz',
        clientId: widget.clientId,
        clientName: widget.clientName,
      ),
    );
  }
}

class ProfessionalOrdersPage extends StatelessWidget {
  const ProfessionalOrdersPage({
    super.key,
    required this.professionalId,
    required this.professionalName,
  });

  final String professionalId;
  final String professionalName;

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  Future<bool> _onWillPop(BuildContext context) {
    return _showBackConfirmation(
      context,
      title: 'Hisobdan chiqish',
      message: 'Login sahifasiga qaytmoqchimisiz?',
      confirmText: 'Qaytish',
    );
  }

  @override
  Widget build(BuildContext context) {
    MarketplaceStore.seedDemoOrder();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (didPop) {
          return;
        }

        final bool shouldPop = await _onWillPop(context);
        if (context.mounted && shouldPop) {
          await LocalAuthService.clearSession();
          SessionStore.clear();
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute<void>(builder: (_) => const LoginPage()),
            (Route<void> route) => false,
          );
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0A1730),
        appBar: AppBar(
          backgroundColor: const Color(0xFF1A2B47),
          elevation: 0,
          title: Text(
            '$professionalName - Zakazlar',
            style: const TextStyle(
              color: LoginPage._textMain,
              fontWeight: FontWeight.w700,
            ),
          ),
          iconTheme: const IconThemeData(color: LoginPage._textMain),
        ),
        body: ValueListenableBuilder<List<ClientOrder>>(
          valueListenable: MarketplaceStore.ordersNotifier,
          builder: (BuildContext context, List<ClientOrder> orders, _) {
            if (orders.isEmpty) {
              return const Center(
                child: Text(
                  'Hali client tomonidan zakaz qoldirilmagan',
                  style: TextStyle(
                    color: LoginPage._textMuted,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              itemBuilder: (BuildContext context, int index) {
                final ClientOrder order = orders[index];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B2D48),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: LoginPage._line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              order.title,
                              style: const TextStyle(
                                color: LoginPage._textMain,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '${order.budget} so\'m',
                            style: const TextStyle(
                              color: LoginPage._accent,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        order.description,
                        style: const TextStyle(
                          color: LoginPage._textMuted,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          _MetaText(
                            icon: Icons.location_on_outlined,
                            text: order.city,
                          ),
                          _MetaText(
                            icon: Icons.person_outline,
                            text: order.clientName,
                          ),
                          _MetaText(
                            icon: Icons.schedule_outlined,
                            text: _formatDate(order.createdAt),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 40,
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ChatPage(
                                  clientId: order.clientId,
                                  clientName: order.clientName,
                                  professionalId: professionalId,
                                  professionalName: professionalName,
                                  viewerRole: ChatRole.professional,
                                ),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: LoginPage._line),
                            foregroundColor: LoginPage._textMain,
                          ),
                          child: const Text('Mijoz bilan bog\'lanish'),
                        ),
                      ),
                    ],
                  ),
                );
              },
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(height: 12),
              itemCount: orders.length,
            );
          },
        ),
        bottomNavigationBar: _buildProfessionalBottomNavBar(
          context,
          active: 'Home',
          professionalId: professionalId,
          professionalName: professionalName,
        ),
      ),
    );
  }
}

class ProfessionalChatsPage extends StatelessWidget {
  const ProfessionalChatsPage({
    super.key,
    required this.professionalId,
    required this.professionalName,
  });

  final String professionalId;
  final String professionalName;

  String _formatTime(DateTime date) {
    final String hh = date.hour.toString().padLeft(2, '0');
    final String mm = date.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1730),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2B47),
        title: const Text(
          'Mijozlar chati',
          style: TextStyle(
            color: LoginPage._textMain,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: const IconThemeData(color: LoginPage._textMain),
      ),
      body: ValueListenableBuilder<List<ClientOrder>>(
        valueListenable: MarketplaceStore.ordersNotifier,
        builder: (BuildContext context, List<ClientOrder> orders, _) {
          final Map<String, ClientOrder> uniqueClients = <String, ClientOrder>{};
          for (final ClientOrder order in orders) {
            uniqueClients[order.clientId] = order;
          }
          final List<ClientOrder> clients = uniqueClients.values.toList();
          if (clients.isEmpty) {
            return const Center(
              child: Text(
                'Hozircha mijozlar yo\'q',
                style: TextStyle(
                  color: LoginPage._textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            itemBuilder: (BuildContext context, int index) {
              final ClientOrder clientOrder = clients[index];
              return FutureBuilder<List<ChatMessage>>(
                future: LocalChatStore.loadConversation(
                  clientId: clientOrder.clientId,
                  professionalId: professionalId,
                ),
                builder: (BuildContext context, AsyncSnapshot<List<ChatMessage>> snapshot) {
                  final List<ChatMessage> messages = snapshot.data ?? const <ChatMessage>[];
                  final ChatMessage? last = messages.isEmpty ? null : messages.last;
                  final String subtitle = last?.text ?? clientOrder.title;
                  final String? lastTime =
                      last == null ? null : _formatTime(last.sentAt);

                  return FutureBuilder<int>(
                    future: LocalChatStore.unreadForProfessionalChat(
                      professionalId: professionalId,
                      clientId: clientOrder.clientId,
                    ),
                    builder: (BuildContext context, AsyncSnapshot<int> unreadSnapshot) {
                      final int unreadCount = unreadSnapshot.data ?? 0;
                      return ListTile(
                        tileColor: const Color(0xFF1B2D48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: LoginPage._line),
                        ),
                        title: Text(
                          clientOrder.clientName,
                          style: const TextStyle(
                            color: LoginPage._textMain,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: LoginPage._textMuted),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (lastTime != null)
                              Text(
                                lastTime,
                                style: const TextStyle(
                                  color: LoginPage._textMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            if (unreadCount > 0)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFF4D4D),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '$unreadCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ChatPage(
                                clientId: clientOrder.clientId,
                                clientName: clientOrder.clientName,
                                professionalId: professionalId,
                                professionalName: professionalName,
                                viewerRole: ChatRole.professional,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemCount: clients.length,
          );
        },
      ),
      bottomNavigationBar: _buildProfessionalBottomNavBar(
        context,
        active: 'Chat',
        professionalId: professionalId,
        professionalName: professionalName,
      ),
    );
  }
}

class ProfessionalProfilePage extends StatefulWidget {
  const ProfessionalProfilePage({
    super.key,
    required this.professionalId,
    required this.professionalName,
  });

  final String professionalId;
  final String professionalName;

  @override
  State<ProfessionalProfilePage> createState() => _ProfessionalProfilePageState();
}

class _ProfessionalProfilePageState extends State<ProfessionalProfilePage> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _googleAccountController = TextEditingController();
  String? _avatarBase64;
  bool _loading = true;
  bool _saving = false;
  bool _phoneFormatting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _googleAccountController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final UserAccount? account = await LocalAuthService.getUserById(
      widget.professionalId,
    );
    if (!mounted) {
      return;
    }
    if (account != null) {
      _firstNameController.text = account.firstName;
      _lastNameController.text = account.lastName;
      _phoneController.text = _ensureUzPhonePrefix(account.phone);
      _passwordController.text = account.password;
      _googleAccountController.text = account.googleAccount ?? '';
      _avatarBase64 = account.avatarBase64;
    }
    setState(() {
      _loading = false;
    });
  }

  Uint8List? _avatarBytes() {
    if (_avatarBase64 == null || _avatarBase64!.isEmpty) {
      return null;
    }
    try {
      return base64Decode(_avatarBase64!);
    } catch (_) {
      return null;
    }
  }

  void _onPhoneChanged(String _) {
    if (_phoneFormatting) {
      return;
    }
    _phoneFormatting = true;
    final String fixed = _ensureUzPhonePrefix(_phoneController.text);
    if (_phoneController.text != fixed) {
      _phoneController.value = TextEditingValue(
        text: fixed,
        selection: TextSelection.collapsed(offset: fixed.length),
      );
    }
    _phoneFormatting = false;
  }

  Future<void> _pickAvatar() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) {
      return;
    }
    final Uint8List bytes = await image.readAsBytes();
    setState(() {
      _avatarBase64 = base64Encode(bytes);
    });
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final String first = _firstNameController.text.trim();
    final String last = _lastNameController.text.trim();
    final String phone = _phoneController.text.trim();
    final String password = _passwordController.text.trim();
    final String googleAccount = _googleAccountController.text.trim();
    if (first.isEmpty || last.isEmpty || phone.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Barcha maydonlarni to\'ldiring')),
      );
      return;
    }

    setState(() {
      _saving = true;
    });
    try {
      final UserAccount updated = await LocalAuthService.updateUser(
        userId: widget.professionalId,
        firstName: first,
        lastName: last,
        phone: phone,
        password: password,
        avatarBase64: _avatarBase64,
        googleAccount: googleAccount.isEmpty ? null : googleAccount,
      );
      SessionStore.setUser(updated);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profil saqlandi')));
    } on AuthException catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFF0A1730),
        body: Center(child: CircularProgressIndicator(color: LoginPage._accent)),
      );
    }
    final Uint8List? bytes = _avatarBytes();
    return Scaffold(
      backgroundColor: const Color(0xFF0A1730),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2B47),
        title: const Text(
          'Profile',
          style: TextStyle(
            color: LoginPage._textMain,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: const IconThemeData(color: LoginPage._textMain),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Center(
            child: GestureDetector(
              onTap: _pickAvatar,
              child: CircleAvatar(
                radius: 46,
                backgroundColor: const Color(0xFF1A2B47),
                backgroundImage: bytes == null ? null : MemoryImage(bytes),
                child: bytes == null
                    ? const Icon(Icons.person, color: LoginPage._textMuted, size: 40)
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'Rasmni o\'zgartirish uchun bosing',
              style: TextStyle(color: LoginPage._textMuted),
            ),
          ),
          const SizedBox(height: 16),
          _InputField(
            controller: _firstNameController,
            hint: 'Ism',
            icon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 10),
          _InputField(
            controller: _lastNameController,
            hint: 'Familiya',
            icon: Icons.badge_outlined,
          ),
          const SizedBox(height: 10),
          _InputField(
            controller: _phoneController,
            hint: '90 123 45 67',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            onChanged: _onPhoneChanged,
          ),
          const SizedBox(height: 10),
          _InputField(
            controller: _passwordController,
            hint: 'Yangi parol',
            icon: Icons.lock_outline,
            obscureText: true,
          ),
          const SizedBox(height: 10),
          _InputField(
            controller: _googleAccountController,
            hint: 'Google hisob (ixtiyoriy)',
            icon: Icons.email_outlined,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              backgroundColor: LoginPage._accent,
              foregroundColor: const Color(0xFF082038),
              minimumSize: const Size.fromHeight(48),
            ),
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Saqlash'),
          ),
        ],
      ),
      bottomNavigationBar: _buildProfessionalBottomNavBar(
        context,
        active: 'Profile',
        professionalId: widget.professionalId,
        professionalName: _firstNameController.text.trim().isEmpty
            ? widget.professionalName
            : _firstNameController.text.trim(),
      ),
    );
  }
}

enum ChatRole { client, professional }

class ChatMessage {
  const ChatMessage({
    required this.senderRole,
    required this.text,
    required this.sentAt,
  });

  final ChatRole senderRole;
  final String text;
  final DateTime sentAt;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final String rawRole = (json['senderRole'] as String?) ?? 'client';
    return ChatMessage(
      senderRole: rawRole == 'professional'
          ? ChatRole.professional
          : ChatRole.client,
      text: (json['text'] as String?) ?? '',
      sentAt:
          DateTime.tryParse((json['sentAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'senderRole': senderRole == ChatRole.professional
          ? 'professional'
          : 'client',
      'text': text,
      'sentAt': sentAt.toIso8601String(),
    };
  }
}

class LocalChatStore {
  static final Map<String, ValueNotifier<int>> _professionalUnreadNotifiers =
      <String, ValueNotifier<int>>{};

  static String _key(String clientId, String professionalId) {
    return 'lelush_chat_${clientId}_$professionalId';
  }

  static String _professionalUnreadKey(String professionalId, String clientId) {
    return 'lelush_unread_prof_${professionalId}_$clientId';
  }

  static String _professionalUnreadPrefix(String professionalId) {
    return 'lelush_unread_prof_${professionalId}_';
  }

  static ValueNotifier<int> unreadCountNotifierForProfessional(
    String professionalId,
  ) {
    final ValueNotifier<int> notifier =
        _professionalUnreadNotifiers.putIfAbsent(
          professionalId,
          () => ValueNotifier<int>(0),
        );
    refreshProfessionalUnreadCount(professionalId);
    return notifier;
  }

  static Future<void> refreshProfessionalUnreadCount(String professionalId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String prefix = _professionalUnreadPrefix(professionalId);
    int total = 0;
    for (final String key in prefs.getKeys()) {
      if (!key.startsWith(prefix)) {
        continue;
      }
      total += prefs.getInt(key) ?? 0;
    }
    final ValueNotifier<int> notifier =
        _professionalUnreadNotifiers.putIfAbsent(
          professionalId,
          () => ValueNotifier<int>(0),
        );
    notifier.value = total;
  }

  static Future<int> unreadForProfessionalChat({
    required String professionalId,
    required String clientId,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_professionalUnreadKey(professionalId, clientId)) ?? 0;
  }

  static Future<void> incrementUnreadForProfessional({
    required String professionalId,
    required String clientId,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String key = _professionalUnreadKey(professionalId, clientId);
    final int current = prefs.getInt(key) ?? 0;
    await prefs.setInt(key, current + 1);
    await refreshProfessionalUnreadCount(professionalId);
  }

  static Future<void> clearUnreadForProfessionalChat({
    required String professionalId,
    required String clientId,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_professionalUnreadKey(professionalId, clientId));
    await refreshProfessionalUnreadCount(professionalId);
  }

  static Future<List<ChatMessage>> loadConversation({
    required String clientId,
    required String professionalId,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String raw = prefs.getString(_key(clientId, professionalId)) ?? '';
    if (raw.isEmpty) {
      return <ChatMessage>[];
    }

    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ChatMessage.fromJson)
        .toList();
  }

  static Future<void> saveConversation({
    required String clientId,
    required String professionalId,
    required List<ChatMessage> messages,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String payload = jsonEncode(
      messages.map((ChatMessage message) => message.toJson()).toList(),
    );
    await prefs.setString(_key(clientId, professionalId), payload);
  }
}

class ChatPage extends StatefulWidget {
  const ChatPage({
    super.key,
    required this.clientId,
    required this.clientName,
    required this.professionalId,
    required this.professionalName,
    required this.viewerRole,
  });

  final String clientId;
  final String clientName;
  final String professionalId;
  final String professionalName;
  final ChatRole viewerRole;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<ChatMessage> _messages = <ChatMessage>[];
  bool _loading = true;

  String get _title {
    return widget.viewerRole == ChatRole.client
        ? widget.professionalName
        : widget.clientName;
  }

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    final List<ChatMessage> messages = await LocalChatStore.loadConversation(
      clientId: widget.clientId,
      professionalId: widget.professionalId,
    );
    if (widget.viewerRole == ChatRole.professional) {
      await LocalChatStore.clearUnreadForProfessionalChat(
        professionalId: widget.professionalId,
        clientId: widget.clientId,
      );
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _messages = messages;
      _loading = false;
    });

    _scrollToBottom();
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) {
      return;
    }

    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent + 80,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  Future<void> _sendMessage() async {
    final String text = _messageController.text.trim();
    if (text.isEmpty) {
      return;
    }

    final ChatMessage message = ChatMessage(
      senderRole: widget.viewerRole,
      text: text,
      sentAt: DateTime.now(),
    );

    setState(() {
      _messages = <ChatMessage>[..._messages, message];
    });
    _messageController.clear();
    _scrollToBottom();

    await LocalChatStore.saveConversation(
      clientId: widget.clientId,
      professionalId: widget.professionalId,
      messages: _messages,
    );
    if (widget.viewerRole == ChatRole.client) {
      await LocalChatStore.incrementUnreadForProfessional(
        professionalId: widget.professionalId,
        clientId: widget.clientId,
      );
    } else {
      await LocalChatStore.clearUnreadForProfessionalChat(
        professionalId: widget.professionalId,
        clientId: widget.clientId,
      );
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1730),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2B47),
        title: Text(
          _title,
          style: const TextStyle(
            color: LoginPage._textMain,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: const IconThemeData(color: LoginPage._textMain),
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: LoginPage._accent),
                  )
                : _messages.isEmpty
                ? const Center(
                    child: Text(
                      'Hozircha xabarlar yo\'q',
                      style: TextStyle(
                        color: LoginPage._textMuted,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    itemCount: _messages.length,
                    itemBuilder: (BuildContext context, int index) {
                      final ChatMessage message = _messages[index];
                      final bool isMine =
                          message.senderRole == widget.viewerRole;
                      return Align(
                        alignment: isMine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          constraints: const BoxConstraints(maxWidth: 260),
                          decoration: BoxDecoration(
                            color: isMine
                                ? LoginPage._accent
                                : const Color(0xFF1B2D48),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            message.text,
                            style: TextStyle(
                              color: isMine
                                  ? const Color(0xFF082038)
                                  : LoginPage._textMain,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            decoration: const BoxDecoration(
              color: Color(0xFF13263F),
              border: Border(top: BorderSide(color: Color(0x334DA3B0))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    style: const TextStyle(
                      color: LoginPage._textMain,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Xabar yozing...',
                      hintStyle: const TextStyle(color: LoginPage._textMuted),
                      filled: true,
                      fillColor: const Color(0xFF1B2D48),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: LoginPage._line),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: LoginPage._accent),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: _sendMessage,
                    style: FilledButton.styleFrom(
                      backgroundColor: LoginPage._accent,
                      foregroundColor: const Color(0xFF082038),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Icon(Icons.send_outlined, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MasterCard extends StatelessWidget {
  const _MasterCard({
    required this.profile,
    required this.clientId,
    required this.clientName,
  });

  final ProfessionalProfile profile;
  final String clientId;
  final String clientName;

  Future<void> _openReviewSheet(BuildContext context) async {
    final TextEditingController commentController = TextEditingController();
    int selectedRating = 5;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF182E4D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, void Function(void Function()) set) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Ustaga baho bering',
                    style: TextStyle(
                      color: LoginPage._textMain,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List<Widget>.generate(5, (int index) {
                      final int value = index + 1;
                      return IconButton(
                        onPressed: () {
                          set(() {
                            selectedRating = value;
                          });
                        },
                        icon: Icon(
                          Icons.star,
                          color: value <= selectedRating
                              ? const Color(0xFFFFC107)
                              : LoginPage._textMuted,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 10),
                  _InputField(
                    controller: commentController,
                    hint: 'Izoh yozing (ixtiyoriy)',
                    icon: Icons.rate_review_outlined,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () {
                      MarketplaceStore.addReview(
                        profileId: profile.id,
                        rating: selectedRating,
                        clientName: clientName,
                        comment: commentController.text.trim(),
                      );
                      Navigator.of(sheetContext).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Baho yuborildi')),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: LoginPage._accent,
                      foregroundColor: const Color(0xFF082038),
                      minimumSize: const Size.fromHeight(46),
                    ),
                    child: const Text('Bahoni yuborish'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    commentController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2D48),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LoginPage._line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: const Color(0xFF0E1F38),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                '${profile.experienceYears}y',
                style: const TextStyle(
                  color: LoginPage._accent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        profile.name,
                        style: const TextStyle(
                          color: LoginPage._textMain,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Icon(Icons.star, color: Color(0xFFFFC107), size: 18),
                    const SizedBox(width: 4),
                    Text(
                      profile.rating == 0
                          ? 'Yangi'
                          : profile.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        color: LoginPage._textMain,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  profile.speciality,
                  style: const TextStyle(
                    color: LoginPage._textMuted,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  children: [
                    _MetaText(
                      icon: Icons.location_on_outlined,
                      text: profile.city,
                    ),
                    _MetaText(
                      icon: Icons.verified_outlined,
                      text: '${profile.projectsDone} projects',
                    ),
                    _MetaText(
                      icon: Icons.rate_review_outlined,
                      text: '${profile.ratingCount} baho',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _openReviewSheet(context),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: LoginPage._line),
                          foregroundColor: LoginPage._textMain,
                        ),
                        child: const Text('Baholash'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ChatPage(
                                clientId: clientId,
                                clientName: clientName,
                                professionalId: profile.id,
                                professionalName: profile.name,
                                viewerRole: ChatRole.client,
                              ),
                            ),
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF3B5375),
                          foregroundColor: LoginPage._textMain,
                        ),
                        child: const Text('Chat'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaText extends StatelessWidget {
  const _MetaText({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: LoginPage._textMuted),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            color: LoginPage._textMuted,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  const _BottomNavBar({
    required this.active,
    this.labels = const <String>['Home', 'Chat', 'Smeta', 'Profile'],
    this.icons = const <IconData>[
      Icons.home_rounded,
      Icons.chat_bubble_outline_rounded,
      Icons.assignment_outlined,
      Icons.person_outline_rounded,
    ],
    this.onTap,
    this.badgeLabels = const <String>{},
  });

  final String active;
  final List<String> labels;
  final List<IconData> icons;
  final ValueChanged<int>? onTap;
  final Set<String> badgeLabels;

  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, String label, int index) {
      final bool isActive = active == label;
      final bool showBadge = badgeLabels.contains(label);
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap == null ? null : () => onTap!(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      icon,
                      color: isActive
                          ? LoginPage._textMain
                          : LoginPage._textMuted,
                    ),
                    if (showBadge)
                      const Positioned(
                        right: -2,
                        top: -3,
                        child: SizedBox(
                          width: 9,
                          height: 9,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Color(0xFFFF4D4D),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: isActive ? LoginPage._textMain : LoginPage._textMuted,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final int count = labels.length < icons.length ? labels.length : icons.length;
    final List<Widget> items = <Widget>[];
    for (int i = 0; i < count; i++) {
      items.add(item(icons[i], labels[i], i));
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF1A2B47),
        border: Border(top: BorderSide(color: Color(0x334DA3B0))),
      ),
      child: SafeArea(
        top: false,
        child: Row(children: items),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.iconText,
    required this.label,
    required this.iconColor,
    required this.onTap,
  });

  final String iconText;
  final String label;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: LoginPage._card,
          side: const BorderSide(color: LoginPage._line),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          foregroundColor: LoginPage._textMain,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              iconText,
              style: TextStyle(
                color: iconColor,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

enum RegisterType { client, professional }

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  RegisterType _selectedType = RegisterType.client;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _specialityController = TextEditingController();
  final TextEditingController _experienceController = TextEditingController();
  final TextEditingController _serviceAreaController = TextEditingController();
  final TextEditingController _aboutController = TextEditingController();

  String? _city;
  String? _selectedSpeciality;
  bool _showCustomSpecialityInput = false;
  bool _acceptedTerms = false;
  bool _showTermsError = false;
  bool _isSubmitting = false;
  bool _attemptedSubmit = false;
  bool _phoneFormatting = false;
  Map<String, String> _serverFieldErrors = <String, String>{};

  static const List<String> _cities = [
    'Toshkent',
    'Samarqand',
    'Buxoro',
    'Andijon',
    'Farg\'ona',
    'Namangan',
  ];

  static const List<String> _specialityOptions = [
    'Santexnika',
    'Elektr montaj',
    'Ichki pardoz',
    'Tom yopish',
    'Payvandlash',
  ];

  @override
  void initState() {
    super.initState();
    _phoneController.text = '+998 ';
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _specialityController.dispose();
    _experienceController.dispose();
    _serviceAreaController.dispose();
    _aboutController.dispose();
    super.dispose();
  }

  String _normalizePhone(String input) {
    return LocalAuthService.normalizePhone(input);
  }

  String? _requiredField(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label kiriting';
    }

    return null;
  }

  String? _withServerError(String key, String? localError) {
    if (localError != null) {
      return localError;
    }

    return _serverFieldErrors[key];
  }

  String? _phoneValidator(String? value) {
    final String digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    final bool valid = digits.length == 12 && digits.startsWith('998');

    if (!valid) {
      return 'Telefon raqamni to\'g\'ri kiriting';
    }

    return null;
  }

  void _onPhoneChanged(String _) {
    if (_phoneFormatting) {
      return;
    }
    _phoneFormatting = true;
    final String fixed = _ensureUzPhonePrefix(_phoneController.text);
    if (_phoneController.text != fixed) {
      _phoneController.value = TextEditingValue(
        text: fixed,
        selection: TextSelection.collapsed(offset: fixed.length),
      );
    }
    _phoneFormatting = false;
  }

  String? _passwordValidator(String? value) {
    if (value == null || value.trim().length < 8) {
      return 'Parol kamida 8 ta belgidan iborat bo\'lsin';
    }

    return null;
  }

  String? _experienceValidator(String? value) {
    if (_selectedType != RegisterType.professional) {
      return null;
    }

    final String text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Tajriba yilini kiriting';
    }

    final int? years = int.tryParse(text);
    if (years == null || years <= 0) {
      return 'Tajriba yili 1 dan katta bo\'lsin';
    }

    return null;
  }

  String _resolvedSpeciality() {
    final String custom = _specialityController.text.trim();
    if (custom.isNotEmpty) {
      return custom;
    }

    return (_selectedSpeciality ?? '').trim();
  }

  String? _specialityValidator(String? value) {
    if (_selectedType != RegisterType.professional) {
      return null;
    }

    if (_resolvedSpeciality().isEmpty) {
      return 'Yo\'nalishni tanlang yoki qo\'lda kiriting';
    }

    return null;
  }

  Map<String, dynamic> _commonPayload() {
    return <String, dynamic>{
      'firstName': _firstNameController.text.trim(),
      'lastName': _lastNameController.text.trim(),
      'phone': _normalizePhone(_phoneController.text),
      'password': _passwordController.text.trim(),
      'city': _city,
    };
  }

  Map<String, dynamic> _buildClientPayload() {
    return <String, dynamic>{'role': 'client', ..._commonPayload()};
  }

  Map<String, dynamic> _buildProfessionalPayload() {
    return <String, dynamic>{
      'role': 'professional',
      ..._commonPayload(),
      'speciality': _resolvedSpeciality(),
      'experienceYears': int.tryParse(_experienceController.text.trim()) ?? 0,
      'serviceArea': _serviceAreaController.text.trim(),
      'about': _aboutController.text.trim(),
    };
  }

  Map<String, dynamic> _buildPayload() {
    if (_selectedType == RegisterType.professional) {
      return _buildProfessionalPayload();
    }

    return _buildClientPayload();
  }

  Future<void> _submitRegistration() async {
    if (_serverFieldErrors.isNotEmpty) {
      setState(() {
        _serverFieldErrors = <String, String>{};
      });
    }

    setState(() {
      _attemptedSubmit = true;
    });
    final bool formValid = _formKey.currentState?.validate() ?? false;
    final bool termsValid = _acceptedTerms;

    setState(() {
      _showTermsError = !termsValid;
    });

    if (!formValid || !termsValid) {
      return;
    }

    final Map<String, dynamic> payload = _buildPayload();

    setState(() {
      _isSubmitting = true;
    });

    try {
      await RegisterApiService.register(payload);

      if (!mounted) {
        return;
      }

      final String userName = _firstNameController.text.trim().isEmpty
          ? 'Foydalanuvchi'
          : _firstNameController.text.trim();

      final UserAccount account = await LocalAuthService.registerUser(
        role: _selectedType,
        firstName: userName,
        lastName: _lastNameController.text.trim(),
        phone: _phoneController.text,
        password: _passwordController.text.trim(),
        city: _city ?? 'Toshkent',
        speciality: _selectedType == RegisterType.professional
            ? _resolvedSpeciality()
            : null,
        experienceYears: _selectedType == RegisterType.professional
            ? int.tryParse(_experienceController.text.trim())
            : null,
        serviceArea: _selectedType == RegisterType.professional
            ? _serviceAreaController.text.trim()
            : null,
        about: _selectedType == RegisterType.professional
            ? _aboutController.text.trim()
            : null,
      );

      SessionStore.setUser(account);

      if (_selectedType == RegisterType.client) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ClientHomePage(
              clientId: account.id,
              clientName: account.firstName,
            ),
          ),
        );
      } else {
        MarketplaceStore.registerProfessional(
          profileId: account.id,
          name: account.firstName,
          speciality: _resolvedSpeciality(),
          city: _city ?? 'Toshkent',
          experienceYears: int.tryParse(_experienceController.text.trim()) ?? 0,
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ProfessionalOrdersPage(
              professionalId: account.id,
              professionalName: account.firstName,
            ),
          ),
        );
      }
    } on RegisterSubmissionException catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _serverFieldErrors = e.fieldErrors;
      });

      _formKey.currentState?.validate();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } on AuthException catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Xatolik yuz berdi, qaytadan urinib ko\'ring'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isProfessional = _selectedType == RegisterType.professional;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: Image.asset('jj.jpg', fit: BoxFit.cover)),
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xD0081A37), Color(0xEE031029)],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
                  child: Form(
                    key: _formKey,
                    autovalidateMode: _attemptedSubmit
                        ? AutovalidateMode.onUserInteraction
                        : AutovalidateMode.disabled,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: LoginPage._textMain,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Lelush',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: LoginPage._textMain,
                            fontSize: 46,
                            fontWeight: FontWeight.w700,
                            height: 1,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Hisob yarating va ishni boshlang',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: LoginPage._textMuted,
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 30),
                        const Text(
                          'Men ...',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: LoginPage._textMain,
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _RoleSwitcher(
                          selected: _selectedType,
                          onChanged: (type) {
                            setState(() {
                              _selectedType = type;
                            });
                          },
                        ),
                        const SizedBox(height: 26),
                        Row(
                          children: [
                            Expanded(
                              child: _LabeledInput(
                                label: 'Ism',
                                hint: 'Ismingiz',
                                icon: Icons.person_outline,
                                controller: _firstNameController,
                                validator: (value) => _withServerError(
                                  'firstName',
                                  _requiredField(value, 'Ism'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _LabeledInput(
                                label: 'Familiya',
                                hint: 'Familiyangiz',
                                icon: Icons.person_outline,
                                controller: _lastNameController,
                                validator: (value) => _withServerError(
                                  'lastName',
                                  _requiredField(value, 'Familiya'),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _LabeledInput(
                          label: 'Telefon raqam',
                          hint: '90 123 45 67',
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          controller: _phoneController,
                          onChanged: _onPhoneChanged,
                          validator: (value) =>
                              _withServerError('phone', _phoneValidator(value)),
                        ),
                        const SizedBox(height: 14),
                        _LabeledInput(
                          label: 'Parol',
                          hint: 'Kamida 8 ta belgi',
                          icon: Icons.lock_outline,
                          obscureText: true,
                          controller: _passwordController,
                          validator: (value) => _withServerError(
                            'password',
                            _passwordValidator(value),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Shahar',
                          style: const TextStyle(
                            color: LoginPage._textMain,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _CityDropdown(
                          value: _city,
                          cities: _cities,
                          validator: (value) => _withServerError(
                            'city',
                            value == null ? 'Shaharni tanlang' : null,
                          ),
                          onChanged: (value) {
                            setState(() {
                              _city = value;
                            });
                          },
                        ),
                        if (isProfessional) ...[
                          const SizedBox(height: 14),
                          Text(
                            'Ustaligingiz yo\'nalishi',
                            style: const TextStyle(
                              color: LoginPage._textMain,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _SpecialityDropdown(
                            value: _selectedSpeciality,
                            options: _specialityOptions,
                            validator: (value) => _withServerError(
                              'speciality',
                              _specialityValidator(value),
                            ),
                            onChanged: (value) {
                              setState(() {
                                _selectedSpeciality = value;
                              });
                            },
                          ),
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              onPressed: () {
                                setState(() {
                                  _showCustomSpecialityInput =
                                      !_showCustomSpecialityInput;
                                  if (!_showCustomSpecialityInput) {
                                    _specialityController.clear();
                                  }
                                });
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: LoginPage._textMuted,
                              ),
                              child: Text(
                                _showCustomSpecialityInput
                                    ? 'Ro\'yxatdan tanlash'
                                    : 'Boshqa yo\'nalish yozish (ixtiyoriy)',
                              ),
                            ),
                          ),
                          if (_showCustomSpecialityInput) ...[
                            const SizedBox(height: 6),
                            _InputField(
                              controller: _specialityController,
                              hint: 'Qo\'lda yozing',
                              icon: Icons.edit_note_outlined,
                            ),
                          ],
                          const SizedBox(height: 14),
                          _LabeledInput(
                            label: 'Tajriba (yil)',
                            hint: 'Masalan: 5',
                            icon: Icons.workspace_premium_outlined,
                            keyboardType: TextInputType.number,
                            controller: _experienceController,
                            validator: (value) => _withServerError(
                              'experienceYears',
                              _experienceValidator(value),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _LabeledInput(
                            label: 'Xizmat hududi',
                            hint: 'Qaysi tuman/shaharlarda ishlaysiz',
                            icon: Icons.map_outlined,
                            controller: _serviceAreaController,
                            validator: (value) => _withServerError(
                              'serviceArea',
                              _requiredField(value, 'Xizmat hududini'),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _LabeledInput(
                            label: 'Qo\'shimcha ma\'lumot',
                            hint: 'Narx, vaqt, tajriba haqida qisqacha',
                            icon: Icons.description_outlined,
                            maxLines: 3,
                            controller: _aboutController,
                            validator: (value) {
                              final String safeValue = (value ?? '').trim();
                              String? localError;
                              if (safeValue.isEmpty) {
                                localError = 'Qo\'shimcha ma\'lumot kiriting';
                              }

                              if (localError == null && safeValue.length < 20) {
                                localError = 'Kamida 20 ta belgi yozing';
                              }

                              return _withServerError('about', localError);
                            },
                          ),
                        ],
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Checkbox(
                              value: _acceptedTerms,
                              activeColor: LoginPage._accent,
                              side: const BorderSide(color: LoginPage._line),
                              onChanged: (value) {
                                setState(() {
                                  _acceptedTerms = value ?? false;
                                  _showTermsError = false;
                                });
                              },
                            ),
                            const SizedBox(width: 6),
                            const Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(top: 11),
                                child: Text(
                                  'Xizmat shartlari va Maxfiylik siyosatiga roziman',
                                  style: TextStyle(
                                    color: LoginPage._textMuted,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_showTermsError)
                          const Padding(
                            padding: EdgeInsets.only(left: 14, bottom: 8),
                            child: Text(
                              'Davom etish uchun shartlarga rozilikni belgilang',
                              style: TextStyle(
                                color: Color(0xFFFF8B8B),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 52,
                          child: FilledButton(
                            onPressed: _isSubmitting
                                ? null
                                : _submitRegistration,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF3B5375),
                              foregroundColor: LoginPage._textMain,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            child: _isSubmitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: LoginPage._textMain,
                                    ),
                                  )
                                : Text(
                                    isProfessional
                                        ? 'Usta sifatida ro\'yxatdan o\'tish'
                                        : 'Hisob yaratish',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Wrap(
                          alignment: WrapAlignment.center,
                          children: [
                            const Text(
                              'Allaqachon hisobingiz bormi? ',
                              style: TextStyle(
                                color: LoginPage._textMuted,
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.of(context).pop(),
                              child: Text(
                                'Kirish',
                                style: TextStyle(
                                  color: LoginPage._accent.withValues(
                                    alpha: 0.95,
                                  ),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
