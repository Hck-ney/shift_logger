/// Selectable time slots, expressed as decimal hours (8.5 = 8:30 AM).
abstract final class ShiftOptions {
  static const timeInOptions = <double>[
    6.00,
    6.5,
    7.0,
    7.5,
    8.0,
    8.5,
    9.0,
    9.5,
    10.0,
    10.5,
    11.0,
    11.5,
    12.0,
    12.5
  ];
  static const timeOutOptions = <double>[
    15.5,
    16.0,
    16.5,
    17.0,
    17.5,
    18.0,
    18.5,
    19.0,
    19.5,
    20.0,
    20.5,
    21.0,
    21.5,
    22.0,
    22.5,
    23.00
  ];
  static const breakOptions = <double>[1.0, 2.0];

  static const quickTags = <QuickTag>[
    QuickTag('Lane 8', 'push_cart')
  ];

  static const notesMaxLength = 300;
  static const baseFloat = 200.0;
}

class QuickTag {
  const QuickTag(this.label, this.iconKey);

  final String label;
  final String iconKey;
}
