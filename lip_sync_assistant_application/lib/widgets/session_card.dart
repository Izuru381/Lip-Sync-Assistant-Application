
import 'package:flutter/material.dart';

import '../models/session.dart';

class SessionCard extends StatelessWidget {
  final Session session;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const SessionCard({
    super.key,
    required this.session,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFF0E8E7)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFFCE9E6),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.movie_outlined,
            color: Color(0xFFE65345),
          ),
        ),
        title: Text(
          session.name,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF242326),
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '${session.duration}  •  ${session.fps} FPS\n'
            '${session.date}',
            style: const TextStyle(
              color: Color(0xFF8A8585),
            ),
          ),
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete session',
              color: const Color(0xFFE65345),
            ),
            const Icon(
              Icons.chevron_right,
              color: Color(0xFF8A8585),
            ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
