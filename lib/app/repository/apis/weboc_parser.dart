import 'package:flutter/foundation.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import '../../mvvm/model/duty_result.dart';
import '../../mvvm/model/result.dart';

/// The ASP.NET hidden inputs WeBOC needs back on every POST (DEVELOPER_GUIDE.md, step 2).
@immutable
class WebocHiddenFields {
  const WebocHiddenFields({required this.viewState, required this.viewStateGenerator, required this.eventValidation});

  final String viewState;
  final String viewStateGenerator;
  final String eventValidation;
}

/// Pure HTML parsing for the WeBOC "Mobile Device Duty Information" page.
/// No I/O; safe to unit test against the saved samples.
abstract final class WebocParser {
  static const totalId = 'MobileDeviceDutyInformation_Total_textBox';
  static const tableId = 'MobileDeviceDutyInformation_mobileDeviceInfo';
  static const statusId = 'MobileDeviceDutyInformation_lblContainerStatus';

  static final _amount = RegExp(r'[\d,]+(\.\d+)?');
  static final _space = RegExp(r'\s+');

  /// Found → [DutyFound], "No Record Found." → [DutyNotFound], anything else →
  /// [FailureKind.siteChanged]. Never throws.
  static Result<DutyResult> parse(String html) {
    try {
      final doc = html_parser.parse(html);
      final total = _text(doc.getElementById(totalId));
      if (total.isNotEmpty) {
        return Ok(DutyFound(totalPkr: amount(total), totalText: total, device: _device(doc)));
      }
      final status = _text(doc.getElementById(statusId));
      if (status.isNotEmpty) return Ok(DutyNotFound(status));
      return const Err(Failure.siteChanged('WeBOC: no total and no status label'));
    } on Object catch (e) {
      return Err(Failure.siteChanged('WeBOC parse error: $e'));
    }
  }

  /// `PKR 5784.0000/-` → 5784.0; null when no number is present.
  static double? amount(String totalText) {
    final m = _amount.firstMatch(totalText);
    if (m == null) return null;
    return double.tryParse(m.group(0)!.replaceAll(',', ''));
  }

  /// `__VIEWSTATE`, `__VIEWSTATEGENERATOR`, `__EVENTVALIDATION`; null when the
  /// two required ones are missing or empty.
  static WebocHiddenFields? hiddenFields(String html) {
    try {
      final doc = html_parser.parse(html);
      String value(String id) => doc.getElementById(id)?.attributes['value']?.trim() ?? '';
      final viewState = value('__VIEWSTATE');
      final validation = value('__EVENTVALIDATION');
      if (viewState.isEmpty || validation.isEmpty) return null;
      return WebocHiddenFields(
        viewState: viewState,
        viewStateGenerator: value('__VIEWSTATEGENERATOR'),
        eventValidation: validation,
      );
    } on Object {
      return null;
    }
  }

  /// True for ASP.NET's error page: by URL (`/Error.aspx`) or by the page's own form action.
  static bool isErrorPage({Uri? url, String? html}) {
    if (url != null && url.path.toLowerCase().contains('error.aspx')) return true;
    if (html == null || html.isEmpty) return false;
    try {
      final form = html_parser.parse(html).querySelector('form');
      final action = form?.attributes['action']?.toLowerCase() ?? '';
      return action.contains('error.aspx');
    } on Object {
      return false;
    }
  }

  static DeviceInfo _device(dom.Document doc) {
    String? tac, brand, product, marketing, manufacturer, model;
    for (final tr in doc.querySelectorAll('#$tableId tr')) {
      final tds = tr.querySelectorAll('td');
      if (tds.length < 2) continue;
      final label = _text(tds[0]).toLowerCase();
      final value = _text(tds[1]);
      if (value.isEmpty) continue;
      if (label.contains('tac')) {
        tac = value;
      } else if (label.contains('brand')) {
        brand = value;
      } else if (label.contains('product description')) {
        product = value;
      } else if (label.contains('marketing name')) {
        marketing = value;
      } else if (label.contains('manufacturer')) {
        manufacturer = value;
      } else if (label.contains('model')) {
        model = value;
      }
    }
    return DeviceInfo(
      tac: tac,
      brand: brand,
      productDescription: product,
      marketingName: marketing,
      manufacturer: manufacturer,
      model: model,
    );
  }

  static String _text(dom.Element? e) => e == null ? '' : e.text.replaceAll(_space, ' ').trim();
}
