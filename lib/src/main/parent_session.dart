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
    _chatBus.start(parentId: widget.parentId, parentEmail: widget.parentEmail);
  }

  @override
  void dispose() {
    _chatBus.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF3B82F6);
    const accent2 = Color(0xFF06B6D4);
    const accent3 = Color(0xFF8B5CF6);
    const accent4 = Color(0xFF10B981);
    const warm = Color(0xFFF59E0B);
    const text2 = Color(0xFF94A3B8);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Espace parent',
          style: GoogleFonts.syne(fontWeight: FontWeight.w700),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bonjour, ${widget.parentEmail}',
              style: GoogleFonts.syne(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text('Accès rapide', style: TextStyle(color: text2)),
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
                    iconBackground: const [accent, accent2],
                    title: 'Chat',
                    subtitle: 'Messages bus/école',
                    gradient: const [Color(0xFF172554), Color(0xFF0F172A)],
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
                  _ParentTile(
                    icon: Icons.directions_bus_rounded,
                    iconBackground: const [accent3, accent2],
                    title: 'Bus',
                    subtitle: 'Suivi trajet',
                    gradient: const [Color(0xFF111827), Color(0xFF1E293B)],
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ParentBusTrackingScreen(
                            parentId: widget.parentId,
                            apiBaseUrl: widget.apiBaseUrl,
                          ),
                        ),
                      );
                    },
                  ),
                  _ParentTile(
                    icon: Icons.quiz_outlined,
                    iconBackground: const [Color(0xFF7C3AED), accent3],
                    title: 'Résultats Quiz',
                    subtitle: 'Scores de vos enfants',
                    gradient: const [Color(0xFF312E81), Color(0xFF4C1D95)],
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
                  _ParentTile(
                    icon: Icons.notifications_none_rounded,
                    iconBackground: const [warm, Color(0xFFF97316)],
                    title: 'Alertes',
                    subtitle: 'Notifications',
                    gradient: const [Color(0xFF1F2937), Color(0xFF111827)],
                  ),
                  _ParentTile(
                    icon: Icons.fact_check_outlined,
                    iconBackground: const [accent4, Color(0xFF22C55E)],
                    title: 'Présence',
                    subtitle: 'Arrivées / départs',
                    gradient: const [Color(0xFF052E16), Color(0xFF064E3B)],
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ParentPresenceScreen(
                            parentId: widget.parentId,
                            apiBaseUrl: widget.apiBaseUrl,
                          ),
                        ),
                      );
                    },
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
  final List<Color> iconBackground;
  final VoidCallback? onTap;
  const _ParentTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.iconBackground,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const border = Color(0xFF243049);
    const text2 = Color(0xFFCBD5E1);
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
          boxShadow: [
            BoxShadow(
              color: gradient.first.withValues(alpha: 0.24),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: iconBackground,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: iconBackground.first.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(icon, size: 20, color: Colors.white),
            ),
            const Spacer(),
            Text(
              title,
              style: GoogleFonts.syne(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: text2, fontSize: 12)),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.bottomRight,
              child: Icon(
                onTap == null
                    ? Icons.lock_outline
                    : Icons.arrow_forward_ios_rounded,
                size: 14,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
