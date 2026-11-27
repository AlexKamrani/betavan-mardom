import 'package:flutter/material.dart';

/// Original vector artwork; no remote images or external dependencies.
class LearningArt extends StatelessWidget {
  const LearningArt({super.key});
  @override
  Widget build(BuildContext context) => const CustomPaint(painter: _LearningPainter(), size: Size(180, 190));
}
class _LearningPainter extends CustomPainter {
  const _LearningPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save(); canvas.scale(size.width / 180, size.height / 190);
    final p = Paint()..isAntiAlias = true;
    void oval(double x,double y,double w,double h,Color c) {p.color=c; p.shader=null;canvas.drawOval(Rect.fromLTWH(x,y,w,h),p);}
    void line(Offset a,Offset b,Color c,[double w=1.5]) {p.color=c;p.shader=null;p.strokeWidth=w;p.strokeCap=StrokeCap.round;canvas.drawLine(a,b,p);}
    void shape(Path path,Color c){p.color=c;p.shader=null;canvas.drawPath(path,p);}
    void rounded(double x,double y,double w,double h,double r,Color c){p.color=c;p.shader=null;canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x,y,w,h),Radius.circular(r)),p);}
    const cream=Color(0xfff1e8cc), green=Color(0xff82b79c), dark=Color(0xff22392e), skin=Color(0xffe4b78e), gold=Color(0xffedc579);
    oval(10,13,160,160,const Color(0xff285547));
    p..color=const Color(0x44e3efd8)..style=PaintingStyle.stroke..strokeWidth=1;canvas.drawCircle(const Offset(90,93),70,p);p.style=PaintingStyle.fill;
    oval(18,165,145,14,const Color(0x44091d16));
    // Books, plant and small educational motifs.
    rounded(9,148,45,11,3,gold); rounded(15,136,45,12,3,const Color(0xffe8ebce)); rounded(10,124,42,11,3,const Color(0xff85b5a4));
    line(const Offset(145,150),const Offset(158,110),green,2.5);
    shape(Path()..moveTo(153,133)..quadraticBezierTo(133,131,134,116)..quadraticBezierTo(152,118,153,133),green);
    shape(Path()..moveTo(153,125)..quadraticBezierTo(154,107,171,104)..quadraticBezierTo(173,119,153,125),const Color(0xffb8d39e));
    rounded(139,148,27,20,5,gold);
    for(final o in [const Offset(22,49),const Offset(153,40),const Offset(139,16)]){shape(Path()..moveTo(o.dx,o.dy-6)..lineTo(o.dx+2,o.dy-2)..lineTo(o.dx+6,o.dy)..lineTo(o.dx+2,o.dy+2)..lineTo(o.dx,o.dy+6)..lineTo(o.dx-2,o.dy+2)..lineTo(o.dx-6,o.dy)..lineTo(o.dx-2,o.dy-2)..close(),gold);}
    // Hair silhouette and shoulders.
    oval(54,34,74,78,dark);oval(61,28,61,56,dark);
    shape(Path()..moveTo(33,154)..quadraticBezierTo(36,112,66,100)..lineTo(114,100)..quadraticBezierTo(143,113,145,154)..close(),green);
    rounded(80,88,22,24,7,const Color(0xffc99573));
    oval(59,62,13,20,skin);oval(112,62,13,20,skin);oval(65,44,53,58,skin);
    shape(Path()..moveTo(64,65)..quadraticBezierTo(53,31,85,32)..quadraticBezierTo(121,26,123,64)..quadraticBezierTo(106,50,96,48)..quadraticBezierTo(77,62,64,65)..close(),dark);
    line(const Offset(70,48),const Offset(84,40),const Color(0xff425a48),2);
    line(const Offset(75,65),const Offset(84,64),dark,1.7);line(const Offset(100,64),const Offset(109,65),dark,1.7);
    oval(78,69,4.5,6,dark);oval(102,69,4.5,6,dark);
    oval(71,80,10,5,const Color(0xffdca58e));oval(105,80,10,5,const Color(0xffdca58e));
    line(const Offset(92,74),const Offset(90,81),const Color(0xffb67c64));
    p..color=const Color(0xff925d50)..style=PaintingStyle.stroke..strokeWidth=1.8;canvas.drawPath(Path()..moveTo(85,86)..quadraticBezierTo(92,93,99,86),p);p.style=PaintingStyle.fill;
    shape(Path()..moveTo(70,102)..lineTo(90,114)..lineTo(110,102)..lineTo(116,110)..lineTo(90,125)..lineTo(64,110)..close(),cream);
    // Open book in front, with layered covers and fingers.
    shape(Path()..moveTo(34,123)..quadraticBezierTo(65,116,90,132)..quadraticBezierTo(116,116,148,123)..lineTo(143,165)..quadraticBezierTo(116,160,90,177)..quadraticBezierTo(63,160,39,165)..close(),const Color(0xffd7aa63));
    shape(Path()..moveTo(39,119)..quadraticBezierTo(65,114,90,130)..quadraticBezierTo(115,114,142,119)..lineTo(139,158)..quadraticBezierTo(115,155,90,171)..quadraticBezierTo(65,155,42,158)..close(),cream);
    shape(Path()..moveTo(90,130)..quadraticBezierTo(115,114,142,119)..lineTo(139,158)..quadraticBezierTo(115,155,90,171)..close(),const Color(0xfffcf3d9));
    line(const Offset(90,131),const Offset(90,170),const Color(0xffb6a77d),1.5);
    for(var j=0;j<3;j++){final y=131.0+j*7;line(Offset(48,y),Offset(79,y+7),const Color(0xffb4b899));line(Offset(100,y+7),Offset(132,y),const Color(0xffb4b899));}
    oval(30,140,21,13,skin);oval(133,140,19,13,skin);
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _LearningPainter oldDelegate)=>false;
}
