import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme.dart';
import '../data/courses.dart';

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.label, {super.key, this.count});
  final String label;
  final int? count;



  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      count == null ? label : '$label  ·  $count',
      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: context.muted),
    ),
    );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, required this.body});
  final String title, body;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, textAlign: TextAlign.center, style: GoogleFonts.caveat(fontSize: 40, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(body, textAlign: TextAlign.center, style: TextStyle(color: context.muted)),
            ],
          ),
        ),
      );
}


class CourseBadge extends StatelessWidget {
  const CourseBadge(this.code, {super.key});
  final String code;

  @override
  Widget build(BuildContext context) {
    final color = courseColor(code);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
      child: Text(courseLabel(code), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color)),
    );
  }
}

class CardBox extends StatelessWidget {
  const CardBox({super.key, required this.child, this.onTap, this.onLongPress, this.padding = const EdgeInsets.all(16), this.radius = 18});
  final Widget child;
  final VoidCallback? onTap, onLongPress;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Material(
    color: context.card,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius), side: BorderSide(color: context.line)),
    clipBehavior: Clip.antiAlias,
    child: InkWell(onTap: onTap, onLongPress: onLongPress, child: Padding(padding: padding, child: child,)),
  );

}