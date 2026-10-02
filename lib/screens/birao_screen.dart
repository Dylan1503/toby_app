import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/birao_service.dart';
import '../widgets/app_title.dart';
import 'birao_form_screen.dart';

/// Les 7 postes du Birao : composition actuelle, chacun modifiable.
class BiraoScreen extends StatefulWidget {
  const BiraoScreen({super.key, required this.service});

  final BiraoService service;

  @override
  State<BiraoScreen> createState() => _BiraoScreenState();
}

class _BiraoScreenState extends State<BiraoScreen> {
  late Future<List<MembreBirao>> _future = widget.service.list();

  Future<void> _open(MembreBirao membre) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => BiraoFormScreen(service: widget.service, membre: membre),
    ));
    if (mounted) {
      setState(() {
        _future = widget.service.list();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppTitle(Mg.bureauTitle)),
      body: FutureBuilder<List<MembreBirao>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final membres = snapshot.data ?? const [];
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: membres.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final m = membres[i];
              return Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  title: Text(Mg.biraoPoste(m.poste)),
                  subtitle: Text(m.anarana ?? Mg.bureauEmpty),
                  trailing: const Icon(Icons.chevron_right, size: 30),
                  onTap: () => _open(m),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
