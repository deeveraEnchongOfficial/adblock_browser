/// Common second-level public suffixes where the registrable domain is the
/// last three labels rather than two. Not a full Public Suffix List — enough
/// for third-party detection accuracy on common TLDs.
const _secondLevelSuffixes = {
  'co.uk', 'org.uk', 'ac.uk', 'gov.uk',
  'com.au', 'net.au', 'org.au',
  'co.jp', 'or.jp', 'ne.jp',
  'com.br', 'com.cn', 'com.tw', 'com.hk', 'com.sg', 'com.mx',
  'co.in', 'co.nz', 'co.kr', 'co.za',
};

/// Returns the registrable domain (eTLD+1 approximation) for [host].
String registrableDomain(String host) {
  final labels = host.split('.');
  if (labels.length <= 2) return host;
  final lastTwo = '${labels[labels.length - 2]}.${labels.last}';
  if (_secondLevelSuffixes.contains(lastTwo) && labels.length >= 3) {
    return '${labels[labels.length - 3]}.$lastTwo';
  }
  return lastTwo;
}
