class Manager {
  const Manager({required this.id, required this.name, required this.role});

  final String id;
  final String name;
  final String role;

  String get displayName => '$name ($role)';

  static const all = <Manager>[
    Manager(id: 'marcus', name: 'Marcus Vance', role: 'Site Supervisor'),
    Manager(id: 'elena', name: 'Elena Rostova', role: 'Operations Lead'),
    Manager(id: 'david', name: 'David Chen', role: 'Shift Director'),
  ];
}
