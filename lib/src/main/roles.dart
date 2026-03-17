part of 'package:edubus/main.dart';

class ChauffeurSessionPage extends StatelessWidget {
  const ChauffeurSessionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chauffeur')),
      body: const Center(child: Text('session chauffeur')),
    );
  }
}

class EleveSessionPage extends StatelessWidget {
  final int eleveId;
  final String eleveEmail;
  final String apiBaseUrl;

  const EleveSessionPage({
    super.key,
    required this.eleveId,
    required this.eleveEmail,
    required this.apiBaseUrl,
  });

  @override
  Widget build(BuildContext context) {
    return _EleveSessionScaffold(
      eleveId: eleveId,
      eleveEmail: eleveEmail,
      apiBaseUrl: apiBaseUrl,
    );
  }
}

class _EleveSessionScaffold extends StatefulWidget {
  final int eleveId;
  final String eleveEmail;
  final String apiBaseUrl;
  const _EleveSessionScaffold({
    required this.eleveId,
    required this.eleveEmail,
    required this.apiBaseUrl,
  });

  @override
  State<_EleveSessionScaffold> createState() => _EleveSessionScaffoldState();
}

class _EleveSessionScaffoldState extends State<_EleveSessionScaffold> {
  late final EleveSessionController _controller = EleveSessionController();

  @override
  void initState() {
    super.initState();
    _controller.start(idEleve: widget.eleveId, apiBaseUrl: widget.apiBaseUrl);
  }

  @override
  void dispose() {
    _controller.stop();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Élève')),
      body: EleveDashboard(controller: _controller),
    );
  }
}
