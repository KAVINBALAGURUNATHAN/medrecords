import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/widgets/label_above.dart';

/// The [type] field (TextField by default) under the [LabelAbove] whose
/// label is [label]. Form fields carry their label above the box, not in
/// the decoration, so `find.widgetWithText(TextField, label)` no longer
/// finds them.
Finder fieldLabelled(String label, {Type type = TextField}) => find.descendant(
      of: find.byWidgetPredicate((w) => w is LabelAbove && w.label == label),
      matching: find.byType(type),
    );
