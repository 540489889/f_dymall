/// 拼多多专区: /pdd/api/goods/cats 类目 + /pdd/api/goods/search 搜索
/// * 首页 PDD 模式分类栏右侧「拼多多专区」入口进入, 与自营商品列表完全隔离
library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../api/pdd.dart';
import '../../components/loading.dart';

class PddZonePage extends StatefulWidget {
  const PddZonePage({super.key});

  @override
  State<PddZonePage> createState() => _PddZonePageState();
}

class _PddZonePageState extends State<PddZonePage> {
  static const Color primary = Color(0xFFFF2C55);

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> cats = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> subCats = <Map<String, dynamic>>[];
  int? selectedCatId;
  int? selectedSubCatId;

  String keyword = '';
  String searchId = '';
  String listId = '';
  List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
  int page = 1;
  final int pageSize = 12;
  bool hasMore = true;
  bool loading = false;
  bool firstLoad = true;
  // 请求序号: 切类目/搜索时自增, 丢弃在途的旧响应
  int _requestSeq = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (loading || !hasMore) return;
      final ScrollPosition position = _scrollController.position;
      if (position.maxScrollExtent - position.pixels <= 300) _loadGoods();
    });
    _loadCats();
    _loadGoods(refresh: true);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadCats() async {
    final Map<String, dynamic> res = await PddApi.cats(parentCatId: 0);
    final List<dynamic> list = res['list'] is List ? res['list'] as List : const <dynamic>[];
    if (!mounted) return;
    setState(() {
      cats = list.whereType<Map>().map((Map e) => Map<String, dynamic>.from(e)).toList();
    });
  }

  Future<void> _loadSubCats(int parentCatId) async {
    final Map<String, dynamic> res = await PddApi.cats(parentCatId: parentCatId);
    final List<dynamic> list = res['list'] is List ? res['list'] as List : const <dynamic>[];
    if (!mounted) return;
    setState(() {
      subCats = list.whereType<Map>().map((Map e) => Map<String, dynamic>.from(e)).toList();
    });
  }

  Future<void> _loadGoods({bool refresh = false}) async {
    if ((loading && !refresh) || (!hasMore && !refresh)) return;
    final int seq = _requestSeq;
    setState(() => loading = true);
    final Map<String, dynamic> res = await PddApi.search(
      keyword: keyword,
      catId: selectedSubCatId ?? selectedCatId,
      page: page,
      pageSize: pageSize,
      listId: refresh ? null : listId,
    );
    final List<dynamic> list = res['list'] is List ? res['list'] as List : const <dynamic>[];
    final int total = int.tryParse('${res['total'] ?? 0}') ?? 0;
    final String nextSearchId = '${res['search_id'] ?? ''}';
    final List<Map<String, dynamic>> cards = PddApi.toCardList(list);
    for (final Map<String, dynamic> card in cards) {
      card['searchId'] = nextSearchId;
    }
    if (!mounted || seq != _requestSeq) return;
    setState(() {
      searchId = nextSearchId;
      listId = '${res['list_id'] ?? ''}';
      if (refresh) {
        items = cards;
      } else {
        items.addAll(cards);
      }
      page += 1;
      hasMore = list.isNotEmpty && (total <= 0 || items.length < total);
      loading = false;
      firstLoad = false;
    });
  }

  Future<void> _resetAndReload({int? catId, int? subCatId, String? searchKeyword}) async {
    _requestSeq += 1;
    setState(() {
      selectedCatId = catId;
      selectedSubCatId = subCatId;
      if (subCatId == null) subCats = <Map<String, dynamic>>[];
      keyword = searchKeyword ?? keyword;
      page = 1;
      hasMore = true;
      listId = '';
      firstLoad = true;
    });
    await _loadGoods(refresh: true);
  }

  void _onCatTap(int catId) {
    if (selectedCatId == catId && selectedSubCatId == null) {
      _resetAndReload(catId: null, searchKeyword: keyword);
      return;
    }
    _resetAndReload(catId: catId);
    _loadSubCats(catId);
  }

  void _onSubCatTap(int catId) {
    if (selectedSubCatId == catId) {
      _resetAndReload(catId: selectedCatId);
      return;
    }
    _resetAndReload(catId: selectedCatId, subCatId: catId);
  }

  void _openDetail(Map<String, dynamic> item) {
    final String goodsSign = '${item['goodsSign'] ?? ''}';
    if (goodsSign.isEmpty) {
      Get.snackbar('提示', '商品信息异常', snackPosition: SnackPosition.BOTTOM);
      return;
    }
    Get.toNamed('/pdd/goods', arguments: <String, dynamic>{
      'goodsSign': goodsSign,
      'searchId': '${item['searchId'] ?? searchId}',
      'preview': <String, dynamic>{
        'image': '${item['image'] ?? ''}',
        'title': '${item['title'] ?? ''}',
        'price': item['price'] ?? 0,
        'marketPrice': item['marketPrice'] ?? 0,
        'couponMoney': item['couponMoney'] ?? 0,
        'saleNum': '${item['saleNum'] ?? ''}',
      },
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // 顶部红色渐变: 状态栏透明 + 白色图标
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F5F5),
        body: Column(
          children: <Widget>[
            _buildHeader(),
            _buildCategories(),
            Expanded(child: _buildGoods()),
          ],
        ),
      ),
    );
  }

  /// 顶部渐变头: 返回 + 搜索框(不显示页面标题)
  Widget _buildHeader() {
    final double statusBar = MediaQuery.paddingOf(context).top;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFFF2C55), Color(0xFFFF9C55)],
        ),
      ),
      padding: EdgeInsets.fromLTRB(12.0, statusBar + 8.0, 12.0, 16.0),
      child: Row(
        children: <Widget>[
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Get.back(),
            child: Container(
              width: 34.0,
              height: 34.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), shape: BoxShape.circle),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16.0, color: Colors.white),
            ),
          ),
          const SizedBox(width: 10.0),
          Expanded(
            child: Container(
              height: 38.0,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(19.0),
                boxShadow: <BoxShadow>[
                  BoxShadow(color: const Color(0x1A000000), blurRadius: 6.0, offset: const Offset(0.0, 2.0)),
                ],
              ),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (String value) => _resetAndReload(searchKeyword: value.trim()),
                decoration: const InputDecoration(
                  hintText: '搜索拼多多商品',
                  hintStyle: TextStyle(fontSize: 13.0, color: Colors.grey),
                  border: InputBorder.none,
                  isDense: true,
                  prefixIcon: Icon(Icons.search, size: 18.0, color: Colors.grey),
                  contentPadding: EdgeInsets.symmetric(vertical: 10.0),
                ),
                style: const TextStyle(fontSize: 13.0),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategories() {
    return Container(
      // 上移 10px 压住渐变头下沿, 形成圆角白色面板
      transform: Matrix4.translationValues(0.0, -10.0, 0.0),
      padding: const EdgeInsets.only(top: 10.0, bottom: 10.0),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.0)),
        boxShadow: <BoxShadow>[BoxShadow(color: Color(0x0D000000), blurRadius: 6.0, offset: Offset(0.0, 2.0))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            height: 30.0,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              itemCount: cats.length + 1,
              separatorBuilder: (BuildContext context, int index) => const SizedBox(width: 8.0),
              itemBuilder: (BuildContext context, int index) {
                if (index == 0) return _catChip('全部', selectedCatId == null, () => _onAllTap());
                final Map<String, dynamic> cat = cats[index - 1];
                final int catId = int.tryParse('${cat['cat_id'] ?? 0}') ?? 0;
                return _catChip(
                  '${cat['cat_name'] ?? ''}',
                  selectedCatId == catId && selectedSubCatId == null,
                  () => _onCatTap(catId),
                );
              },
            ),
          ),
          if (subCats.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: SizedBox(
                height: 28.0,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  itemCount: subCats.length + 1,
                  separatorBuilder: (BuildContext context, int index) => const SizedBox(width: 8.0),
                  itemBuilder: (BuildContext context, int index) {
                    if (index == 0) return _catChip('该分类全部', selectedSubCatId == null, () => _onSubCatAllTap(), compact: true);
                    final Map<String, dynamic> cat = subCats[index - 1];
                    final int catId = int.tryParse('${cat['cat_id'] ?? 0}') ?? 0;
                    return _catChip(
                      '${cat['cat_name'] ?? ''}',
                      selectedSubCatId == catId,
                      () => _onSubCatTap(catId),
                      compact: true,
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _catChip(String label, bool selected, VoidCallback onTap, {bool compact = false}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 13.0),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? primary : const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(15.0),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: compact ? 11.0 : 12.0,
            color: selected ? Colors.white : Colors.grey.shade700,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  void _onAllTap() {
    if (selectedCatId == null) return;
    _resetAndReload(catId: null);
  }

  void _onSubCatAllTap() {
    if (selectedSubCatId == null) return;
    _resetAndReload(catId: selectedCatId);
  }

  Widget _buildGoods() {
    if (firstLoad && items.isEmpty) return const Center(child: Loading(title: '加载中...'));
    if (items.isEmpty) {
      return RefreshIndicator(
        color: primary,
        onRefresh: () => _resetAndReload(searchKeyword: keyword),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: <Widget>[
            const SizedBox(height: 80.0),
            Center(
              child: Text(loading ? '加载中...' : '暂无商品', style: const TextStyle(fontSize: 14.0, color: Colors.grey)),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      color: primary,
      onRefresh: () => _resetAndReload(searchKeyword: keyword),
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: <Widget>[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(10.0, 10.0, 10.0, 4.0),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12.0,
                crossAxisSpacing: 10.0,
                childAspectRatio: 0.58,
              ),
              delegate: SliverChildBuilderDelegate(
                (BuildContext context, int index) => _buildCard(items[index]),
                childCount: items.length,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20.0),
              child: Center(
                child: Text(
                  loading ? '加载中...' : (hasMore ? '' : '没有更多了'),
                  style: const TextStyle(fontSize: 12.0, color: Colors.grey),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> item) {
    final num price = (item['price'] as num?) ?? 0;
    final num marketPrice = (item['marketPrice'] as num?) ?? 0;
    final num couponMoney = (item['couponMoney'] as num?) ?? 0;
    final String saleNum = '${item['saleNum'] ?? ''}';
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openDetail(item),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.0),
          boxShadow: <BoxShadow>[
            BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8.0, offset: const Offset(0.0, 2.0)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Stack(
                children: <Widget>[
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(10.0)),
                    child: CachedNetworkImage(
                      imageUrl: '${item['image'] ?? ''}',
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      memCacheWidth: 540,
                      placeholder: (BuildContext context, String url) => Container(color: const Color(0xFFEEEEEE)),
                      errorWidget: (BuildContext context, String url, Object error) => Container(
                        color: const Color(0xFFEEEEEE),
                        alignment: Alignment.center,
                        child: const Icon(Icons.broken_image_outlined, size: 28.0, color: Colors.grey),
                      ),
                    ),
                  ),
                  if (couponMoney > 0)
                    Positioned(
                      left: 6.0,
                      top: 6.0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                        decoration: BoxDecoration(color: primary, borderRadius: BorderRadius.circular(4.0)),
                        child: Text(
                          '券¥${couponMoney.toStringAsFixed(2)}',
                          style: const TextStyle(color: Colors.white, fontSize: 10.0, height: 1.2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '${item['title'] ?? ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13.0, height: 1.25, color: Color(0xFF222222)),
                  ),
                  const SizedBox(height: 6.0),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: <Widget>[
                      Flexible(
                        child: Text.rich(
                          TextSpan(
                            style: const TextStyle(color: primary, fontSize: 12.0, fontWeight: FontWeight.w700, fontFamily: 'Arial'),
                            children: <TextSpan>[
                              const TextSpan(text: '¥'),
                              TextSpan(text: price.toStringAsFixed(2), style: const TextStyle(fontSize: 17.0)),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (marketPrice > price) ...<Widget>[
                        const SizedBox(width: 4.0),
                        Flexible(
                          child: Text(
                            '¥${marketPrice.toStringAsFixed(2)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.grey, fontSize: 10.0, decoration: TextDecoration.lineThrough),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (saleNum.isNotEmpty && saleNum != 'null')
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        '已售$saleNum件',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.grey, fontSize: 10.0),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
