String prettyProject(String id) {
  final withSpaces = id.replaceAll(RegExp(r'[_-]+'), ' ');
  return withSpaces
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
      .join(' ');
}
