import 'package:flutter/material.dart';

import '../app_services.dart';
import '../l10n/mg.dart';
import '../services/financement_summary_service.dart';
import '../widgets/app_title.dart';
import 'depense_screen.dart';
import 'fidirana_screen.dart';
import 'financement_config_screen.dart';

/// Menu Financement : solde (rentrées moins dépenses), montants de loyer et
/// de droit d'admission, rentrées libres (dons, cotisations) et dépenses. Le
/// suivi lié à un malade (loyer, droit d'admission) se fait depuis sa propre
/// fiche, pas d'ici.
class FinancementHomeScreen extends StatefulWidget {
  const FinancementHomeScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<FinancementHomeScreen> createState() => _FinancementHomeScreenState();
}

class _FinancementHomeScreenState extends State<FinancementHomeScreen> {
  FinancementPeriod _period = FinancementPeriod.tout;
  late Future<FinancementSummary> _summary =
      widget.services.financementSummary.summary(_period);

  void _changePeriod(FinancementPeriod period) {
    setState(() {
      _period = period;
      _summary = widget.services.financementSummary.summary(period);
    });
  }

  String _ar(double n) => '${n.toStringAsFixed(0)} Ar';

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    // Revenir d'un sous-écran (types, rentrée libre, dépense) a pu changer
    // le solde : le recalculer avec la période actuelle.
    if (!mounted) return;
    setState(() {
      _summary = widget.services.financementSummary.summary(_period);
    });
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(title: const AppTitle(Mg.financement)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<FinancementPeriod>(
                    // FittedBox : le texte est agrandi jusqu'à ×1.6 par
                    // l'app (voir main.dart), et un mot sans espace comme
                    // "Rehetra" se coupait au milieu au lieu de rétrécir.
                    segments: const [
                      ButtonSegment(
                        value: FinancementPeriod.tout,
                        label: FittedBox(child: Text(Mg.filterAll)),
                      ),
                      ButtonSegment(
                        value: FinancementPeriod.anneeEnCours,
                        label: FittedBox(child: Text(Mg.financementPeriodYear)),
                      ),
                      ButtonSegment(
                        value: FinancementPeriod.moisEnCours,
                        label: FittedBox(child: Text(Mg.financementPeriodMonth)),
                      ),
                    ],
                    selected: {_period},
                    onSelectionChanged: (s) => _changePeriod(s.first),
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder<FinancementSummary>(
                    future: _summary,
                    builder: (context, snapshot) {
                      final s = snapshot.data;
                      if (s == null) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }
                      final soldeColor = s.solde < 0
                          ? Theme.of(context).colorScheme.error
                          : null;
                      return Column(
                        children: [
                          _SummaryRow(Mg.financementTotalRentrees, _ar(s.totalRentrees)),
                          _SummaryRow(Mg.financementTotalDepenses, _ar(s.totalDepenses)),
                          const Divider(),
                          _SummaryRow(
                            Mg.financementBalance,
                            _ar(s.solde),
                            bold: true,
                            color: soldeColor,
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              title: const Text(Mg.financementConfigTitle),
              onTap: () => _open(
                FinancementConfigScreen(service: widget.services.financementConfig),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              title: const Text(Mg.fidiranaTitle),
              onTap: () => _open(
                FidiranaScreen(service: widget.services.entreeFinanciere),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              title: const Text(Mg.depenseTitle),
              onTap: () => _open(DepenseScreen(service: widget.services.depense)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Libellé au-dessus de la valeur plutôt que côte à côte : les libellés en
/// malgache sont trop longs pour tenir sur une ligne avec le montant, à la
/// largeur d'un téléphone (même disposition que `InfoRow`).
class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value, {this.bold = false, this.color});

  final String label;
  final String value;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: bold ? 22 : 17,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: color ?? scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
