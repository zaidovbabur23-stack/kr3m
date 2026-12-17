import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: EditProfileScreen(),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const _coral = Color(0xFFFF8B78);
  static const _ink = Color(0xFF17211E);
  static const _avatarUrl =
      'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d'
      '?auto=format&fit=crop&w=400&h=400&q=85&sat=-100';
  static const _secureStorage = FlutterSecureStorage();

  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController(text: 'YANCHUI');
  final _emailController = TextEditingController(text: 'yanchui@gmail.com');
  final _phoneController = TextEditingController(text: '+14987889999');
  final _passwordController = TextEditingController(text: 'password123');
  final _imagePicker = ImagePicker();

  Uint8List? _avatarBytes;
  bool _obscurePassword = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: const [SystemUiOverlay.bottom],
    );
    _loadProfile();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final password = await _secureStorage.read(key: 'profile_password');
      if (!mounted) return;

      _usernameController.text =
          preferences.getString('profile_username') ?? 'YANCHUI';
      _emailController.text =
          preferences.getString('profile_email') ?? 'yanchui@gmail.com';
      _phoneController.text =
          preferences.getString('profile_phone') ?? '+14987889999';
      _passwordController.text = password ?? 'password123';
      final encodedAvatar = preferences.getString('profile_avatar');
      if (encodedAvatar != null) {
        _avatarBytes = base64Decode(encodedAvatar);
      }
      setState(() {});
    } catch (error) {
      _showMessage('Could not load your saved profile.');
    }
  }

  Future<void> _choosePicture() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 700,
        maxHeight: 700,
        imageQuality: 85,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() => _avatarBytes = bytes);
    } catch (error) {
      _showMessage('Could not open the photo library.');
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await _secureStorage.write(
        key: 'profile_password',
        value: _passwordController.text,
      );

      final preferences = await SharedPreferences.getInstance();
      final saved = await Future.wait([
        preferences.setString('profile_username', _usernameController.text),
        preferences.setString('profile_email', _emailController.text),
        preferences.setString('profile_phone', _phoneController.text),
        if (_avatarBytes != null)
          preferences.setString('profile_avatar', base64Encode(_avatarBytes!)),
      ]);
      if (saved.any((result) => !result)) {
        throw StateError('The profile could not be written to local storage.');
      }
      _showMessage('Profile updated.');
    } catch (error) {
      _showMessage('Could not save your profile. Please try again.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailPattern.hasMatch(email)) return 'Enter a valid email address';
    return null;
  }

  String? _validatePhone(String? value) {
    final phone = value?.trim() ?? '';
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (!RegExp(r'^\+?[0-9\s()-]+$').hasMatch(phone) ||
        digits.length < 7 ||
        digits.length > 15) {
      return 'Enter a valid phone number';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final headerHeight = size.height * 0.22;
    final statusInset = MediaQuery.viewPaddingOf(context).top;
    final fieldWidth = size.width < 306 ? size.width - 48 : 258.0;
    final buttonWidth = size.width < 278 ? size.width - 48 : 230.0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _coral,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: headerHeight,
              child: const ColoredBox(color: _coral),
            ),
            Positioned(
              top: statusInset + 7,
              left: 30,
              right: 27,
              child: const _StatusRow(),
            ),
            Positioned(
              top: statusInset + 34,
              left: 0,
              right: 0,
              child: const Text(
                'Edit Profile',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Positioned.fill(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  children: [
                    SizedBox(height: headerHeight - 55),
                    _Avatar(bytes: _avatarBytes, onTap: _choosePicture),
                    const SizedBox(height: 7),
                    GestureDetector(
                      onTap: _choosePicture,
                      child: const Text(
                        'Change Picture',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 12,
                          height: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: fieldWidth,
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _ProfileField(
                              label: 'Username',
                              controller: _usernameController,
                            ),
                            const SizedBox(height: 17),
                            _ProfileField(
                              label: "Email I'd",
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              validator: _validateEmail,
                            ),
                            const SizedBox(height: 17),
                            _ProfileField(
                              label: 'Phone Number',
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              validator: _validatePhone,
                            ),
                            const SizedBox(height: 17),
                            _ProfileField(
                              label: 'Password',
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              onToggleVisibility: () {
                                setState(
                                  () => _obscurePassword = !_obscurePassword,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 27),
                    SizedBox(
                      width: buttonWidth,
                      height: 36,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _ink,
                          disabledBackgroundColor: _ink.withValues(alpha: 0.7),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Update'),
                      ),
                    ),
                    SizedBox(height: size.height * 0.12),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          '9:41',
          style: TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        Row(
          children: [
            Icon(Icons.signal_cellular_alt, color: Colors.white, size: 17),
            SizedBox(width: 5),
            Icon(Icons.wifi, color: Colors.white, size: 17),
            SizedBox(width: 5),
            Icon(Icons.battery_full, color: Colors.white, size: 21),
          ],
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.bytes, required this.onTap});

  final Uint8List? bytes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 110,
        height: 110,
        padding: const EdgeInsets.all(3),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: ClipOval(
          child: bytes != null
              ? Image.memory(bytes!, fit: BoxFit.cover)
              : Image.network(
                  _EditProfileScreenState._avatarUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const ColoredBox(
                        color: Color(0xFFE5E5E5),
                        child: Icon(
                          Icons.person,
                          size: 58,
                          color: Colors.white,
                        ),
                      ),
                ),
        ),
      ),
    );
  }
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.validator,
    this.obscureText = false,
    this.onToggleVisibility,
  });

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final bool obscureText;
  final VoidCallback? onToggleVisibility;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.black,
              fontSize: 11,
              height: 1.15,
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          obscureText: obscureText,
          style: const TextStyle(color: Colors.black, fontSize: 11, height: 1),
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 9,
            ),
            isDense: true,
            suffixIcon: onToggleVisibility == null
                ? null
                : IconButton(
                    onPressed: onToggleVisibility,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 34,
                      height: 34,
                    ),
                    icon: Icon(
                      obscureText ? Icons.visibility_off : Icons.visibility,
                      size: 16,
                      color: const Color(0xFF777777),
                    ),
                  ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(7),
              borderSide: const BorderSide(color: Color(0xFFBDBDBD)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(7),
              borderSide: const BorderSide(color: Color(0xFF17211E)),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(7),
              borderSide: const BorderSide(color: Color(0xFFBDBDBD)),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(7),
              borderSide: const BorderSide(color: Color(0xFF17211E)),
            ),
            errorStyle: const TextStyle(fontSize: 10, height: 1),
          ),
        ),
      ],
    );
  }
}
