import 'package:flutter/material.dart';

import '../models.dart';
import 'common.dart';
import 'theme.dart';

class CourseCover extends StatelessWidget {
  final Course course;
  final int count;
  final VoidCallback onTap;

  const CourseCover({
    super.key,
    required this.course,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = covers[course.color];
    final foreground = palette.foreground;
    const radius = BorderRadius.horizontal(
      left: Radius.circular(9),
      right: Radius.circular(19),
    );
    return Semantics(
      button: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color.lerp(palette.background, foreground, .22),
          borderRadius: radius,
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Material(
            color: palette.background,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: CustomPaint(
                painter: _BookBinding(foreground),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(21, 14, 13, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            courseIcons[course.icon],
                            size: 22,
                            color: foreground,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              course.code,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: foreground,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                letterSpacing: .35,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        course.name,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: foreground,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          letterSpacing: -.45,
                          height: 1.13,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              countLabel(count),
                              style: TextStyle(
                                color: foreground,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 17,
                            color: foreground,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// A narrow spine and embossed rings give each course its own notebook cover.
class _BookBinding extends CustomPainter {
  final Color color;
  _BookBinding(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final binding = Paint()..color = color.withValues(alpha: .095);
    canvas.drawRect(Rect.fromLTWH(0, 0, 9, size.height), binding);
    binding.color = color.withValues(alpha: .16);
    canvas.drawLine(const Offset(10, 0), Offset(10, size.height), binding);
    final rings = Paint()
      ..style = PaintingStyle.stroke
      ..color = color.withValues(alpha: .085)
      ..strokeWidth = 1.1;
    final corner = Offset(size.width + 13, -6);
    for (double r = 36; r <= 85; r += 8) {
      canvas.drawCircle(corner, r, rings);
    }
  }

  @override
  bool shouldRepaint(_BookBinding oldDelegate) => oldDelegate.color != color;
}

class CourseGrid extends StatelessWidget {
  final List<Course> courses;
  final Notebook notebook;
  final ValueChanged<Course> onOpen;

  const CourseGrid({
    super.key,
    required this.courses,
    required this.notebook,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final counts = <String, int>{};
    for (final entry in notebook.entries) {
      counts.update(entry.courseId, (n) => n + 1, ifAbsent: () => 1);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final scale = MediaQuery.textScalerOf(context).scale(18) / 18;
        final columns = (width / (160 * scale)).floor().clamp(
          width >= 292 && scale <= 1.15 ? 2 : 1,
          4,
        );
        return GridView.builder(
          primary: false,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisExtent: 65 + scale * 93,
            mainAxisSpacing: 13,
            crossAxisSpacing: 12,
          ),
          itemCount: courses.length,
          itemBuilder: (context, index) {
            final course = courses[index];
            return CourseCover(
              course: course,
              count: counts[course.id] ?? 0,
              onTap: () => onOpen(course),
            );
          },
        );
      },
    );
  }
}
