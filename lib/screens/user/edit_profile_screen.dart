import '../../core/routes/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_bar_logo_widget.dart';
import '../../core/providers/auth_provider.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = context.read<AuthProvider>();
      if (authProvider.currentUser != null) {
        _nameController.text = authProvider.currentUser!.displayName ?? 'User';
        _emailController.text = authProvider.currentUser!.email ?? '';
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        toolbarHeight: 100,
        title: const AppBarLogoWidget(),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () =>
              AppNavigation.back(context, fallback: AppRoutesConst.profile),
        ),
        actions: [
          TextButton(
            onPressed: _saveProfile,
            child: const Text(
              'Save',
              style: TextStyle(
                color: AppTheme.primaryColor,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Personal Information'),
              const SizedBox(height: 16),
              _buildInputCard(
                child: TextFormField(
                  controller: _nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDecoration(
                    label: 'Full Name',
                    icon: Icons.person,
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Please enter your full name'
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              _buildInputCard(
                child: TextFormField(
                  controller: _emailController,
                  style: const TextStyle(color: Colors.white),
                  enabled: false,
                  decoration: _inputDecoration(
                    label: 'Email Address',
                    icon: Icons.email,
                    locked: true,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _buildSectionTitle('Change Password'),
              const SizedBox(height: 16),
              _buildInputCard(
                child: TextFormField(
                  controller: _passwordController,
                  style: const TextStyle(color: Colors.white),
                  obscureText: _obscurePassword,
                  decoration: _inputDecoration(
                    label: 'New Password',
                    icon: Icons.lock,
                    toggle: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                    obscure: _obscurePassword,
                  ),
                  validator: (value) {
                    if (value != null && value.isNotEmpty && value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 16),
              _buildInputCard(
                child: TextFormField(
                  controller: _confirmPasswordController,
                  style: const TextStyle(color: Colors.white),
                  obscureText: _obscureConfirmPassword,
                  decoration: _inputDecoration(
                    label: 'Confirm Password',
                    icon: Icons.lock_outline,
                    toggle: () {
                      setState(() {
                        _obscureConfirmPassword = !_obscureConfirmPassword;
                      });
                    },
                    obscure: _obscureConfirmPassword,
                  ),
                  validator: (value) {
                    if (_passwordController.text.isNotEmpty &&
                        value != _passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 32),
              Center(
                child: _isLoading
                    ? const CircularProgressIndicator(
                        color: AppTheme.primaryColor)
                    : ElevatedButton(
                        onPressed: _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(
                              vertical: 14, horizontal: 40),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Save Changes',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 24),
              Center(
                child: InkWell(
                  onTap: () => AppNavigation.back(context,
                      fallback: AppRoutesConst.profile),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    bool locked = false,
    bool? obscure,
    VoidCallback? toggle,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.grey),
      border: InputBorder.none,
      prefixIcon: Icon(icon, color: AppTheme.primaryColor),
      suffixIcon: locked
          ? const Icon(Icons.lock, color: Colors.grey, size: 18)
          : (toggle != null
              ? IconButton(
                  icon: Icon(
                    obscure! ? Icons.visibility_off : Icons.visibility,
                    color: Colors.grey,
                  ),
                  onPressed: toggle,
                )
              : null),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authProvider = context.read<AuthProvider>();

      // Update name
      if (authProvider.currentUser != null &&
          authProvider.currentUser!.displayName != _nameController.text) {
        await authProvider.currentUser!.updateDisplayName(_nameController.text);
      }

      // Update password
      if (_passwordController.text.isNotEmpty) {
        await authProvider.currentUser!
            .updatePassword(_passwordController.text);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _passwordController.text.isNotEmpty
                ? 'Profile and password updated successfully!'
                : 'Profile updated successfully!',
          ),
          backgroundColor: Colors.green,
        ),
      );

      AppNavigation.back(context, fallback: AppRoutesConst.profile);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating profile: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }
}

// class EditProfileScreen extends StatefulWidget {
//   const EditProfileScreen({super.key});
//
//   @override
//   State<EditProfileScreen> createState() => _EditProfileScreenState();
// }
//
// class _EditProfileScreenState extends State<EditProfileScreen> {
//   final _formKey = GlobalKey<FormState>();
//   final _nameController = TextEditingController();
//   final _emailController = TextEditingController();
//   final _passwordController = TextEditingController();
//   final _confirmPasswordController = TextEditingController();
//
//   bool _isLoading = false;
//   bool _obscurePassword = true;
//   bool _obscureConfirmPassword = true;
//
//   @override
//   void initState() {
//     super.initState();
//     // Load current user data
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       final authProvider = context.read<AuthProvider>();
//       if (authProvider.currentUser != null) {
//         setState(() {
//           _nameController.text = authProvider.currentUser!.displayName ?? 'User';
//           _emailController.text = authProvider.currentUser!.email ?? '';
//         });
//       }
//     });
//   }
//
//   @override
//   void dispose() {
//     _nameController.dispose();
//     _emailController.dispose();
//     _passwordController.dispose();
//     _confirmPasswordController.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.black,
//       appBar: AppBar(
//         backgroundColor: Colors.black,
//         foregroundColor: Colors.white,
//         elevation: 0,
//         toolbarHeight: 100,
//         title: const AppBarLogoWidget(),
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back),
//           onPressed: () => context.go('/profile'),
//         ),
//         actions: [
//           TextButton(
//             onPressed: _saveProfile,
//             child: const Text(
//               'Save',
//               style: TextStyle(
//                 color: AppTheme.primaryColor,
//                 fontSize: 16,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//           ),
//         ],
//       ),
//       body: SingleChildScrollView(
//         padding: const EdgeInsets.all(16),
//         child: Form(
//           key: _formKey,
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // Personal Information Section
//               _buildSectionTitle('Personal Information'),
//               const SizedBox(height: 16),
//
//               // Name Field
//               TextFormField(
//                 controller: _nameController,
//                 style: const TextStyle(color: Colors.white),
//                 decoration: const InputDecoration(
//                   labelText: 'Full Name',
//                   labelStyle: TextStyle(color: Colors.grey),
//                   border: OutlineInputBorder(),
//                   enabledBorder: OutlineInputBorder(
//                     borderSide: BorderSide(color: Colors.grey),
//                   ),
//                   focusedBorder: OutlineInputBorder(
//                     borderSide: BorderSide(color: AppTheme.primaryColor),
//                   ),
//                   prefixIcon: Icon(Icons.person, color: AppTheme.primaryColor),
//                 ),
//                 validator: (value) {
//                   if (value == null || value.isEmpty) {
//                     return 'Please enter your full name';
//                   }
//                   return null;
//                 },
//               ),
//               const SizedBox(height: 16),
//
//               // Email Field (Locked)
//               TextFormField(
//                 controller: _emailController,
//                 style: const TextStyle(color: Colors.white),
//                 keyboardType: TextInputType.emailAddress,
//                 enabled: false, // Locked field
//                 decoration: const InputDecoration(
//                   labelText: 'Email Address',
//                   labelStyle: TextStyle(color: Colors.grey),
//                   border: OutlineInputBorder(),
//                   enabledBorder: OutlineInputBorder(
//                     borderSide: BorderSide(color: Colors.grey),
//                   ),
//                   focusedBorder: OutlineInputBorder(
//                     borderSide: BorderSide(color: AppTheme.primaryColor),
//                   ),
//                   prefixIcon: Icon(Icons.email, color: AppTheme.primaryColor),
//                   suffixIcon: Icon(Icons.lock, color: Colors.grey, size: 18),
//                 ),
//               ),
//               const SizedBox(height: 24),
//
//               // Password Section
//               _buildSectionTitle('Change Password'),
//               const SizedBox(height: 16),
//
//               // New Password Field
//               TextFormField(
//                 controller: _passwordController,
//                 style: const TextStyle(color: Colors.white),
//                 obscureText: _obscurePassword,
//                 decoration: InputDecoration(
//                   labelText: 'New Password',
//                   labelStyle: const TextStyle(color: Colors.grey),
//                   border: const OutlineInputBorder(),
//                   enabledBorder: const OutlineInputBorder(
//                     borderSide: BorderSide(color: Colors.grey),
//                   ),
//                   focusedBorder: const OutlineInputBorder(
//                     borderSide: BorderSide(color: AppTheme.primaryColor),
//                   ),
//                   prefixIcon: const Icon(Icons.lock, color: AppTheme.primaryColor),
//                   suffixIcon: IconButton(
//                     icon: Icon(
//                       _obscurePassword ? Icons.visibility_off : Icons.visibility,
//                       color: Colors.grey,
//                     ),
//                     onPressed: () {
//                       setState(() {
//                         _obscurePassword = !_obscurePassword;
//                       });
//                     },
//                   ),
//                 ),
//                 validator: (value) {
//                   if (value != null && value.isNotEmpty && value.length < 6) {
//                     return 'Password must be at least 6 characters';
//                   }
//                   return null;
//                 },
//               ),
//               const SizedBox(height: 16),
//
//               // Confirm Password Field
//               TextFormField(
//                 controller: _confirmPasswordController,
//                 style: const TextStyle(color: Colors.white),
//                 obscureText: _obscureConfirmPassword,
//                 decoration: InputDecoration(
//                   labelText: 'Confirm Password',
//                   labelStyle: const TextStyle(color: Colors.grey),
//                   border: const OutlineInputBorder(),
//                   enabledBorder: const OutlineInputBorder(
//                     borderSide: BorderSide(color: Colors.grey),
//                   ),
//                   focusedBorder: const OutlineInputBorder(
//                     borderSide: BorderSide(color: AppTheme.primaryColor),
//                   ),
//                   prefixIcon: const Icon(Icons.lock_outline, color: AppTheme.primaryColor),
//                   suffixIcon: IconButton(
//                     icon: Icon(
//                       _obscureConfirmPassword ? Icons.visibility_off : Icons.visibility,
//                       color: Colors.grey,
//                     ),
//                     onPressed: () {
//                       setState(() {
//                         _obscureConfirmPassword = !_obscureConfirmPassword;
//                       });
//                     },
//                   ),
//                 ),
//                 validator: (value) {
//                   if (_passwordController.text.isNotEmpty && value != _passwordController.text) {
//                     return 'Passwords do not match';
//                   }
//                   return null;
//                 },
//               ),
//               const SizedBox(height: 32),
//
//               // Save Button
//               SizedBox(
//                 width: double.infinity,
//                 child: ElevatedButton(
//                   onPressed: _isLoading ? null : _saveProfile,
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: AppTheme.primaryColor,
//                     foregroundColor: Colors.black,
//                     padding: const EdgeInsets.symmetric(vertical: 16),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                   ),
//                   child: _isLoading
//                       ? const SizedBox(
//                           height: 20,
//                           width: 20,
//                           child: CircularProgressIndicator(
//                             color: Colors.black,
//                             strokeWidth: 2,
//                           ),
//                         )
//                       : const Text(
//                           'Save Changes',
//                           style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
//                         ),
//                 ),
//               ),
//               const SizedBox(height: 16),
//
//               // Cancel Button
//               SizedBox(
//                 width: double.infinity,
//                 child: TextButton(
//                   onPressed: () => context.go('/profile'),
//                   child: const Text(
//                     'Cancel',
//                     style: TextStyle(
//                       color: Colors.grey,
//                       fontSize: 16,
//                     ),
//                   ),
//                 ),
//               ),
//               const SizedBox(height: 32),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildSectionTitle(String title) {
//     return Text(
//       title,
//       style: const TextStyle(
//         color: Colors.white,
//         fontSize: 18,
//         fontWeight: FontWeight.bold,
//       ),
//     );
//   }
//
//   // Removed _selectDate method as it's no longer needed
//
//   // Removed _changeProfilePicture method as it's no longer needed
//
//   void _saveProfile() async {
//     if (_formKey.currentState!.validate()) {
//       setState(() {
//         _isLoading = true;
//       });
//
//       try {
//         final authProvider = context.read<AuthProvider>();
//
//         // Update display name if changed
//         if (authProvider.currentUser != null &&
//             authProvider.currentUser!.displayName != _nameController.text) {
//           await authProvider.currentUser!.updateDisplayName(_nameController.text);
//         }
//
//         // Update password if provided
//         if (_passwordController.text.isNotEmpty) {
//           // This is a simplified example - in a real app, you would need to re-authenticate
//           // the user before changing password and handle errors appropriately
//           await authProvider.currentUser!.updatePassword(_passwordController.text);
//         }
//
//         // Show different messages based on whether password was changed
//         final String message = _passwordController.text.isNotEmpty
//             ? 'Profile and password updated successfully!'
//             : 'Profile updated successfully!';
//
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(message),
//             backgroundColor: Colors.green,
//           ),
//         );
//
//         // Navigate back to profile screen
//         context.go('/profile');
//       } catch (e) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Error updating profile: ${e.toString()}'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       } finally {
//         setState(() {
//           _isLoading = false;
//         });
//       }
//     }
//   }
// }
