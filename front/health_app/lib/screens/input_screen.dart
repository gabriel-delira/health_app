import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/sign.dart';
import '../providers/diagnosis_provider.dart';
import 'results_screen.dart';

class InputScreen extends ConsumerStatefulWidget {
  const InputScreen({super.key});

  @override
  ConsumerState<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends ConsumerState<InputScreen> {
  final _symptomController = TextEditingController();
  final _signNameController = TextEditingController();
  final _signValueController = TextEditingController();
  final _locationController = TextEditingController();

  final List<String> _symptoms = [];
  final List<Sign> _signs = [];

  void _addSymptom() {
    final text = _symptomController.text.trim();
    if (text.isEmpty) return;
    setState(() => _symptoms.add(text));
    _symptomController.clear();
  }

  void _addSign() {
    final name = _signNameController.text.trim();
    final value = _signValueController.text.trim();
    if (name.isEmpty) return;
    setState(() => _signs.add(Sign(name: name, value: value)));
    _signNameController.clear();
    _signValueController.clear();
  }

  Future<void> _analyze() async {
    final location = _locationController.text.trim();
    await ref
        .read(diagnosisProvider.notifier)
        .analyze(_symptoms, _signs, location: location.isEmpty ? null : location);
    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ResultsScreen()),
      );
    }
  }

  @override
  void dispose() {
    _symptomController.dispose();
    _signNameController.dispose();
    _signValueController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canAnalyze = _symptoms.isNotEmpty || _signs.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nova Consulta'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Sintomas ──────────────────────────────────────────────────
            Text('Sintomas', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _symptomController,
                    decoration: const InputDecoration(
                      hintText: 'Ex: dor torácica em aperto',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _addSymptom(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _addSymptom,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            if (_symptoms.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: _symptoms
                    .map(
                      (s) => Chip(
                        label: Text(s),
                        onDeleted: () => setState(() => _symptoms.remove(s)),
                      ),
                    )
                    .toList(),
              ),
            ],

            const SizedBox(height: 24),

            // ── Sinais ────────────────────────────────────────────────────
            Text('Sinais', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _signNameController,
                    decoration: const InputDecoration(
                      hintText: 'Nome (ex: FC)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _signValueController,
                    decoration: const InputDecoration(
                      hintText: 'Valor + unidade (ex: 38°C) — opcional',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _addSign(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _addSign,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            if (_signs.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...(_signs.map(
                (s) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.monitor_heart_outlined),
                  title: Text(s.name),
                  subtitle: Text(s.value),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => setState(() => _signs.remove(s)),
                  ),
                ),
              )),
            ],

            const SizedBox(height: 24),

            // ── Localização ───────────────────────────────────────────────
            Text('Localização', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Opcional — ajuda a considerar doenças endêmicas da região',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _locationController,
              decoration: const InputDecoration(
                hintText: 'Ex: Brasil, Argentina, Europa',
                border: OutlineInputBorder(),
                isDense: true,
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),

            const SizedBox(height: 32),

            // ── Botão Analisar ────────────────────────────────────────────
            FilledButton.icon(
              onPressed: canAnalyze ? _analyze : null,
              icon: const Icon(Icons.search),
              label: const Text('Analisar'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
