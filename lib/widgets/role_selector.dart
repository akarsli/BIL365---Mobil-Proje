import 'package:flutter/material.dart';

import '../models/user.dart';

/// Kayıt ekranındaki Öğrenci / Öğretim Üyesi seçici.
class RoleSelector extends StatelessWidget {
  const RoleSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final UserRole selected;
  final ValueChanged<UserRole> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<UserRole>(
        segments: const [
          ButtonSegment(
            value: UserRole.student,
            label: Text('Öğrenci'),
            icon: Icon(Icons.school_outlined),
          ),
          ButtonSegment(
            value: UserRole.academic,
            label: Text('Öğretim Üyesi'),
            icon: Icon(Icons.person_outline),
          ),
        ],
        selected: {selected},
        onSelectionChanged: (set) => onChanged(set.first),
      ),
    );
  }
}
