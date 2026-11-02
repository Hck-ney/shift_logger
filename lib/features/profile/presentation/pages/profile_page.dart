import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../backup/presentation/widgets/backup_card.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.margin),
      children: const [BackupCard()],
    );
  }
}
