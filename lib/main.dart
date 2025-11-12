// lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Firebase Auth Demo',
      theme: ThemeData(primarySwatch: Colors.indigo),
      home: const AuthGate(),
    );
  }
}

// This widget listens to auth state and shows appropriate screen.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = snapshot.data;
        if (user == null) {
          return const LoginScreen();
        } else {
          return ProfileScreen(user: user);
        }
      },
    );
  }
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<UserCredential> register(String email, String password) {
    return _auth.createUserWithEmailAndPassword(email: email, password: password);
  }

  Future<UserCredential> signIn(String email, String password) {
    return _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> signOut() {
    return _auth.signOut();
  }

  User? currentUser() => _auth.currentUser;

  Future<void> updatePassword(String newPassword) async {
    final user = _auth.currentUser;
    if (user == null) throw FirebaseAuthException(code: 'no-user', message: 'No user signed in');
    await user.updatePassword(newPassword);
    await _auth.currentUser?.reload();
  }
}

// ---------------------- Login Screen ----------------------
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}
class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailC = TextEditingController();
  final _passC  = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailC.dispose();
    _passC.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    try {
      await AuthService().signIn(_emailC.text.trim(), _passC.text.trim());
      // On success, StreamBuilder in AuthGate will navigate to ProfileScreen.
    } on FirebaseAuthException catch (e) {
      setState(() { _error = e.message ?? 'Auth error: ${e.code}'; });
    } catch (e) {
      setState(() { _error = e.toString(); });
    } finally {
      setState(() { _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Card(
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Welcome — sign in', style: TextStyle(fontSize: 20)),
                const SizedBox(height: 12),
                Form(
                  key: _formKey,
                  child: Column(children: [
                    TextFormField(
                      controller: _emailC,
                      decoration: const InputDecoration(labelText: 'Email'),
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Enter email';
                        if (!v.contains('@')) return 'Enter valid email';
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _passC,
                      decoration: const InputDecoration(labelText: 'Password'),
                      obscureText: true,
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Enter password';
                        if (v.length < 6) return 'Password >= 6 chars';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading ? const SizedBox(width:20, height:20, child: CircularProgressIndicator(strokeWidth:2,)) : const Text('Sign In'),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
                  },
                  child: const Text('Don\'t have an account? Register'),
                )
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------- Register Screen ----------------------
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}
class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailC = TextEditingController();
  final _passC  = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailC.dispose();
    _passC.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    try {
      await AuthService().register(_emailC.text.trim(), _passC.text.trim());
      // After register Firebase signs in the user, the AuthGate will detect and show ProfileScreen
      Navigator.of(context).pop(); // pop register screen, AuthGate will show profile
    } on FirebaseAuthException catch (e) {
      setState(() { _error = e.message ?? 'Auth error: ${e.code}'; });
    } catch (e) {
      setState(() { _error = e.toString(); });
    } finally {
      setState(() { _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Card(
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Create account', style: TextStyle(fontSize: 20)),
                const SizedBox(height: 12),
                Form(
                  key: _formKey,
                  child: Column(children: [
                    TextFormField(
                      controller: _emailC,
                      decoration: const InputDecoration(labelText: 'Email'),
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Enter email';
                        if (!v.contains('@')) return 'Enter valid email';
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _passC,
                      decoration: const InputDecoration(labelText: 'Password'),
                      obscureText: true,
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Enter password';
                        if (v.length < 6) return 'Password >= 6 chars';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: _loading ? null : _register,
                      child: _loading ? const SizedBox(width:20, height:20, child: CircularProgressIndicator(strokeWidth:2,)) : const Text('Register'),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------- Profile Screen ----------------------
class ProfileScreen extends StatefulWidget {
  final User user;
  const ProfileScreen({super.key, required this.user});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}
class _ProfileScreenState extends State<ProfileScreen> {
  final _newPassC = TextEditingController();
  bool _changing = false;
  String? _message;

  @override
  void dispose() {
    _newPassC.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    await AuthService().signOut();
    // After signOut, authStream in AuthGate will show LoginScreen; to be safe, clear navigation:
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
  }

  Future<void> _changePassword() async {
    final val = _newPassC.text.trim();
    if (val.length < 6) {
      setState(() { _message = 'Password must be at least 6 characters'; });
      return;
    }
    setState(() { _changing = true; _message = null; });
    try {
      await AuthService().updatePassword(val);
      setState(() { _message = 'Password changed successfully. Please login again.'; });
      // force sign out after password change to re-auth requirement
      await AuthService().signOut();
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
    } on FirebaseAuthException catch (e) {
      setState(() { _message = e.message ?? 'Error: ${e.code}'; });
    } catch (e) {
      setState(() { _message = e.toString(); });
    } finally {
      setState(() { _changing = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.user.email ?? '(no email)';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Signed in as:', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(email, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 8),
          const Text('Change password', style: TextStyle(fontSize: 16)),
          const SizedBox(height: 8),
          TextField(
            controller: _newPassC,
            decoration: const InputDecoration(labelText: 'New password (>= 6 chars)'),
            obscureText: true,
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _changing ? null : _changePassword,
            child: _changing ? const SizedBox(width:20, height:20, child: CircularProgressIndicator(strokeWidth:2)) : const Text('Change Password'),
          ),
          const SizedBox(height: 12),
          if (_message != null) Text(_message!, style: const TextStyle(color: Colors.red)),
        ]),
      ),
    );
  }
}
