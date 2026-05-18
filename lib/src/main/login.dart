part of 'package:edubus/main.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool loading = false;
  String? error;
  String get apiBaseUrl {
    if (kIsWeb) return 'http://localhost/edubus-admin';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2/edubus-admin';
    }
    return 'http://localhost/edubus-admin';
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = emailController.text.trim();
    final password = passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() {
        error = 'Veuillez saisir email et mot de passe';
      });
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final headers = {'Accept': 'application/json'};
      Future<http.Response> post(Uri u) =>
          http.post(u, headers: headers, body: {'email': email, 'password': password})
              .timeout(const Duration(seconds: 12));

      final base = apiBaseUrl;
      final tries = <Uri>[
        Uri.parse('$base/api/login.php'),
        Uri.parse('$base/login.php'),
        if (kIsWeb) Uri.parse('http://127.0.0.1/edubus-admin/api/login.php'),
        if (kIsWeb) Uri.parse('http://127.0.0.1/edubus-admin/login.php'),
        if (kIsWeb) Uri.parse('http://localhost:8080/edubus-admin/api/login.php'),
        if (kIsWeb) Uri.parse('http://localhost:8080/edubus-admin/login.php'),
        if (!kIsWeb) Uri.parse('http://10.0.2.2:8080/edubus-admin/api/login.php'),
        if (!kIsWeb) Uri.parse('http://10.0.2.2:8080/edubus-admin/login.php'),
      ];

      http.Response? effective;
      String? effectiveBase;
      for (final u in tries) {
        try {
          final r = await post(u);
          if (r.statusCode != 404) {
            effective = r;
            // Extract the base URL from the working URI
            final uriStr = u.toString();
            effectiveBase = uriStr.split('/api/').first;
            if (effectiveBase.endsWith('/login.php')) {
               effectiveBase = effectiveBase.substring(0, effectiveBase.length - 10);
            }
            if (effectiveBase.endsWith('/')) {
               effectiveBase = effectiveBase.substring(0, effectiveBase.length - 1);
            }
            break;
          }
        } catch (e) {
          continue;
        }
      }

      final workingBase = effectiveBase ?? apiBaseUrl;

      if (effective != null && effective.statusCode == 200) {
        final data = json.decode(effective.body);
        final success = data is Map && data['success'] == true;
        if (success) {
          final role = (data['role'] ?? '').toString().toLowerCase();
          if (role == 'parent') {
            if (!mounted) return;
            final id = data['id'] is int ? data['id'] as int : int.tryParse((data['id'] ?? '').toString()) ?? 0;
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ParentSessionPage(
                  parentId: id,
                  parentEmail: email,
                  apiBaseUrl: workingBase,
                ),
              ),
            );
            return;
          } else if (role == 'chauffeur' || role == 'driver') {
            if (!mounted) return;
            final id = data['id'] is int ? data['id'] as int : int.tryParse((data['id'] ?? '').toString()) ?? 0;
            Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => ChauffeurSessionPage(
                      chauffeurId: id,
                      apiBaseUrl: workingBase,
                    )));
            return;
          } else if (role == 'eleve' || role == 'student') {
            if (!mounted) return;
            final id = data['id'] is int ? data['id'] as int : int.tryParse((data['id'] ?? '').toString()) ?? 0;
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => EleveSessionPage(
                  eleveId: id,
                  eleveEmail: email,
                  apiBaseUrl: workingBase,
                ),
              ),
            );
            return;
          } else {
            setState(() {
              error = 'Rôle inconnu';
            });
          }
        } else {
          setState(() {
            error = (data is Map && data['message'] is String) ? data['message'] : 'Identifiants invalides';
          });
        }
      } else if (effective != null) {
        final eff = effective;
        final code = eff.statusCode;
        setState(() {
          error = code == 404 ? 'Endpoint introuvable (404)' : 'Erreur serveur $code';
        });
      } else {
        setState(() { error = 'Aucune réponse du serveur'; });
      }
    } catch (e) {
      final isWeb = kIsWeb;
      final msg = isWeb ? 'Connexion impossible (vérifiez CORS/URL serveur)' : 'Connexion impossible';
      setState(() { error = msg; });
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: _LoginCard(
              emailController: emailController,
              passwordController: passwordController,
              loading: loading,
              error: error,
              onSubmit: _submit,
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginCard extends StatelessWidget {
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool loading;
  final String? error;
  final VoidCallback onSubmit;
  const _LoginCard({
    required this.emailController,
    required this.passwordController,
    required this.loading,
    required this.error,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    const border = Color(0xFF243049);
    const text2 = Color(0xFF94A3B8);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _Logo(),
        const SizedBox(height: 24),
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Connexion',
                    style: GoogleFonts.syne(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Veuillez saisir vos identifiants',
                    style: TextStyle(color: text2),
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Mot de passe'),
                ),
                const SizedBox(height: 12),
                if (error != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      border: Border.all(color: border),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(error!, style: const TextStyle(color: Colors.red)),
                  ),
                  const SizedBox(height: 8),
                ],
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: loading ? null : onSubmit,
                    child: loading
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Se connecter'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();
  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF3B82F6);
    const accent2 = Color(0xFF06B6D4);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [accent, accent2],
            ),
          ),
          alignment: Alignment.center,
          child: const Icon(Icons.directions_bus, size: 18, color: Colors.white),
        ),
        const SizedBox(width: 10),
        RichText(
          text: TextSpan(
            style: GoogleFonts.syne(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
            children: const [
              TextSpan(text: 'edu'),
              TextSpan(text: 'bus', style: TextStyle(color: accent2)),
            ],
          ),
        ),
      ],
    );
  }
}
