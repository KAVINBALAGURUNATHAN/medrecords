import '../../../core/config/app_features.dart';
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
import '../../../l10n/l10n.dart';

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

  /// Whose documents [_documents] loads: only the card's person.
  int? _documentsFor;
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
    // Without a person given, the card of the app's active person.
    if (_people == null) _selectedId ??= scope.activePerson.value.personId;
    _people ??= scope.people?.watchAll() ?? Stream.value(const []);
    _cards ??= scope.emergency?.watchAll() ?? Stream.value(const {});
    _plans ??= scope.medicines?.watchPlans() ?? Stream.value(const []);
  }

  /// The person whose card is shown (the chosen one, else Me / the first).
  int? _cardPersonId(List<Person>? people) {
    if (people == null || people.isEmpty) return null;
    final ordered = meFirst(people);
    return (ordered.where((p) => p.id == _selectedId).firstOrNull ?? ordered.first).id;
  }

  /// Only the card person's records are loaded (filtered in SQL).
  Stream<List<MedicalDocument>> _documentsOf(int? personId) {
    if (_documents == null || _documentsFor != personId) {
      _documentsFor = personId;
      // No people: no card, so no records are needed.
      _documents = personId == null || AppFeatures.fileOnlyRecords
          ? Stream.value(const [])
          : AppScope.of(context).documents.watchSummaries(person: PersonFilter.person(personId));
    }
    return _documents!;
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
    final failed = context.l10n.emergCallFailed;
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
      messenger.showSnackBar(SnackBar(
        content: Text(failed),
      ));
    }
  }

  void _openShare(EmergencyCard card) {
    final text = emergencyCardText(card);
    final l = context.l10n;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TextPreviewScreen(
        title: l.emergShareTitle,
        intro: l.emergShareIntro,
        text: text,
        actionLabel: widget.sharer.canShare ? l.emergShare : null,
        actionIcon: AppIcons.share,
        onAction: (origin) async {
          await widget.sharer.share(text, subject: l.emergShareSubject, origin: origin);
          AppLogger.event('emergency_card_shared');
        },
      ),
    ));
  }

  void _openCopy(EmergencyCard card) {
    final text = emergencyCardText(card);
    final l = context.l10n;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TextPreviewScreen(
        title: l.emergCopyTitle,
        intro: l.emergCopyIntro,
        steps: phoneEmergencyInfoSteps,
        text: text,
        actionLabel: l.emergCopy,
        actionIcon: AppIcons.contentCopy,
        doneMessage: l.emergCopied,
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
          stream: _documentsOf(_cardPersonId(peopleSnap.data)),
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
      return _scaffold(body: ErrorState(message: context.l10n.emergLoadError));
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
          icon: AppIcons.personAdd,
          title: context.l10n.emergNoPeopleTitle,
          message: context.l10n.emergNoPeopleMessage,
          action: AppScope.of(context).people == null
              ? null
              : PrimaryButton(label: context.l10n.peopleAddPerson, icon: AppIcons.add, onPressed: _addPerson),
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
              label: context.l10n.emergWhoseCard,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in ordered)
                    OptionChip(
                      label: p.displayName,
                      icon: AppIcons.person,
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
              label: context.l10n.emergFillIn,
              icon: AppIcons.edit,
              onPressed: () => _edit(person, null),
            )
          else
            SecondaryButton(
              label: context.l10n.emergEditCard,
              icon: AppIcons.edit,
              onPressed: () => _edit(person, details),
            ),
          const SizedBox(height: 12),
          SecondaryButton(label: context.l10n.emergShareTitle, icon: AppIcons.share, onPressed: () => _openShare(card)),
          const SizedBox(height: 12),
          SecondaryButton(
            label: context.l10n.emergCopyTitle,
            icon: AppIcons.contentCopy,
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
          title: Text(context.l10n.emergTitle),
          actions: [
            if (editTarget != null)
              // Labelled: an icon alone is easy to miss.
              Tooltip(
                message: context.l10n.emergEditTooltip,
                excludeFromSemantics: true,
                child: TextButton.icon(
                  onPressed: editTarget,
                  icon: const Icon(AppIcons.edit),
                  label: Semantics(label: context.l10n.emergEditTooltip, excludeSemantics: true, child: Text(context.l10n.edit)),
                ),
              ),
              const SizedBox(width: 4),
          ],
        ),
        body: body,
      );
}
