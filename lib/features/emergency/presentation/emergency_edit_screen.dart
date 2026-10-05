import 'package:flutter/material.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/medical_disclaimer.dart';
import '../../people/domain/person.dart';
import '../domain/emergency_details.dart';
import '../domain/emergency_repository.dart';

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
    setState(() => _saving = true);
    try {
      await widget.repository.save(widget.person.id, _draft());
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Emergency card saved')));
    } catch (e) {
      AppLogger.error('emergency_save', e);
      messenger.showSnackBar(const SnackBar(content: Text('Unable to save. Please try again.')));
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _clearAll() async {
    final ok = await showConfirmationDialog(
      context,
      title: 'Clear the emergency card?',
      message: 'Every field you entered for ${widget.person.name} is removed. '
          'Records and medicines are not changed.',
      confirmLabel: 'Clear',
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
        child: TextField(
          controller: _c[f],
          keyboardType: phone ? TextInputType.phone : (multiline ? TextInputType.multiline : TextInputType.text),
          textCapitalization: phone ? TextCapitalization.none : TextCapitalization.sentences,
          minLines: 1,
          maxLines: multiline ? 5 : 1,
          decoration: InputDecoration(labelText: label, hintText: hint),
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
    return Scaffold(
      appBar: AppBar(
        title: Text('Emergency card — ${widget.person.name}'),
        actions: [
          TextButton(onPressed: _saving ? null : _clearAll, child: const Text('Clear all')),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(
            'Only what you type here is shown on the card. Leave a field empty to hide it.',
            style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          _heading('Blood group'),
          const SizedBox(height: 8),
          Semantics(
            container: true,
            label: 'Blood group',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final g in BloodGroup.values)
                  ChoiceChip(
                    label: Text(g.label),
                    tooltip: 'Blood group ${g.label}',
                    selected: _bloodGroup == g,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (on) => setState(() => _bloodGroup = on ? g : null),
                  ),
                ChoiceChip(
                  label: const Text('Not set'),
                  tooltip: 'Blood group not set',
                  selected: _bloodGroup == null,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => setState(() => _bloodGroup = null),
                ),
              ],
            ),
          ),
          _heading('Health'),
          _field(_F.allergies, 'Allergies', hint: 'e.g. Penicillin', multiline: true),
          _field(_F.conditions, 'Conditions', hint: 'e.g. Type 2 diabetes', multiline: true),
          _field(_F.implants, 'Implants / devices', hint: 'e.g. Pacemaker', multiline: true),
          _heading('Emergency contact 1'),
          _field(_F.c1Name, 'Name'),
          _field(_F.c1Phone, 'Phone', phone: true),
          _field(_F.c1Relation, 'Relation'),
          _heading('Emergency contact 2'),
          _field(_F.c2Name, 'Name'),
          _field(_F.c2Phone, 'Phone', phone: true),
          _field(_F.c2Relation, 'Relation'),
          _heading('Doctor'),
          _field(_F.doctorName, 'Doctor\'s name'),
          _field(_F.doctorPhone, 'Doctor\'s phone', phone: true),
          _heading('Notes'),
          _field(_F.notes, 'Notes', multiline: true),
          const MedicalDisclaimer(padding: EdgeInsets.only(top: 16)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: PrimaryButton(
            label: 'Save',
            icon: Icons.check,
            loading: _saving,
            loadingLabel: 'Saving…',
            onPressed: _save,
          ),
        ),
      ),
    );
  }
}
