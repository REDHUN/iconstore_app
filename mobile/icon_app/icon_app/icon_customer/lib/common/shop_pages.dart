import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state/auth_state.dart';
import 'widgets/common.dart';

/// Pages of the shop's website that the app links to. The shop changes the text
/// in Odoo, under Website; the app stores have these addresses too.
enum ShopPage {
  terms('/terms-of-use'),
  privacy('/privacy-policy');

  final String path;

  const ShopPage(this.path);
}

/// Opens [page] in the browser.
Future<void> openShopPage(BuildContext context, ShopPage page) async {
  final server = context.read<AuthState>().serverUrl;
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse('$server${page.path}'),
      mode: LaunchMode.externalApplication,
    );
  } on PlatformException {
    opened = false;
  }
  if (!opened && context.mounted) {
    showMessage(context, 'Could not open the page. Please try again.');
  }
}
