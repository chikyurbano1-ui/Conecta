import 'package:flutter/material.dart';

import '../data/directory.dart';

const _icons = {
  'barber': Icons.content_cut,
  'peluq': Icons.content_cut,
  'belleza': Icons.spa,
  'celular': Icons.smartphone,
  'telefono': Icons.smartphone,
  'comput': Icons.computer,
  'informat': Icons.computer,
  'mecan': Icons.car_repair,
  'electric': Icons.bolt,
  'gasfit': Icons.plumbing,
  'plomer': Icons.plumbing,
  'constru': Icons.construction,
  'limpieza': Icons.cleaning_services,
  'transporte': Icons.local_shipping,
  'flete': Icons.local_shipping,
  'jardin': Icons.yard,
  'clase': Icons.school,
  'disen': Icons.palette,
  'salud': Icons.local_hospital,
  'dent': Icons.medical_services,
  'kine': Icons.accessibility_new,
  'psico': Icons.psychology,
  'enfermer': Icons.medical_services,
  'nutri': Icons.restaurant,
  'abogad': Icons.gavel,
  'profesional': Icons.work,
  'mascota': Icons.pets,
  'veterin': Icons.pets,
  'foto': Icons.photo_camera,
  'cerraj': Icons.key,
  'pintu': Icons.format_paint,
  'carpint': Icons.carpenter,
  'mudanza': Icons.local_shipping,
  'costur': Icons.checkroom,
  'event': Icons.celebration,
  'comida': Icons.restaurant,
};

IconData categoryIcon(String name) {
  final text = plain(name);
  for (final MapEntry(:key, :value) in _icons.entries) {
    if (text.contains(key)) return value;
  }
  return Icons.handyman;
}
