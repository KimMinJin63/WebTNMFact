import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tnm_fact/controller/home_controller.dart';
import 'package:tnm_fact/utils/app_color.dart';
import 'package:tnm_fact/utils/html_handoff.dart';
import 'package:tnm_fact/utils/app_navigation.dart';
import 'package:tnm_fact/utils/app_routes.dart';
import 'package:tnm_fact/utils/app_text_style.dart';
import 'package:tnm_fact/view/page/detail_page.dart';

class PostDetailPage extends StatefulWidget {
  const PostDetailPage({super.key});

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  Map<String, dynamic>? _post;
  bool _loading = true;
  final ScrollController _scrollController = ScrollController();

  /// 서버 HTML 기사가 먼저 떠 있는 상태로 들어왔는지 (검색 등으로 /post/… 에 바로 접속)
  final bool _fromServerHtml = isHtmlHandoffPending();

  @override
  void initState() {
    super.initState();

    // 서버 HTML에 같이 온 글 데이터가 있으면 Firestore를 다시 조회하지 않고 바로 그린다.
    final embedded = _embeddedPost();
    if (embedded != null) {
      _post = embedded;
      _loading = false;
      _handOffFromServerHtml();
    } else {
      _loadPost();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Map<String, dynamic>? _embeddedPost() {
    final data = takeEmbeddedPostData();
    if (data == null) return null;
    final title = AppRoutes.decodePostId(Get.parameters['id']);
    if (title.isEmpty || data['title'] != title) return null;
    return Get.find<HomeController>().mapEmbeddedPost(data);
  }

  /// 상세 화면이 그려지면 HTML에서 읽던 위치로 스크롤을 맞춘 뒤 HTML → Flutter로 바꾼다.
  void _handOffFromServerHtml() {
    if (!_fromServerHtml) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_scrollController.hasClients) {
        final position = _scrollController.position;
        final y = htmlScrollY().clamp(0.0, position.maxScrollExtent);
        _scrollController.jumpTo(y);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => completeHtmlHandoff());
      WidgetsBinding.instance.scheduleFrame();
    });
  }

  Future<void> _loadPost() async {
    final title = AppRoutes.decodePostId(Get.parameters['id']);

    if (title.isEmpty) {
      setState(() => _loading = false);
      return;
    }

    final controller = Get.find<HomeController>();

    final cached = controller.findPostInCacheByTitle(title);
    final post = cached ?? await controller.fetchPostByTitle(title);

    if (!mounted) return;

    setState(() {
      _post = post;
      _loading = false;
    });
    // 글을 찾지 못하면 HTML 기사를 그대로 둔다.
    if (post != null) _handOffFromServerHtml();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // 웹: Safari 스와이프·브라우저 뒤로가기가 Navigator.pop을 막지 않도록 허용
      canPop: kIsWeb,
      onPopInvokedWithResult: kIsWeb
          ? null
          : (didPop, result) {
              if (!didPop) {
                navigateBackToHome(context: context);
              }
            },
      child: Scaffold(
        backgroundColor: AppColor.background,
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _post == null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '게시글을 찾을 수 없습니다.',
                          style: AppTextStyle.koRegular18(),
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: () => navigateBackToHome(context: context),
                          child: Text(
                            '목록으로 돌아가기',
                            style: AppTextStyle.koSemiBold14()
                                .copyWith(color: AppColor.primary),
                          ),
                        ),
                      ],
                    ),
                  )
                : DetailView(post: _post!, scrollController: _scrollController),
      ),
    );
  }
}
