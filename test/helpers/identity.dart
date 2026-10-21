import 'package:medrecords/features/people/domain/patient_identity.dart';

/// Repository tests that are not about the patient-name check: the person
/// was chosen by the user (covers records without a patient name).
IdentityResolution? chosenBy(int? personId) =>
    personId == null ? null : IdentityResolution(IdentityDecision.userChoseOtherPerson, personId: personId);
