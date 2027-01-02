/// A web address as it is stored: trimmed, null when blank, and a bare
/// address like "bbc.co.uk/food" gets "https://".
String? cleanLink(String? link) {
  final l = link?.trim();
  if (l == null || l.isEmpty) return null;
  return RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*:').hasMatch(l) ? l : 'https://$l';
}
