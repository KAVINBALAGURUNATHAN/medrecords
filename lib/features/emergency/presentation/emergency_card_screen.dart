import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/option_chip.dart';
import '../../../core/widgets/states.dart';
import '../../documents/domain/medical_document.dart';
import '../../medicines/domain/medication_plan.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/person_widgets.dart';
import '../data/emergency_actions.dart';
import '../domain/emergency_card.dart';
import '../domain/emergency_details.dart';
import '../domain/emergency_text.dart';
import 'emergency_card_view.dart';
import 'emergency_edit_screen.dart';
import 'text_preview_screen.dart';

/// One person's emergency card, with a person picker ("Me" first). Behind
/// the app lock like every other screen.
class EmergencyCardScreen extends StatefulWidget {
  const EmergencyCardScreen({
    super.key,
    this.initialPersonId,
    this.dialer = const UrlLauncherDialer(),
    this.sharer = const OsTextSharer(),
    this.clock = appNow,
  });

  final int? initialPersonId;
  final PhoneDialer dialer;
  final TextSharer sharer;
  final DateTime Function() clock;

  @override
  State<EmergencyCardScreen> createState() => _EmergencyCardScreenState();
}

class _EmergencyCardScreenState extends State<EmergencyCardScreen> {
  Stream<List<Person>>? _people;
  Stream<Map<int, EmergencyDetails>>? _cards;
  Stream<List<MedicalDocument>>? _documents;
  Stream<List<MedicationPlan>>? _plans;
  int? _selectedId;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.initialPersonId;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _people ??= scope.people?.watchAll() ?? Stream.value(const []);
    _cards ??= scope.emergency?.watchAll() ?? Stream.value(const {});
    _documents ??= scope.documents.watchSummaries();
    _plans ??= scope.medicines?.watchPlans() ?? Stream.value(const []);
  }

  Future<void> _edit(Person person, EmergencyDetails? existing) async {
    final repo = AppScope.of(context).emergency;
    if (repo == null) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => EmergencyEditScreen(person: person, existing: existing, repository: repo),
    ));
  }

  Future<void> _addPerson() async {
    final repo = AppScope.of(context).people;
    if (repo == null) return;
    final person = await addPersonFlow(context, repo);
    if (person != null && mounted) setState(() => _selectedId = person.id);
  }

  Future<void> _call(String phone) async {
    final messenger = ScaffoldMessenger.of(context);
    final uri = telUri(phone);
    var ok = false;
    if (uri != null) {
      try {
        ok = await widget.dialer.dial(uri);
      } catch (e) {
        AppLogger.error('emergency_call', e);
      }
    }
    if (!ok) {
      messenger.showSnackBar(const SnackBar(
        content: Text('Could not open the phone app. The number is shown on the card.'),
      ));
    }
  }

  void _openShare(EmergencyCard card) {
    final text = emergencyCardText(card);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TextPreviewScreen(
        title: 'Share card',
        intro: 'This is the text that will be shared. You choose the app '
            'and the person in the next step. MedRecords uploads nothing.',
        text: text,
        actionLabel: widget.sharer.canShare ? 'Share' : null,
        actionIcon: Icons.ios_share,
        onAction: (origin) async {
          await widget.sharer.share(text, subject: 'Emergency information', origin: origin);
          AppLogger.event('emergency_card_shared');
        },
      ),
    ));
  }

  void _openCopy(EmergencyCard card) {
    final text = emergencyCardText(card);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TextPreviewScreen(
        title: 'Copy to phone\'s emergency info',
        intro: 'MedRecords cannot change your phone\'s emergency information. '
            'Copy this text and paste it there yourself:',
        steps: phoneEmergencyInfoSteps,
        text: text,
        actionLabel: 'Copy',
        actionIcon: Icons.copy,
        doneMessage: 'Copied. Now paste it into your phone\'s emergency information.',
        onAction: (_) async {
          await widget.sharer.copy(text);
          AppLogger.event('emergency_card_copied');
        },
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Person>>(
      stream: _people,
      builder: (context, peopleSnap) => StreamBuilder<Map<int, EmergencyDetails>>(
        stream: _cards,
        builder: (context, cardsSnap) => StreamBuilder<List<MedicalDocument>>(
          stream: _documents,
          builder: (context, docsSnap) => StreamBuilder<List<MedicationPlan>>(
            stream: _plans,
            builder: (context, plansSnap) => _build(context, peopleSnap, cardsSnap, docsSnap, plansSnap),
          ),
        ),
      ),
    );
  }

  Widget _build(
    BuildContext context,
    AsyncSnapshot<List<Person>> peopleSnap,
    AsyncSnapshot<Map<int, EmergencyDetails>> cardsSnap,
    AsyncSnapshot<List<MedicalDocument>> docsSnap,
    AsyncSnapshot<List<MedicationPlan>> plansSnap,
  ) {
    final error = peopleSnap.error ?? cardsSnap.error ?? docsSnap.error ?? plansSnap.error;
    if (error != null) {
      AppLogger.error('emergency_load', error);
      return _scaffold(body: const ErrorState(message: 'Unable to load the emergency card.'));
    }
    final people = peopleSnap.data;
    final cards = cardsSnap.data;
    final docs = docsSnap.data;
    final plans = plansSnap.data;
    if (people == null || cards == null || docs == null || plans == null) {
      return _scaffold(body: const LoadingState());
    }
    if (people.isEmpty) {
      return _scaffold(
        body: EmptyState(
          icon: Icons.person_add_alt_outlined,
          title: 'Add a family member first',
          message: 'An emergency card belongs to one person. Add yourself '
              '(relation "Me") or a family member.',
          action: AppScope.of(context).people == null
              ? null
              : PrimaryButton(label: 'Add person', icon: Icons.add, onPressed: _addPerson),
        ),
      );
    }
    final ordered = meFirst(people);
    final person = ordered.where((p) => p.id == _selectedId).firstOrNull ?? ordered.first;
    final details = cards[person.id];
    final card = EmergencyCard.build(
      person: person,
      details: details,
      documents: docs,
      plans: plans,
      now: widget.clock(),
    );
    return _scaffold(
      editTarget: () => _edit(person, details),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (ordered.length > 1) ...[
            Semantics(
              container: true,
              label: 'Whose card',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in ordered)
                    OptionChip(
                      label: p.displayName,
                      icon: Icons.person_outline,
                      selected: p.id == person.id,
                      onSelected: () => setState(() => _selectedId = p.id),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          EmergencyCardView(card: card, onCall: _call),
          const SizedBox(height: 16),
          if (details == null)
            PrimaryButton(
              label: 'Fill in emergency card',
              icon: Icons.edit_outlined,
              onPressed: () => _edit(person, null),
            )
          else
            SecondaryButton(
              label: 'Edit card',
              icon: Icons.edit_outlined,
              onPressed: () => _edit(person, details),
            ),
          const SizedBox(height: 12),
          SecondaryButton(label: 'Share card', icon: Icons.ios_share, onPressed: () => _openShare(card)),
          const SizedBox(height: 12),
          SecondaryButton(
            label: 'Copy to phone\'s emergency info',
            icon: Icons.copy,
            onPressed: () => _openCopy(card),
          ),
          const SizedBox(height: 16),
          Text(
            emergencyFooter,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _scaffold({required Widget body, VoidCallback? editTarget}) => Scaffold(
        appBar: AppBar(
          title: const Text('Emergency card'),
          actions: [
            if (editTarget != null)
              // Labelled: an icon alone is easy to miss.
              Tooltip(
                message: 'Edit emergency card',
                excludeFromSemantics: true,
                child: TextButton.icon(
                  onPressed: editTarget,
                  icon: const Icon(Icons.edit_outlined),
                  label: Semantics(label: 'Edit emergency card', excludeSemantics: true, child: const Text('Edit')),
                ),
              ),
              const SizedBox(width: 4),
          ],
        ),
        body: body,
      );
}
