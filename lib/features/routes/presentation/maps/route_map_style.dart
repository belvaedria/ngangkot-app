import 'package:flutter/material.dart';

/// Use the same Google Maps style on Android, iOS and Flutter Web. The style
/// can change with the app theme without recreating the map or losing zoom.
String? routeMapStyle(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? _nightStyle : null;

const _nightStyle = '''
[
  {"elementType":"geometry","stylers":[{"color":"#20242e"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#c5cfdf"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#161b24"}]},
  {"featureType":"administrative","elementType":"geometry.stroke","stylers":[{"color":"#525d70"}]},
  {"featureType":"landscape.man_made","elementType":"geometry","stylers":[{"color":"#262b37"}]},
  {"featureType":"poi","elementType":"geometry","stylers":[{"color":"#2b3041"}]},
  {"featureType":"poi","elementType":"labels.text.fill","stylers":[{"color":"#c3b8ee"}]},
  {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#1d3935"}]},
  {"featureType":"poi.park","elementType":"labels.text.fill","stylers":[{"color":"#9bd2bd"}]},
  {"featureType":"road","elementType":"geometry.fill","stylers":[{"color":"#404857"}]},
  {"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#242936"}]},
  {"featureType":"road.arterial","elementType":"geometry.fill","stylers":[{"color":"#505a6d"}]},
  {"featureType":"road.highway","elementType":"geometry.fill","stylers":[{"color":"#665e51"}]},
  {"featureType":"road.highway","elementType":"labels.text.fill","stylers":[{"color":"#ffe1ab"}]},
  {"featureType":"transit","elementType":"geometry","stylers":[{"color":"#394960"}]},
  {"featureType":"transit.station","elementType":"labels.text.fill","stylers":[{"color":"#a1d6ff"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#102842"}]},
  {"featureType":"water","elementType":"labels.text.fill","stylers":[{"color":"#94c4e8"}]}
]
''';
