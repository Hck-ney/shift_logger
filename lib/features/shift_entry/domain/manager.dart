class Manager {
  const Manager({required this.id, required this.name});

  final String id;
  final String name;

  String get displayName => name;

  static const all = <Manager>[
    Manager(id: 'anna', name: 'Anna'),
    Manager(id: 'eden', name: 'Eden'),
  ];
}
