
class AppRoutes {
  static const login = '/admin'; //로그인
  // static const admin = '/adminHome'; //어드민 페이지
  static const home = '/'; // 메인 페이지
  static const post = '/post/:id'; // 게시글 상세

  /// Firestore 문서 ID(제목 기반 한글 등)를 URL 경로에 안전하게 넣기 위한 인코딩
  static String encodePostId(String id) => Uri.encodeComponent(id);

  static String decodePostId(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    // 예전에 이중 인코딩된 링크(%25EC...)도 열리도록 더 이상 바뀌지 않을 때까지 디코딩
    var result = raw;
    for (var i = 0; i < 3 && result.contains('%'); i++) {
      try {
        final decoded = Uri.decodeComponent(result);
        if (decoded == result) break;
        result = decoded;
      } catch (_) {
        break;
      }
    }
    return result;
  }

  static String postDetail(String id) => '/post/${encodePostId(id)}';
  // static const create = '/create'; // 작성 페이지
  // static const edit = '/edit'; // 수정 페이지
  // static const detail = DetailPage.route; // 수정 페이지
  // static const dash = '/dash'; // 수정 페이지
  static const layout = '/admin/home'; // 수정 페이지
  static const service = '/service'; // 수정 페이지
  static const privacy = '/privacy'; // 개인정보 처리방침
  static const youth = '/youth'; // 청소년보호정책
}
