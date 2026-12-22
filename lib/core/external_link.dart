import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

enum ExternalLink {
  bemo('https://bemo.uptangkutan-bandung.id/'),
  metroJabarTrans('https://mjt.trans.my.id/pis/web'),
  transportForBandung('https://linktr.ee/tfbandung'),
  angkotMap(
    'https://425867b3-685a-437f-9bf8-c3411dd31873.usrfiles.com/ugd/'
    '425867_a8dedceddf5e4846b52de00b521f4c6b.pdf',
  ),
  googleMaps('https://mapsplatform.google.com/');

  const ExternalLink(this.url);

  final String url;

  Future<void> open(BuildContext context) async {
    try {
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );
      if (opened) return;
    } on Exception {
      // Some platforms throw when no browser can handle the link.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Tautan tidak dapat dibuka. Coba lagi.')),
      );
  }
}
