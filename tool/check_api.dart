import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:solevault/features/catalog/data/cloud_catalog.dart';

Future<void> main() async {
  final client = http.Client();

  try {
    final items = await CloudCatalog(client).fetch();

    for (final item in items) {
      final shoe = item.toSneaker();

      stdout.writeln(
        '${shoe.id} · ${shoe.title} · ${shoe.price} ₸',
      );
    }
  } finally {
    client.close();
  }
}