import 'package:flutter/material.dart';
import 'lessons.dart';

class MovementDemo extends StatefulWidget {
  final Lesson lesson;
  const MovementDemo(this.lesson, {super.key});
  @override
  State<MovementDemo> createState() => _MovementDemoState();
}

class _MovementDemoState extends State<MovementDemo>
    with SingleTickerProviderStateMixin {
  late final motion = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1700));
  bool playing = true;
  @override
  void initState() {
    super.initState();
    motion.repeat(reverse: true);
  }

  @override
  void dispose() {
    motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
      decoration: BoxDecoration(
          color: const Color(0xff163a34),
          borderRadius: BorderRadius.circular(22)),
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        SizedBox(
            height: 180,
            width: 260,
            child: CustomPaint(painter: PosePainter(widget.lesson, motion))),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton.filled(
              tooltip: playing ? 'Pause demo' : 'Play demo',
              icon: Icon(playing ? Icons.pause : Icons.play_arrow),
              onPressed: () => setState(() {
                    playing = !playing;
                    if (playing) {
                      motion.repeat(reverse: true);
                    } else {
                      motion.stop();
                    }
                  })),
          TextButton(
              onPressed: () => setState(() {
                    playing = false;
                    motion.stop();
                    motion.value = motion.value < 0.5 ? 1 : 0;
                  }),
              child: const Text('Switch pose',
                  style: TextStyle(color: Colors.white))),
        ])
      ]));
}

class PosePainter extends CustomPainter {
  final Lesson lesson;
  final Animation<double> motion;
  PosePainter(this.lesson, this.motion) : super(repaint: motion);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 220, size.height / 170);
    final pen = Paint()..strokeCap = StrokeCap.round;
    pen.color = const Color(0xff31554b);
    pen.strokeWidth = 1;
    for (int x = 10; x < 220; x += 20) {
      canvas.drawLine(Offset(x.toDouble(), 5), Offset(x.toDouble(), 158), pen);
    }
    canvas.drawLine(const Offset(10, 156), const Offset(210, 156), pen);
    if (lesson.title == 'Wall push-up') {
      canvas.drawLine(
          const Offset(172, 20), const Offset(172, 156), pen..strokeWidth = 3);
    }
    if (lesson.title == 'Seated shoulder press') {
      pen.color = const Color(0xff718d7a);
      canvas.drawLine(
          const Offset(79, 119), const Offset(121, 119), pen..strokeWidth = 4);
      canvas.drawLine(const Offset(87, 119), const Offset(87, 155), pen);
    }
    final t = Curves.easeInOut.transform(motion.value);
    double coordinate(int i) =>
        lesson.start[i] + (lesson.finish[i] - lesson.start[i]) * t;
    final joints = List.generate(
        7, (i) => Offset(coordinate(i * 2), coordinate(i * 2 + 1)));
    pen.color = const Color(0xffe7f3db);
    pen.strokeWidth = 8;
    for (final bone in [
      [0, 1],
      [1, 2],
      [2, 3],
      [1, 4],
      [4, 5],
      [5, 6]
    ]) {
      canvas.drawLine(joints[bone[0]], joints[bone[1]], pen);
    }
    canvas.drawCircle(joints.first, 10, pen);
    pen.color = const Color(0xffb8ee62);
    for (final i in [2, 4, 5]) {
      canvas.drawCircle(joints[i], 4, pen);
    }
    if ([
      'Standing curl',
      'Dumbbell shrug',
      'Dumbbell hip hinge',
      'Front raise',
      'Seated shoulder press'
    ].contains(lesson.title)) {
      canvas.drawCircle(joints[3], 7, pen);
    }
  }

  @override
  bool shouldRepaint(PosePainter oldDelegate) =>
      oldDelegate.lesson != lesson || oldDelegate.motion != motion;
}
