class BrowserTab {
  BrowserTab({
    required this.id,
    required this.url,
    this.title = 'New Tab',
    this.incognito = false,
    this.blockedCount = 0,
    this.isLoading = false,
    this.progress = 0,
  });

  final String id;
  String url;
  String title;
  bool incognito;
  int blockedCount;
  bool isLoading;
  double progress;

  /// Original URL while reader mode is showing extracted content.
  String? readerSourceUrl;

  Map<String, dynamic> toMap() =>
      {'id': id, 'url': url, 'title': title, 'position': 0};

  static BrowserTab fromMap(Map<String, dynamic> m) => BrowserTab(
        id: m['id'] as String,
        url: m['url'] as String,
        title: m['title'] as String,
      );
}
