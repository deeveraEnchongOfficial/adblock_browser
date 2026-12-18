/// Builds the JS snippet that injects element-hiding CSS for [selectors]
/// into the page and re-applies it as the DOM mutates (late-loading ads).
/// Returns an empty string when there is nothing to inject.
String cosmeticInjectionJs(List<String> selectors) {
  if (selectors.isEmpty) return '';
  final joined =
      selectors.map((s) => s.replaceAll(r'\', r'\\').replaceAll('"', r'\"')).join(',');
  return '''
(function() {
  if (window.__abCosmeticInjected) return;
  window.__abCosmeticInjected = true;
  var css = "$joined{display:none!important;visibility:hidden!important}";
  function inject() {
    if (document.getElementById('__abCosmeticStyle')) return;
    var el = document.createElement('style');
    el.id = '__abCosmeticStyle';
    el.textContent = css;
    (document.head || document.documentElement).appendChild(el);
  }
  inject();
  new MutationObserver(inject).observe(document.documentElement, {childList:true, subtree:true});
})();
''';
}
