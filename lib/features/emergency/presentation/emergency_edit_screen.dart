import 'package:flutter/material.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/label_above.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/medical_disclaimer.dart';
import '../../people/domain/person.dart';
import '../domain/emergency_details.dart';
import '../domain/emergency_repository.dart';
import '../../../l10n/l10n.dart';

/// Fill in or clear every field of a person's emergency card. Values are
/// saved exactly as typed (only surrounding spaces are trimmed).
class EmergencyEditScreen extends StatefulWidget {
  const EmergencyEditScreen({super.key, required this.person, required this.existing, required this.repository});

  final Person person;
  final EmergencyDetails? existing;
  final EmergencyRepository repository;

  @override
  State<EmergencyEditScreen> createState() => _EmergencyEditScreenState();
}

enum _F {
  allergies, conditions, implants, //
  c1Name, c1Phone, c1Relation, c2Name, c2Phone, c2Relation,
  doctorName, doctorPhone, notes,
}

class _EmergencyEditScreenState extends State<EmergencyEditScreen> {
  late final Map<_F, TextEditingController> _c;
  BloodGroup? _bloodGroup;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing ?? const EmergencyDetails();
    _bloodGroup = e.bloodGroup;
    _c = {
      _F.allergies: TextEditingController(text: e.allergies),
      _F.conditions: TextEditingController(text: e.conditions),
      _F.implants: TextEditingController(text: e.implantsDevices),
      _F.c1Name: TextEditingController(text: e.contact1.name),
      _F.c1Phone: TextEditingController(text: e.contact1.phone),
      _F.c1Relation: TextEditingController(text: e.contact1.relation),
      _F.c2Name: TextEditingController(text: e.contact2.name),
      _F.c2Phone: TextEditingController(text: e.contact2.phone),
      _F.c2Relation: TextEditingController(text: e.contact2.relation),
      _F.doctorName: TextEditingController(text: e.doctorName),
      _F.doctorPhone: TextEditingController(text: e.doctorPhone),
      _F.notes: TextEditingController(text: e.notes),
    };
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  EmergencyDetails _draft() => EmergencyDetails(
        bloodGroup: _bloodGroup,
        allergies: _c[_F.allergies]!.text,
        conditions: _c[_F.conditions]!.text,
        implantsDevices: _c[_F.implants]!.text,
        contact1: EmergencyContact(
          name: _c[_F.c1Name]!.text,
          phone: _c[_F.c1Phone]!.text,
          relation: _c[_F.c1Relation]!.text,
        ),
        contact2: EmergencyContact(
          name: _c[_F.c2Name]!.text,
          phone: _c[_F.c2Phone]!.text,
          relation: _c[_F.c2Relation]!.text,
        ),
        doctorName: _c[_F.doctorName]!.text,
        doctorPhone: _c[_F.doctorPhone]!.text,
        notes: _c[_F.notes]!.text,
      );

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final l = context.l10n;
    setState(() => _saving = true);
    try {
      await widget.repository.save(widget.person.id, _draft());
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(l.emergSaved)));
    } catch (e) {
      AppLogger.error('emergency_save', e);
      messenger.showSnackBar(SnackBar(content: Text(l.apptSaveFailed)));
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _clearAll() async {
    final ok = await showConfirmationDialog(
      context,
      title: context.l10n.emergClearTitle,
      message: context.l10n.emergClearMessage(widget.person.name),
      confirmLabel: context.l10n.emergClear,
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() {
      _bloodGroup = null;
      for (final c in _c.values) {
        c.clear();
      }
    });
  }

  Widget _field(_F f, String label, {String? hint, bool phone = false, bool multiline = false}) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: LabelAbove(
          top: 0,
          label: label,
          child: TextField(
            controller: _c[f],
            keyboardType: phone ? TextInputType.phone : (multiline ? TextInputType.multiline : TextInputType.text),
            textCapitalization: phone ? TextCapitalization.none : TextCapitalization.sentences,
            minLines: 1,
            maxLines: multiline ? 5 : 1,
            decoration: InputDecoration(hintText: hint),
          ),
        ),
      );

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Semantics(
          header: true,
          child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.emergEditTitle(widget.person.name)),
        actions: [
          TextButton(onPressed: _saving ? null : _clearAll, child: Text(l.emergClearAll)),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(
            l.emergEditIntro,
            style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          _heading(l.emergBloodGroup),
          const SizedBox(height: 8),
          Semantics(
            container: true,
            label: l.emergBloodGroup,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final g in BloodGroup.values)
                  ChoiceChip(
                    label: Text(g.displayLabel),
                    tooltip: l.emergBloodGroupTooltip(g.displayLabel),
                    selected: _bloodGroup == g,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (on) => setState(() => _bloodGroup = on ? g : null),
                  ),
                ChoiceChip(
                  label: Text(l.emergNotSet),
                  tooltip: l.emergBloodNotSet,
                  selected: _bloodGroup == null,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => setState(() => _bloodGroup = null),
                ),
              ],
            ),
          ),
          _heading(l.emergHealth),
          _field(_F.allergies, l.emergAllergies, hint: l.emergAllergiesHint, multiline: true),
          _field(_F.conditions, l.emergConditions, hint: l.emergConditionsHint, multiline: true),
          _field(_F.implants, l.emergImplants, hint: l.emergImplantsHint, multiline: true),
          _heading(l.emergContactN(1)),
          _field(_F.c1Name, l.peopleName),
          _field(_F.c1Phone, l.emergPhone, phone: true),
          _field(_F.c1Relation, l.emergRelation),
          _heading(l.emergContactN(2)),
          _field(_F.c2Name, l.peopleName),
          _field(_F.c2Phone, l.emergPhone, phone: true),
          _field(_F.c2Relation, l.emergRelation),
          _heading(l.emergDoctor),
          _field(_F.doctorName, l.emergDoctorName),
          _field(_F.doctorPhone, l.emergDoctorPhone, phone: true),
          _heading(l.emergNotes),
          _field(_F.notes, l.emergNotes, multiline: true),
          const MedicalDisclaimer(padding: EdgeInsets.only(top: 16)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: PrimaryButton(
            label: l.save,
            icon: AppIcons.check,
            loading: _saving,
            loadingLabel: l.emergSaving,
            onPressed: _save,
          ),
        ),
      ),
    );
  }
}
