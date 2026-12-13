/// Repeats the content of an HTML body without duplicating document wrappers.
String repeatHtmlBody(String html, int copies) {
  if (copies <= 1) return html;
  final bodyOpen = RegExp(
    r'<body[^>]*>',
    caseSensitive: false,
  ).firstMatch(html);
  final bodyClose = RegExp(
    r'</body>',
    caseSensitive: false,
  ).firstMatch(html);
  if (bodyOpen == null || bodyClose == null) return html;
  final body = html.substring(bodyOpen.end, bodyClose.start);
  return html.replaceRange(
    bodyClose.start,
    bodyClose.start,
    List<String>.filled(copies - 1, body).join(),
  );
}
