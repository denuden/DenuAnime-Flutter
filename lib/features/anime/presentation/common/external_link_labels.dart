import 'package:denuanime/features/anime/domain/entities/external_model.dart';

/// Chip labels for external links, telling apart links that share a name.
/// The API sends e.g. two "Wikipedia" entries (en + ja); a duplicate gets its
/// language subdomain ("Wikipedia (EN)") or, failing that, its host. Labels
/// that are still equal get a running number.
List<String> externalLinkLabels(List<ExternalModel> links) {
  final counts = <String, int>{};
  for (final link in links) {
    final name = link.name ?? '---';
    counts[name] = (counts[name] ?? 0) + 1;
  }

  final seen = <String, int>{};
  return [
    for (final link in links)
      () {
        final name = link.name ?? '---';
        var label = (counts[name] ?? 0) > 1
            ? '$name (${_siteTag(link.url)})'
            : name;
        final n = (seen[label] ?? 0) + 1;
        seen[label] = n;
        if (n > 1) label = '$label $n';
        return label;
      }(),
  ];
}

String _siteTag(String? url) {
  final host = Uri.tryParse(url ?? '')?.host ?? '';
  if (host.isEmpty) return '?';
  final parts = host.split('.');
  // en.wikipedia.org -> EN; the length check keeps sites like ab.co.jp a host
  if (parts.length > 2 &&
      RegExp(r'^[a-z]{2}$').hasMatch(parts.first) &&
      parts[parts.length - 2].length > 3) {
    return parts.first.toUpperCase();
  }
  return host.startsWith('www.') ? host.substring(4) : host;
}
