part of '../main.dart';

// Traditional provider marks, painted locally at menu-icon size.
class CloudIcon extends StatelessWidget {
  const CloudIcon(this.service, {super.key});
  final String service;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size.square(24), painter: _CloudPainter(service));
}

class _CloudPainter extends CustomPainter {
  const _CloudPainter(this.name);
  final String name;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    void draw(int color, Path path) =>
        canvas.drawPath(path, Paint()..color = Color(color));
    void polygon(int color, List<Offset> points) =>
        draw(color, Path()..addPolygon(points, true));
    switch (name) {
      case 'Dropbox':
        for (final (x, y) in [
          (6.0, 4.8),
          (18.0, 4.8),
          (6.0, 12.2),
          (18.0, 12.2),
          (12.0, 19.8),
        ]) {
          polygon(0xff0061ff, [
            Offset(x - 6, y),
            Offset(x, y - 3.7),
            Offset(x + 6, y),
            Offset(x, y + 3.7),
          ]);
        }
      case 'MEGA':
        canvas.drawCircle(
          const Offset(12, 12),
          11.7,
          Paint()..color = const Color(0xffd9272e),
        );
        draw(
          0xffffffff,
          Path()
            ..moveTo(5, 17.3)
            ..lineTo(5, 6.8)
            ..lineTo(7.4, 6.8)
            ..lineTo(12, 11.4)
            ..lineTo(16.6, 6.8)
            ..lineTo(19, 6.8)
            ..lineTo(19, 17.3)
            ..lineTo(16.5, 17.3)
            ..lineTo(16.5, 10.4)
            ..lineTo(12, 14.9)
            ..lineTo(7.5, 10.4)
            ..lineTo(7.5, 17.3)
            ..close(),
        );
      case 'Google Drive':
        canvas.translate(0, 1.3);
        polygon(0xff00832d, const [Offset(8, 0), Offset(16, 0), Offset(12, 7)]);
        polygon(0xff00ac47, const [
          Offset(8, 0),
          Offset(12, 7),
          Offset(8, 14),
          Offset(0, 14),
        ]);
        polygon(0xffffba00, const [
          Offset(16, 0),
          Offset(24, 14),
          Offset(16, 14),
          Offset(12, 7),
        ]);
        polygon(0xff2684fc, const [
          Offset(8, 14),
          Offset(16, 14),
          Offset(20, 21),
          Offset(4, 21),
        ]);
        polygon(0xff0066da, const [
          Offset(0, 14),
          Offset(8, 14),
          Offset(4, 21),
        ]);
        polygon(0xffea4335, const [
          Offset(16, 14),
          Offset(24, 14),
          Offset(20, 21),
        ]);
      case 'OneDrive':
        draw(
          0xff0364b8,
          Path()
            ..moveTo(5.2, 7.9)
            ..cubicTo(8.3, 1.1, 18.4, 2.3, 19.4, 10.4)
            ..lineTo(12.6, 13.3)
            ..close(),
        );
        draw(
          0xff0078d4,
          Path()
            ..moveTo(2, 18)
            ..cubicTo(-3.2, 13.5, 2, 4.7, 8.6, 8.6)
            ..lineTo(14, 12.4)
            ..lineTo(12.6, 15)
            ..close(),
        );
        draw(
          0xff1490df,
          Path()
            ..moveTo(12.5, 12.2)
            ..lineTo(16.5, 10.5)
            ..cubicTo(22, 8.4, 26.5, 15, 22.1, 18.8)
            ..lineTo(14.5, 17)
            ..close(),
        );
        draw(
          0xff28a8ea,
          Path()
            ..moveTo(1.6, 17.8)
            ..lineTo(12.5, 12.2)
            ..lineTo(22.3, 18.6)
            ..quadraticBezierTo(21, 19.9, 18.8, 19.9)
            ..lineTo(6.1, 19.9)
            ..quadraticBezierTo(3.7, 19.9, 1.6, 17.8)
            ..close(),
        );
    }
  }

  @override
  bool shouldRepaint(_CloudPainter old) => name != old.name;
}
