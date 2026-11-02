class Supervisor {
  const Supervisor({required this.id, required this.name});

  final String id;
  final String name;

  String get displayName => name;

  // Placeholder names: replace with your real supervisors.
  static const all = <Supervisor>[
    Supervisor(id: 'marilyn', name: 'Marilyn'),
    Supervisor(id: 'aryan', name: 'Aryan')
  ];
}
