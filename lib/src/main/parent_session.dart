part of 'package:edubus/main.dart';

class ParentSessionPage extends StatefulWidget {
  final int parentId;
  final String parentEmail;
  final String apiBaseUrl;
  const ParentSessionPage({
    super.key,
    required this.parentId,
    required this.parentEmail,
    required this.apiBaseUrl,
  });

  @override
  State<ParentSessionPage> createState() => _ParentSessionPageState();
}

class _ParentSessionPageState extends State<ParentSessionPage> {
  @override
  void initState() {
    super.initState();
    _chatBus.start(
      parentId: widget.parentId,
      parentEmail: widget.parentEmail,
    );
  }

  @override
  void dispose() {
    _chatBus.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const surface2 = Color(0xFF1A2235);
    const accent = Color(0xFF3B82F6);
    const accent2 = Color(0xFF06B6D4);
    const text2 = Color(0xFF94A3B8);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace parent'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bonjour, ${widget.parentEmail}',
              style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'Accès rapide',
              style: TextStyle(color: text2),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.1,
                children: [
                  _ParentTile(
                    icon: Icons.chat_bubble_outline,
                    title: 'Chat',
                    subtitle: 'Messages bus/école',
                    gradient: const [accent, accent2],
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ParentChatScreen(
                            parentId: widget.parentId,
                            parentEmail: widget.parentEmail,
                            apiBaseUrl: widget.apiBaseUrl,
                          ),
                        ),
                      );
                    },
                  ),
                  const _ParentTile(
                    icon: Icons.directions_bus,
                    title: 'Bus',
                    subtitle: 'Suivi trajet',
                    gradient: [surface2, surface2],
                  ),
                  _ParentTile(
                    icon: Icons.quiz_outlined,
                    title: 'Résultats Quiz',
                    subtitle: 'Scores de vos enfants',
                    gradient: const [Color(0xFF8B5CF6), Color(0xFF6366F1)],
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ParentQuizResultsScreen(
                            parentId: widget.parentId,
                            apiBaseUrl: widget.apiBaseUrl,
                          ),
                        ),
                      );
                    },
                  ),
                  const _ParentTile(
                    icon: Icons.notifications_none,
                    title: 'Alertes',
                    subtitle: 'Notifications',
                    gradient: [surface2, surface2],
                  ),
                  const _ParentTile(
                    icon: Icons.school_outlined,
                    title: 'Présence',
                    subtitle: 'Arrivées / départs',
                    gradient: [surface2, surface2],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ParentTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Color> gradient;
  final VoidCallback? onTap;
  const _ParentTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const border = Color(0xFF243049);
    const text2 = Color(0xFF94A3B8);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient,
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: Colors.white),
            ),
            const Spacer(),
            Text(
              title,
              style: GoogleFonts.syne(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(color: text2, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
