import 'dart:convert';
import 'dart:html' as html;

// 검색 등으로 /post/… 에 바로 들어오면 서버(functions/render.js)가 만든 HTML 기사가 먼저 보이고,
// Flutter 화면은 상세 화면이 다 그려질 때까지 숨겨져 있다. 여기 함수들로 그 화면을 넘겨받는다.

/// 서버 HTML 기사가 아직 떠 있고 Flutter 화면으로 넘어가기 전인지
bool isHtmlHandoffPending() {
  if (html.document.getElementById('tnm-article') == null) return false;
  return !(html.document.documentElement?.classes.contains('tnm-ready') ??
      false);
}

/// HTML 기사에서 사용자가 스크롤한 위치
double htmlScrollY() => html.window.scrollY.toDouble();

/// Flutter 상세 화면이 준비됐다고 알린다 — HTML이 Flutter 화면으로 바뀐다.
void completeHtmlHandoff() {
  html.window.dispatchEvent(html.Event('tnm-flutter-ready'));
}

/// 서버 HTML에 같이 넣어 둔 글 데이터를 한 번만 꺼낸다.
Map<String, dynamic>? takeEmbeddedPostData() {
  final element = html.document.getElementById('tnm-post-data');
  if (element == null) return null;
  final text = element.text ?? '';
  element.remove();
  try {
    final data = jsonDecode(text);
    return data is Map<String, dynamic> ? data : null;
  } catch (_) {
    return null;
  }
}
