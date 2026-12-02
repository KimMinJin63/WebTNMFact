import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_state_manager/get_state_manager.dart';
import 'package:intl/intl.dart';
import 'package:tnm_fact/controller/admin_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:tnm_fact/utils/app_routes.dart';
import 'package:tnm_fact/utils/web_history.dart';

class HomeController extends GetxController {
  RxInt selectedIndex = 0.obs;
  // 이슈 팩트 세부 메뉴 ('전체' 또는 CategoryHelper.issueSubCategories 중 하나)
  RxString selectedIssueSub = '전체'.obs;
  final TextEditingController searchController = TextEditingController();
  final ScrollController scrollController = ScrollController();
  var isLoadingDetail = false.obs;
  final FocusNode searchFocusNode = FocusNode();
  RxList<Map<String, dynamic>> postList = <Map<String, dynamic>>[].obs;
  RxList<Map<String, dynamic>> dailyPostList = <Map<String, dynamic>>[].obs;
  RxList<Map<String, dynamic>> focusPostList = <Map<String, dynamic>>[].obs;
  RxList<Map<String, dynamic>> insightPostList = <Map<String, dynamic>>[].obs;
  RxList<Map<String, dynamic>> peoplePostList = <Map<String, dynamic>>[].obs;
  RxList<Map<String, dynamic>> originalPostList = <Map<String, dynamic>>[].obs;
  RxList<Map<String, dynamic>> originalDailyPostList =
      <Map<String, dynamic>>[].obs;
  RxList<Map<String, dynamic>> originalInsightPostList =
      <Map<String, dynamic>>[].obs;
  RxList<Map<String, dynamic>> originalFocusPostList =
      <Map<String, dynamic>>[].obs;
  RxList<Map<String, dynamic>> originalPeoplePostList =
      <Map<String, dynamic>>[].obs;

  final isLoading = false.obs;
  RxBool isSearching = false.obs;
  RxBool isLoaded = false.obs;

  var currentPage = 'home'.obs; // ✅ 현재 페이지 상태
  Map<String, dynamic>? selectedPost;

  void selectTab(int index) {
    selectedIndex.value = index;
    if (index != 4) selectedIssueSub.value = '전체';
    clearFocus();
    // searchController.clear();
    // postList.assignAll(originalPostList);
    // dailyPostList.assignAll(originalDailyPostList);
    // insightPostList.assignAll(originalInsightPostList);

    final hasKeyword = searchController.text.trim().isNotEmpty;

    if (hasKeyword) {
      findPost();
      return;
    }

    switch (index) {
      case 0:
        loadAllPosts();
        break;
      case 2:
        loadFocusPosts();
        break;
      case 3:
        loadInsightPosts();
        break;
      case 4:
        loadDailyPosts();
        break;
      case 5:
        loadPeoplePosts();
        break;
      default:
        loadAllPosts();
    }
  }

  void clearFocus() {
    if (searchFocusNode.context == null) return;
    if (searchFocusNode.hasFocus) {
      searchFocusNode.unfocus();
    }
  }

  void _refreshVisibleList(
    RxList<Map<String, dynamic>> list,
    List<Map<String, dynamic>> data,
  ) {
    if (isSearching.value && searchController.text.trim().isNotEmpty) {
      findPost();
    } else {
      list.value = data;
    }
  }

  @override
  void onInit() {
    super.onInit();
    isLoading.value = true;
    loadAllPosts();
    loadDailyPosts();
    loadFocusPosts();
    loadInsightPosts();
    loadPeoplePosts();
    print('지금 탭의 갯수는?? : ${postList.length}');
    print('지금 탭의 갯수는?? : ${dailyPostList.length}');
    print('지금 탭의 갯수는?? : ${focusPostList.length}');
    print('지금 탭의 갯수는?? : ${insightPostList.length}');
    print('지금 탭의 갯수는?? : ${peoplePostList.length}');
  }

  @override
  void onClose() {
    searchController.dispose();
    searchFocusNode.dispose();
    scrollController.dispose();
    super.onClose();
  }

  Future<Map<String, int>> fetchDailyVisits() async {
    final snapshot =
        await FirebaseFirestore.instance.collection('visits').get();
    Map<String, int> dailyCounts = {};

    for (var doc in snapshot.docs) {
      final data = doc.data();
      final date = data['date'] ?? '';
      if (date.isNotEmpty) {
        dailyCounts[date] = (dailyCounts[date] ?? 0) + 1;
      }
    }

    return dailyCounts;
  }

  Map<String, dynamic>? findPostInCacheByTitle(String title) {
  final allLists = [
    postList,
    dailyPostList,
    focusPostList,
    insightPostList,
    peoplePostList,
    originalPostList,
    originalDailyPostList,
    originalFocusPostList,
    originalInsightPostList,
    originalPeoplePostList,
  ];

  for (final list in allLists) {
    for (final post in list) {
      if (post['title']?.toString() == title) {
        return post;
      }
    }
  }

  return null;
}

Future<Map<String, dynamic>?> fetchPostByTitle(String title) async {
  final snapshot = await FirebaseFirestore.instance
      .collection('post')
      .where('title', isEqualTo: title)
      .limit(1)
      .get();

  if (snapshot.docs.isEmpty) return null;

  final doc = snapshot.docs.first;
  final data = doc.data();

  if (data['status'] != '발행') return null;

  return _mapPostDocument(doc.id, data);
}

  Map<String, dynamic>? findPostInCache(String id) {
    final allLists = [
      postList,
      dailyPostList,
      focusPostList,
      insightPostList,
      peoplePostList,
      originalPostList,
      originalDailyPostList,
      originalFocusPostList,
      originalInsightPostList,
      originalPeoplePostList,
    ];

    for (final list in allLists) {
      for (final post in list) {
        if (post['id']?.toString() == id) {
          return post;
        }
      }
    }
    return null;
  }

  Future<Map<String, dynamic>?> fetchPostById(String id) async {
    final doc =
        await FirebaseFirestore.instance.collection('post').doc(id).get();
    if (!doc.exists) return null;

    final data = doc.data()!;
    if (data['status'] != '발행') return null;

    return _mapPostDocument(doc.id, data);
  }

  /// 서버 HTML에 넣어 둔 글 데이터(functions/render.js의 embeddedPostData)를
  /// Firestore 문서와 같은 모양으로 바꾼다. 날짜가 없으면 null.
  Map<String, dynamic>? mapEmbeddedPost(Map<String, dynamic> data) {
    final dateMs = data['dateMs'];
    if (dateMs is! num) return null;
    final created = DateTime.fromMillisecondsSinceEpoch(dateMs.toInt());
    final display = DateFormat('yyyy-MM-dd HH:mm', 'ko_KR').format(created);
    return {
      'id': data['id'] ?? '',
      'title': data['title'] ?? '',
      'final_article': data['final_article'] ?? '',
      'editor': data['editor'],
      'date': display,
      'viewpoint': 0,
      'status': data['status'],
      'category': data['category'],
      'subCategory': data['subCategory'] ?? '',
      'sortAt': created.millisecondsSinceEpoch,
    };
  }

  Map<String, dynamic> _mapPostDocument(
      String docId, Map<String, dynamic> data) {
    final ts = data['date'] as Timestamp;
    final created = ts.toDate();
    final display = DateFormat('yyyy-MM-dd HH:mm', 'ko_KR').format(created);
    final baseTitle = (data['title'] as String?) ??
        DateFormat('yy.MM.dd', 'ko_KR').format(created);
    // final normalizedTitle =
    //     normalizeTitleForCategory(baseTitle, data['category']);

    return {
      'id': docId,
      'title': baseTitle,
      'final_article': data['final_article'] ?? data['content'] ?? '',
      'editor': data['editor'] ?? data['author'],
      'date': display,
      'viewpoint': data['viewpoint'] ?? data['viewPoint'] ?? 0,
      'status': data['status'],
      'category': data['category'],
      'subCategory': data['subCategory'] ?? '',
      'sortAt': created.millisecondsSinceEpoch,
    };
  }

Future<void> handlePostTap(Map<String, dynamic> post) async {
  if (isLoadingDetail.value) return;
  isLoadingDetail.value = true;

  try {
    final admin = Get.find<AdminController>();
    final user = FirebaseAuth.instance.currentUser;

    final postId = post['id']?.toString() ?? '';
    final postTitle = post['title']?.toString() ?? '';

    print('포스트 아이디 : $postId');
    print('포스트 제목 : $postTitle');

    if (postTitle.isEmpty) return;

    // URL은 제목 기준
    final postPath =
        AppRoutes.postDetail(Uri.encodeComponent(postTitle));

    print('포스트 경로 : $postPath');

    final openedFromHome = kIsWeb && isBrowserOnHomePath();

    await Get.toNamed(postPath);

    if (kIsWeb && openedFromHome) {
      repairBrowserHistoryAfterPostOpen(postPath);
    }

    // 조회수 증가는 문서 ID 기준
    if (postId.isNotEmpty) {
      await admin.incrementViewCount(postId);
    }

    if (user == null) {
      final cred = await FirebaseAuth.instance.signInAnonymously();
      final userId = cred.user!.uid;

      if (postId.isNotEmpty) {
        await admin.incrementViewCount(postId);
      }

      logVisit(userId);
    } else {
      logVisit(user.uid);
    }
  } finally {
    isLoadingDetail.value = false;
  }
}

  Future findPost() async {
    final searchQuery = searchController.text.trim().toLowerCase();
    final tabIndex = selectedIndex.value;

    isSearching.value = searchQuery.isNotEmpty; // ✅ 검색 상태 반영

    switch (tabIndex) {
      case 0:
        print('전체기사 탭에서 검색 실행: $searchQuery');
        postList.value = originalPostList
            .where((p) =>
                p['title']?.toString().toLowerCase().contains(searchQuery) ??
                false)
            .toList();
        break;
      case 4:
        print('데일리팩트 탭에서 검색 실행: $searchQuery');
        dailyPostList.value = originalDailyPostList
            .where((p) =>
                p['title']?.toString().toLowerCase().contains(searchQuery) ??
                false)
            .toList();
        break;
      case 2:
        print('포커스팩트 탭에서 검색 실행: $searchQuery');
        focusPostList.value = originalFocusPostList
            .where((p) =>
                p['title']?.toString().toLowerCase().contains(searchQuery) ??
                false)
            .toList();
        break;
      case 3:
        print('인사이트팩트 탭에서 검색 실행: $searchQuery');
        insightPostList.value = originalInsightPostList
            .where((p) =>
                p['title']?.toString().toLowerCase().contains(searchQuery) ??
                false)
            .toList();
        break;
      case 5:
        print('피플&뷰 탭에서 검색 실행: $searchQuery');
        peoplePostList.value = originalPeoplePostList
            .where((p) =>
                p['title']?.toString().toLowerCase().contains(searchQuery) ??
                false)
            .toList();
        break;
    }
  }

  void logVisit(String userId) {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    FirebaseFirestore.instance.collection('visits').doc('$userId-$today').set({
      'userId': userId,
      'date': today,
      'timestamp': FieldValue.serverTimestamp(),
    });
    print('방문자 확인');
  }

  Future<void> initAuth() async {
    final auth = FirebaseAuth.instance;
    if (auth.currentUser == null) {
      final cred = await auth.signInAnonymously();
      print("익명 로그인 완료: ${cred.user!.uid}");
    } else {
      print("이미 로그인된 유저: ${auth.currentUser!.uid}");
    }
  }

  Future loadAllPosts() async {
    isLoading.value = true;
    FirebaseFirestore.instance
        .collection('post')
        .where('status', isEqualTo: '발행')
        .orderBy('date', descending: true)
        .snapshots() // ✅ get() 대신 snapshots()
        .listen((snapshot) {
      final mapped = snapshot.docs.map((doc) {
        final data = doc.data();
        final ts = data['date'] as Timestamp;
        final created = ts.toDate();
        final display = DateFormat('yyyy-MM-dd HH:mm', 'ko_KR').format(created);
        final baseTitle = (data['title'] as String?) ??
            DateFormat('yy.MM.dd', 'ko_KR').format(created);
        // print('🔥🔥🔥🔥🔥🔥🔥🔥🔥기본 제목은 : $baseTitle');
        // final normalizedTitle =
        //     normalizeTitleForCategory(baseTitle, data['category']);

        return {
          'id': doc.id,
          'title': baseTitle,
          'final_article': data['final_article'] ?? data['content'] ?? '',
          'editor': data['editor'] ?? data['author'],
          'date': display,
          'viewpoint': data['viewpoint'] ?? data['viewPoint'] ?? 0,
          'status': data['status'],
          'category': data['category'],
          'subCategory': data['subCategory'] ?? '',
          'sortAt': created.millisecondsSinceEpoch, // ✅ 추가!
        };
      }).toList();
      originalPostList.value = mapped;
      _refreshVisibleList(postList, mapped);
      if (isLoading.value) isLoading.value = false;

      print('🔥 실시간 업데이트됨! 현재 총 게시글 수: ${postList.length}');
      isLoading.value = false;
    });
  }

  loadDailyPosts() {
    FirebaseFirestore.instance
        .collection('post')
        .where('category', isEqualTo: '이슈 팩트')
        .where('status', isEqualTo: '발행')
        .orderBy('date', descending: true)
        .snapshots()
        .listen((snapshot) {
      final mapped = snapshot.docs.map((doc) {
        final data = doc.data();
        final ts = data['date'] as Timestamp; // ✅ Timestamp 가정
        final created = ts.toDate();
        final display = DateFormat('yyyy-MM-dd HH:mm', 'ko_KR').format(created);
        final baseTitle = (data['title'] as String?) ??
            DateFormat('yy.MM.dd', 'ko_KR').format(created);
        // final normalizedTitle =
        //     normalizeTitleForCategory(baseTitle, data['category']);
        return {
          'id': doc.id,
          'title': baseTitle,
          'final_article': data['final_article'] ?? data['content'] ?? '',
          'editor': data['editor'] ?? data['author'],
          'date': display,
          'viewpoint': data['viewpoint'] ?? data['viewPoint'] ?? 0,
          'status': data['status'],
          'category': data['category'],
          'subCategory': data['subCategory'] ?? '',
        };
      }).toList();

      originalDailyPostList.value = mapped;
      _refreshVisibleList(dailyPostList, mapped);

      print('🔥 데일리 팩트 실시간 반영: ${dailyPostList.length}');
    });
  }

  loadInsightPosts() {
    FirebaseFirestore.instance
        .collection('post')
        .where('category', isEqualTo: '인사이트 팩트')
        .where('status', isEqualTo: '발행')
        .orderBy('date', descending: true)
        .snapshots()
        .listen((snapshot) {
      final mapped = snapshot.docs.map((doc) {
        final data = doc.data();
        final ts = data['date'] as Timestamp; // ✅ Timestamp 가정
        final created = ts.toDate();
        final display = DateFormat('yyyy-MM-dd HH:mm', 'ko_KR').format(created);
        final baseTitle = (data['title'] as String?) ??
            DateFormat('yy.MM.dd', 'ko_KR').format(created);
        // final normalizedTitle =
        //     normalizeTitleForCategory(baseTitle, data['category']);
        return {
          'id': doc.id,
          'title': baseTitle,
          'final_article': data['final_article'] ?? data['content'] ?? '',
          'editor': data['editor'] ?? data['author'],
          'date': display,
          'viewpoint': data['viewpoint'] ?? data['viewPoint'] ?? 0,
          'status': data['status'],
          'category': data['category'],
          'subCategory': data['subCategory'] ?? '',
        };
      }).toList();
      originalInsightPostList.value = mapped;
      _refreshVisibleList(insightPostList, mapped);

      print('🔥 인사이트 팩트 실시간 반영: ${insightPostList.length}');
    });
  }

  loadFocusPosts() {
    FirebaseFirestore.instance
        .collection('post')
        .where('category', isEqualTo: '포커스 팩트')
        .where('status', isEqualTo: '발행')
        .orderBy('date', descending: true)
        .snapshots()
        .listen((snapshot) {
      final mapped = snapshot.docs.map((doc) {
        final data = doc.data();
        final ts = data['date'] as Timestamp;
        final created = ts.toDate();
        final display = DateFormat('yyyy-MM-dd HH:mm', 'ko_KR').format(created);
        final baseTitle = (data['title'] as String?) ??
            DateFormat('yy.MM.dd', 'ko_KR').format(created);
        // final normalizedTitle =
        //     normalizeTitleForCategory(baseTitle, data['category']);
        return {
          'id': doc.id,
          'title': baseTitle,
          'final_article': data['final_article'] ?? data['content'] ?? '',
          'editor': data['editor'] ?? data['author'],
          'date': display,
          'viewpoint': data['viewpoint'] ?? data['viewPoint'] ?? 0,
          'status': data['status'],
          'category': data['category'],
          'subCategory': data['subCategory'] ?? '',
        };
      }).toList();

      originalFocusPostList.value = mapped;
      _refreshVisibleList(focusPostList, mapped);
      print('🔥 포커스 팩트 실시간 반영: ${focusPostList.length}');
    });
  }

  loadPeoplePosts() {
    FirebaseFirestore.instance
        .collection('post')
        .where('category', isEqualTo: '피플&뷰')
        .where('status', isEqualTo: '발행')
        .orderBy('date', descending: true)
        .snapshots()
        .listen((snapshot) {
      final mapped = snapshot.docs.map((doc) {
        final data = doc.data();
        final ts = data['date'] as Timestamp;
        final created = ts.toDate();
        final display = DateFormat('yyyy-MM-dd HH:mm', 'ko_KR').format(created);
        final baseTitle = (data['title'] as String?) ??
            DateFormat('yy.MM.dd', 'ko_KR').format(created);
        // final normalizedTitle =
        //     normalizeTitleForCategory(baseTitle, data['category']);
        return {
          'id': doc.id,
          'title': baseTitle,
          'final_article': data['final_article'] ?? data['content'] ?? '',
          'editor': data['editor'] ?? data['author'],
          'date': display,
          'viewpoint': data['viewpoint'] ?? data['viewPoint'] ?? 0,
          'status': data['status'],
          'category': data['category'],
          'subCategory': data['subCategory'] ?? '',
        };
      }).toList();

      originalPeoplePostList.value = mapped;
      _refreshVisibleList(peoplePostList, mapped);
      print('🔥 피플&뷰 실시간 반영: ${peoplePostList.length}');
    });
  }
}
