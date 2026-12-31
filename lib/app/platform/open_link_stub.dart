/// Non-web stub: keeps what was asked for, for tests.
final List<Uri> openedLinks = [];

void openInNewTab(Uri url) => openedLinks.add(url);
