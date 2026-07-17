import 'package:flutter/material.dart';

enum GeoShape {
  circle,
  square,
  rectangle,
  triangle,
  pentagon,
  hexagon,
  trapezoid,
  rhombus,
  oval
}

class ShapeIntro {
  final GeoShape shape;
  final String name;
  final Color color;
  final String funFact;

  const ShapeIntro(this.shape, this.name, this.color, this.funFact);

  Map<String, dynamic> toJson() => {
        'shape': shape.name,
        'name': name,
        // ignore: deprecated_member_use
        'color': color.value,
        'funFact': funFact,
      };

  factory ShapeIntro.fromJson(Map<String, dynamic> json) => ShapeIntro(
        GeoShape.values.firstWhere((e) => e.name == json['shape'],
            orElse: () => GeoShape.circle),
        json['name'] as String,
        // ignore: non_const_argument_for_const_parameter
        Color(json['color'] as int),
        json['funFact'] as String,
      );
}
