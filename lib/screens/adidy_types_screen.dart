import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/type_adidy_service.dart';
import '../widgets/empty_message.dart';
import '../widgets/app_title.dart';
import 'adidy_type_detail_screen.dart';
import 'adidy_type_form_screen.dart';

/// Les types d'adidy configurés pour ce Toby : un onglet Mpiandry, un onglet
/// Fiangonana (chacun sa propre liste, sa propre cible annuelle).
class AdidyTypesScreen extends StatefulWidget {
  const AdidyTypesScreen({super.key, required this.service});

  final TypeAdidyService service;

  @override
  State<AdidyTypesScreen> createState() => _AdidyTypesScreenState();
}

class _AdidyTypesScreenState extends State<AdidyTypesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  late Future<List<TypeAdidy>> _mpiandryTypes = _load(true);
  late Future<List<TypeAdidy>> _fiangonanaTypes = _load(false);

  Future<List<TypeAdidy>> _load(bool pourMpiandry) =>
      widget.service.list(pourMpiandry: pourMpiandry);

  void _reload() {
    setState(() {
      _mpiandryTypes = _load(true);
      _fiangonanaTypes = _load(false);
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const AppTitle(Mg.adidyTypes),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: Mg.adidyForMpiandry),
            Tab(text: Mg.adidyForFiangonana),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        // l'onglet actif détermine le destinataire du type créé
        onPressed: () => _open(AdidyTypeFormScreen(
          service: widget.service,
          pourMpiandry: _tabs.index == 0,
        )),
        label: const Text(Mg.newAdidyType),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _TypeList(
            future: _mpiandryTypes,
            emptyText: Mg.noAdidyTypes,
            onTap: (t) => _open(AdidyTypeDetailScreen(service: widget.service, type: t)),
          ),
          _TypeList(
            future: _fiangonanaTypes,
            emptyText: Mg.noAdidyTypesFiangonana,
            onTap: (t) => _open(AdidyTypeDetailScreen(service: widget.service, type: t)),
          ),
        ],
      ),
    );
  }
}

class _TypeList extends StatelessWidget {
  const _TypeList({
    required this.future,
    required this.emptyText,
    required this.onTap,
  });

  final Future<List<TypeAdidy>> future;
  final String emptyText;
  final void Function(TypeAdidy) onTap;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<TypeAdidy>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final types = snapshot.data ?? const [];
        if (types.isEmpty) return EmptyMessage(emptyText);
        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 110, top: 8),
          itemCount: types.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final t = types[i];
            return ListTile(
              title: Text(t.nom),
              subtitle: Text(
                '${Mg.periodiciteLabel(t.periodicite)} · '
                '${t.cibleRepetee ? Mg.adidyCibleMensuelleLabel : Mg.adidyCibleLabel} '
                '${t.cible.toStringAsFixed(0)}'
                '${t.unite == null ? '' : ' ${t.unite}'}',
              ),
              onTap: () => onTap(t),
            );
          },
        );
      },
    );
  }
}
