import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/courses.dart';
import 'common.dart';

class FolderCard extends StatelessWidget {
  const FolderCard({super.key, required this.course, required this.notes, required this.pdfs, required this.due, required this.onTap});
  final Course course;
  final int notes, pdfs, due;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = course;
    return CardBox(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: c.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                child: Icon(c.icon, color: c.color, size: 20),
              ),
              const Spacer(),
              Text(c.code, style: TextStyle(fontWeight: FontWeight.w900, color: c.color, fontSize: 16)),
            ],
          ),
          const Spacer(),
          Text(
            c.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, height: 1.2),
          ),
          const SizedBox(height: 6),
          Text('${plural(notes, 'note')}  ·  ${plural(pdfs, 'PDF')}', style: TextStyle(fontSize: 12, color: context.muted)),
          if (due > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('${plural(due, 'card')} to study', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.cs.primary)),
            ),
        ],
      ),
    );
  }
}
