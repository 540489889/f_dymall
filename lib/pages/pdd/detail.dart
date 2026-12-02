/// 拼多多商品详情页(独立路由 /pdd/goods)
/// * 与自营商品详情(/goods)完全隔离: 数据来自 /pdd/api/goods/detail, 购买走 promotionUrl 拉起拼多多
/// * 视觉对齐自营详情页: 沉浸头图 + 红橙渐变价格块 + 浅灰圆角内容区 + 胶囊购买栏
/// * 入参 Get.arguments: {goodsSign: String, searchId?: String, preview?: Map(列表项兜底展示)}
library;

import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart' show DioException;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/pdd.dart';
import '../../components/loading.dart';

class PddGoodsDetailPage extends StatefulWidget {
  const PddGoodsDetailPage({super.key});

  @override
  State<PddGoodsDetailPage> createState() => _PddGoodsDetailPageState();
}

class _PddGoodsDetailPageState extends State<PddGoodsDetailPage> {
  static const Color primary = Color(0xFFFF2C55);

  bool loading = true;
  String error = '';
  Map<String, dynamic> goods = <String, dynamic>{};
  bool buying = false;

  int galleryIndex = 0;
  final PageController _galleryController = PageController();
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> scrollOffset = ValueNotifier<double>(0);
  Timer? _couponTimer;
  int _couponLeft = 0;

  Map<dynamic, dynamic> get args => Get.arguments is Map
      ? Map<dynamic, dynamic>.from(Get.arguments as Map)
      : const <dynamic, dynamic>{};

  String get goodsSign => '${args['goodsSign'] ?? ''}';

  String get searchId => '${args['searchId'] ?? ''}';

  Map<String, dynamic> get preview => args['preview'] is Map
      ? Map<String, dynamic>.from(args['preview'] as Map)
      : <String, dynamic>{};

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() => scrollOffset.value = _scrollController.position.pixels);
    _load();
  }

  @override
  void dispose() {
    _couponTimer?.cancel();
    _galleryController.dispose();
    _scrollController.dispose();
    scrollOffset.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (goodsSign.isEmpty) {
      setState(() {
        loading = false;
        error = '商品参数异常';
      });
      return;
    }
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final Map<String, dynamic> res = await PddApi.detail(
        goodsSign: goodsSign,
        searchId: searchId.isEmpty ? null : searchId,
      );
      if (!mounted) return;
      if (res.isEmpty) {
        setState(() {
          loading = false;
          error = '商品不存在或已下架';
        });
        return;
      }
      setState(() {
        goods = res;
        loading = false;
      });
      _startCouponCountdown();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = '详情加载失败，请重试';
      });
    }
  }

  void _startCouponCountdown() {
    _couponTimer?.cancel();
    if ('${goods['has_coupon'] ?? ''}' != '1') return;
    final int end = int.tryParse('${goods['coupon_end_time'] ?? 0}') ?? 0;
    if (end <= 0) return;
    _couponLeft = end - DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (_couponLeft <= 0) return;
    _couponTimer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _couponLeft -= 1);
      if (_couponLeft <= 0) timer.cancel();
    });
  }

  List<String> get images {
    final List<String> list = <String>[];
    final dynamic gallery = goods['goods_gallery_urls'];
    if (gallery is List) {
      for (final dynamic url in gallery) {
        final String value = '$url';
        if (value.isNotEmpty && value != 'null') list.add(value);
      }
    }
    for (final String key in <String>['goods_image_url', 'goods_thumbnail_url']) {
      final String value = '${goods[key] ?? ''}';
      if (value.isNotEmpty && !list.contains(value)) list.add(value);
    }
    if (list.isEmpty) {
      final String value = '${preview['image'] ?? ''}';
      if (value.isNotEmpty) list.add(value);
    }
    return list;
  }

  /// 详情区图片: 轮播图 + material_list 中的详情长图, 没有时用主图/列表图兜底
  List<String> get detailImages {
    final List<String> list = <String>[];
    void addAll(dynamic urls) {
      if (urls is! List) return;
      for (final dynamic url in urls) {
        final String value = '$url';
        if (value.isNotEmpty && value != 'null' && !list.contains(value)) list.add(value);
      }
    }
    addAll(goods['goods_gallery_urls']);
    final dynamic materials = goods['material_list'];
    if (materials is List) {
      for (final dynamic material in materials) {
        if (material is Map) addAll(material['image_list']);
      }
    }
    if (list.isEmpty) {
      for (final String key in <String>['goods_image_url', 'goods_thumbnail_url']) {
        final String value = '${goods[key] ?? ''}';
        if (value.isNotEmpty && !list.contains(value)) list.add(value);
      }
    }
    if (list.isEmpty) {
      final String value = '${preview['image'] ?? ''}';
      if (value.isNotEmpty) list.add(value);
    }
    return list;
  }

  static num _num(dynamic value) => num.tryParse('${value ?? ''}') ?? 0;

  num get couponPrice {
    final num value = _num(goods['coupon_price_yuan']);
    return value > 0 ? value : _num(preview['price']);
  }

  num get groupPrice {
    final num value = _num(goods['min_group_price_yuan']);
    return value > 0 ? value : _num(preview['marketPrice']);
  }

  num get couponMoney {
    final num value = _num(goods['coupon_discount_yuan']);
    return value > 0 ? value : _num(preview['couponMoney']);
  }

  num get couponMinTake => _num(goods['coupon_min_take_yuan']);

  String get merchantTypeName {
    const Map<int, String> names = <int, String>{
      1: '个人店', 2: '企业店', 3: '旗舰店', 4: '专卖店', 5: '专营店', 6: '普通店',
    };
    return names[int.tryParse('${goods['merchant_type'] ?? 0}')] ?? '';
  }

  String get title {
    final String value = '${goods['goods_name'] ?? ''}';
    return value.isNotEmpty ? value : '${preview['title'] ?? ''}';
  }

  String get salesTip {
    final String value = '${goods['sales_tip'] ?? ''}';
    return value.isNotEmpty ? value : '${preview['saleNum'] ?? ''}';
  }

  String get _couponLeftText {
    if (_couponLeft <= 0) return '已过期';
    final int days = _couponLeft ~/ 86400;
    final int hours = (_couponLeft % 86400) ~/ 3600;
    final int minutes = (_couponLeft % 3600) ~/ 60;
    final int seconds = _couponLeft % 60;
    final String hm = '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    return days > 0 ? '剩$days天 $hm' : '剩 $hm';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: loading
                ? const Center(child: Loading(title: '加载中...'))
                : error.isNotEmpty
                    ? _buildError()
                    : _buildContent(),
          ),
          // 沉浸式头图上的自绘顶栏(与自营详情页一致)
          if (!loading && error.isEmpty) _buildTopBar(),
        ],
      ),
      bottomNavigationBar: (loading || error.isNotEmpty) ? null : _buildBottomBar(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.sentiment_dissatisfied_outlined, size: 48.0, color: Colors.grey.shade400),
          const SizedBox(height: 12.0),
          Text(error, style: const TextStyle(fontSize: 14.0, color: Colors.grey)),
          const SizedBox(height: 16.0),
          OutlinedButton(
            onPressed: () {
              if (error == '商品参数异常') {
                Get.back();
                return;
              }
              _load();
            },
            child: Text(error == '商品参数异常' ? '返回' : '重新加载', style: const TextStyle(color: primary)),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return CustomScrollView(
      controller: _scrollController,
      slivers: <Widget>[
        _buildSliverAppBar(),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildPriceBlock(),
              Container(
                decoration: const BoxDecoration(
                  color: Color(0xFFFAFAFA),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(15.0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildTitle(),
                    _buildPromoCard(),
                    _buildInfoCard(),
                    _buildDetailCard(),
                    const SizedBox(height: 24.0),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSliverAppBar() {
    return ValueListenableBuilder<double>(
      valueListenable: scrollOffset,
      builder: (BuildContext context, double offset, Widget? child) {
        final double t = (offset / 120.0).clamp(0.0, 1.0);
        return SliverAppBar(
          pinned: true,
          backgroundColor: Color.lerp(Colors.transparent, Colors.white, t),
          elevation: 0,
          scrolledUnderElevation: 0,
          expandedHeight: 340.0,
          automaticallyImplyLeading: false,
          flexibleSpace: FlexibleSpaceBar(background: _buildGallery()),
        );
      },
    );
  }

  Widget _buildTopBar() {
    final double statusBar = MediaQuery.paddingOf(context).top;
    return ValueListenableBuilder<double>(
      valueListenable: scrollOffset,
      builder: (BuildContext context, double offset, Widget? child) {
        final double t = (offset / 120.0).clamp(0.0, 1.0);
        final Color iconColor = Color.lerp(Colors.white, const Color(0xFF333333), t)!;
        return Positioned(
          top: statusBar + (kToolbarHeight - 34.0) / 2.0,
          left: 10.0,
          right: 10.0,
          child: Row(
            children: <Widget>[
              _buildTopIcon(Icons.close, () => Get.back(), t, iconColor),
              const SizedBox(width: 12.0),
              // 头图滚动到顶栏变白时渐显商品标题, 与自营详情页顶栏行为一致
              Expanded(
                child: Opacity(
                  opacity: t,
                  child: Center(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16.0, fontWeight: FontWeight.w600, color: Color(0xFF333333)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopIcon(IconData icon, VoidCallback onTap, double t, Color iconColor) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 34.0,
        height: 34.0,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Color.lerp(const Color(0x99000000), Colors.transparent, t),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 20.0, color: iconColor),
      ),
    );
  }

  Widget _buildGallery() {
    final List<String> list = images;
    return Stack(
      alignment: Alignment.bottomRight,
      children: <Widget>[
        PageView.builder(
          controller: _galleryController,
          itemCount: list.length,
          onPageChanged: (int index) => setState(() => galleryIndex = index),
          itemBuilder: (BuildContext context, int index) => CachedNetworkImage(
            imageUrl: list[index],
            fit: BoxFit.cover,
            memCacheWidth: 1080,
            fadeInDuration: Duration.zero,
            placeholder: (BuildContext context, String url) => Container(color: Colors.grey.shade200),
            errorWidget: (BuildContext context, String url, Object error) => Container(
              color: Colors.grey.shade200,
              alignment: Alignment.center,
              child: const Icon(Icons.image_outlined, size: 40.0, color: Colors.grey),
            ),
          ),
        ),
        if (list.length > 1)
          Container(
            margin: const EdgeInsets.only(right: 12.0, bottom: 10.0),
            padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 3.0),
            decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(10.0)),
            child: Text('${galleryIndex + 1}/${list.length}', style: const TextStyle(color: Colors.white, fontSize: 12.0)),
          ),
      ],
    );
  }

  Widget _buildPriceBlock() {
    final bool hasCoupon = '${goods['has_coupon'] ?? ''}' == '1';
    return Container(
      padding: const EdgeInsets.fromLTRB(15.0, 10.0, 15.0, 20.0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFFF2C55), Color(0xFFFF9C55)],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFFFF2C55).withValues(alpha: 0.25),
            blurRadius: 8.0,
            offset: const Offset(0.0, 2.0),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            spacing: 8.0,
            children: <Widget>[
              if (hasCoupon && couponMoney > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4.0)),
                  child: Text('券¥${couponMoney.toStringAsFixed(2)}', style: const TextStyle(color: primary, fontSize: 12.0, fontWeight: FontWeight.w700)),
                ),
              if (hasCoupon && _couponLeft > 0)
                Text('距券失效 $_couponLeftText', style: const TextStyle(color: Colors.white, fontSize: 12.0)),
            ],
          ),
          const SizedBox(height: 5.0),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: 6.0,
            children: <Widget>[
              Text('¥${couponPrice.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 22.0, fontWeight: FontWeight.w700)),
              if (groupPrice > couponPrice)
                Text('¥${groupPrice.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white70, fontSize: 13.0, decoration: TextDecoration.lineThrough)),
            ],
          ),
          if (salesTip.isNotEmpty && salesTip != 'null')
            Padding(
              padding: const EdgeInsets.only(top: 5.0),
              child: Text(salesTip, style: const TextStyle(color: Colors.white70, fontSize: 11.0)),
            ),
        ],
      ),
    );
  }

  Widget _buildTitle() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10.0),
      child: Text.rich(
        TextSpan(
          children: <TextSpan>[
            const TextSpan(
              text: ' 拼多多 ',
              style: TextStyle(fontSize: 12.0, backgroundColor: primary, color: Colors.white),
            ),
            TextSpan(text: ' $title', style: const TextStyle(fontSize: 15.0, fontWeight: FontWeight.w700, color: Color(0xFF222222))),
          ],
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildPromoCard() {
    final bool hasCoupon = '${goods['has_coupon'] ?? ''}' == '1';
    final int couponRemain = int.tryParse('${goods['coupon_remain_quantity'] ?? 0}') ?? 0;
    String couponText = hasCoupon
        ? '券¥${couponMoney.toStringAsFixed(2)}${couponMinTake > 0 ? '（满${couponMinTake.toStringAsFixed(2)}可用）' : '（无门槛）'}'
        : '当前商品无优惠券';
    if (hasCoupon && couponRemain > 0) couponText += '，剩${couponRemain.toString()}张';

    final dynamic unified = goods['unified_tags'];
    final List<String> serviceTags = <String>[];
    if (unified is List) {
      for (final dynamic tag in unified) {
        final String value = '$tag';
        if (value.isNotEmpty && value != 'null') serviceTags.add(value);
      }
    }
    final List<String> ratingParts = <String>[];
    for (final MapEntry<String, String> item in const <String, String>{
      'desc_txt': '描述',
      'serv_txt': '服务',
      'lgst_txt': '物流',
    }.entries) {
      final String value = '${goods[item.key] ?? ''}';
      if (value.isNotEmpty && value != 'null') ratingParts.add('${item.value}$value');
    }

    return Container(
      margin: const EdgeInsets.only(top: 10.0),
      padding: const EdgeInsets.all(10.0),
      color: Colors.white,
      child: Column(
        children: <Widget>[
          _buildPromoRow('优惠', couponText),
          if (serviceTags.isNotEmpty) _buildPromoRow('保障', serviceTags.join(' · ')),
          if (ratingParts.isNotEmpty) _buildPromoRow('评分', ratingParts.join(' · ')),
        ],
      ),
    );
  }

  Widget _buildPromoRow(String tag, String content) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9.0),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
            decoration: BoxDecoration(color: primary, borderRadius: BorderRadius.circular(4.0)),
            child: Text(tag, style: const TextStyle(color: Colors.white, fontSize: 11.0)),
          ),
          const SizedBox(width: 8.0),
          Expanded(child: Text(content, style: const TextStyle(fontSize: 13.0, color: Color(0xFF333333)))),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    final String desc = '${goods['goods_desc'] ?? ''}';
    String mallName = '${goods['mall_name'] ?? ''}';
    if (mallName.isNotEmpty && mallName != 'null' && merchantTypeName.isNotEmpty) {
      mallName = '$mallName · $merchantTypeName';
    }
    final String mallImg = '${goods['mall_img_url'] ?? ''}';
    final int normalPriceFen = int.tryParse('${goods['min_normal_price'] ?? 0}') ?? 0;
    return Container(
      margin: const EdgeInsets.only(top: 10.0),
      padding: const EdgeInsets.all(10.0),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text('商品信息', style: TextStyle(fontSize: 14.0, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8.0),
          if (mallName.isNotEmpty && mallName != 'null')
            Padding(
              padding: const EdgeInsets.only(bottom: 6.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const SizedBox(width: 45.0, child: Text('店铺', style: TextStyle(fontSize: 12.0, color: Colors.grey))),
                  if (mallImg.isNotEmpty && mallImg != 'null')
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4.0),
                      child: CachedNetworkImage(
                        imageUrl: mallImg,
                        width: 18.0,
                        height: 18.0,
                        fit: BoxFit.cover,
                        memCacheWidth: 72,
                        errorWidget: (BuildContext context, String url, Object error) =>
                            const SizedBox(width: 18.0, height: 18.0),
                      ),
                    ),
                  if (mallImg.isNotEmpty && mallImg != 'null') const SizedBox(width: 6.0),
                  Expanded(child: Text(mallName, style: const TextStyle(fontSize: 12.0, color: Color(0xFF333333)))),
                ],
              ),
            ),
          _infoRow('品牌', '${goods['brand_name'] ?? ''}'),
          _infoRow('类目', '${goods['category_name'] ?? ''}'),
          if (normalPriceFen > 0)
            _infoRow('日常价', '¥${(normalPriceFen / 100).toStringAsFixed(2)}'),
          _infoRow('编号', '${goods['goods_id'] ?? goodsSign}'),
          if (desc.isNotEmpty && desc != 'null')
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Text(desc, style: const TextStyle(fontSize: 12.0, color: Colors.grey, height: 1.4)),
            ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    if (value.isEmpty || value == 'null') return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(width: 45.0, child: Text(label, style: const TextStyle(fontSize: 12.0, color: Colors.grey))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 12.0, color: Color(0xFF333333)))),
        ],
      ),
    );
  }

  Widget _buildDetailCard() {
    final String desc = '${goods['goods_desc'] ?? ''}';
    final List<String> pics = detailImages;
    return Container(
      margin: const EdgeInsets.only(top: 10.0),
      padding: const EdgeInsets.all(10.0),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text('商品详情', style: TextStyle(fontSize: 14.0, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10.0),
          if (desc.isNotEmpty && desc != 'null')
            Padding(
              padding: const EdgeInsets.only(bottom: 10.0),
              child: Text(desc, style: const TextStyle(fontSize: 13.0, height: 1.5, color: Color(0xFF444444))),
            ),
          if (pics.isEmpty)
            const Text('暂无更多详情', style: TextStyle(fontSize: 13.0, color: Colors.grey)),
          for (final String url in pics)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6.0),
                child: CachedNetworkImage(
                  imageUrl: url,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  memCacheWidth: 1080,
                  fadeInDuration: Duration.zero,
                  placeholder: (BuildContext context, String url) => Container(
                    height: 160.0,
                    color: const Color(0xFFEEEEEE),
                  ),
                  errorWidget: (BuildContext context, String url, Object error) => const SizedBox.shrink(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    final double bottomInset = MediaQuery.of(context).padding.bottom;
    return Container(
      color: Colors.white,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        height: 54.0,
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            // 左侧两个等宽图标格, 右侧购买按钮撑满剩余宽度, 避免零散
            SizedBox(
              width: 52.0,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Get.offAllNamed('/'),
                child: _buildBarIcon('assets/images/c1.png', '首页'),
              ),
            ),
            SizedBox(
              width: 52.0,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Get.toNamed('/chat'),
                child: _buildBarIcon('assets/images/c2.png', '客服'),
              ),
            ),
            const SizedBox(width: 6.0),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: buying ? null : _buyNow,
                child: Container(
                  height: 40.0,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: buying ? Colors.grey.shade400 : primary,
                    borderRadius: BorderRadius.circular(20.0),
                  ),
                  child: Text(
                    buying ? '处理中...' : '立即购买',
                    style: const TextStyle(color: Colors.white, fontSize: 15.0, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarIcon(String asset, String label) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Image.asset(
          asset,
          width: 22.0,
          height: 22.0,
          fit: BoxFit.contain,
          isAntiAlias: true,
          errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
              const SizedBox(width: 22.0, height: 22.0),
        ),
        Text(label, style: const TextStyle(fontSize: 12.0)),
      ],
    );
  }

  /// 立即购买: 实时转链 -> 优先拉起拼多多 APP, 失败回退 H5 落地页
  Future<void> _buyNow() async {
    if (buying) return;
    setState(() => buying = true);
    try {
      final Map<String, dynamic> res = await PddApi.promotionUrl(goodsSign: goodsSign);
      final List<dynamic> list = res['list'] is List ? res['list'] as List : const <dynamic>[];
      if (list.isEmpty || list.first is! Map) {
        Get.snackbar('提示', '转链失败，请稍后重试', snackPosition: SnackPosition.BOTTOM);
        return;
      }
      final Map<dynamic, dynamic> link = list.first as Map;
      final String schema = '${link['schema_url'] ?? ''}';
      final String mobile = '${link['mobile_url'] ?? link['url'] ?? ''}';
      bool opened = false;
      if (schema.isNotEmpty) {
        final Uri? uri = Uri.tryParse(schema);
        if (uri != null) {
          try {
            if (await canLaunchUrl(uri)) opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
          } catch (_) {}
        }
      }
      if (!opened && mobile.isNotEmpty) {
        final Uri? uri = Uri.tryParse(mobile);
        if (uri != null) {
          try {
            opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
          } catch (_) {}
        }
      }
      if (!opened) Get.snackbar('提示', '无法打开拼多多，请稍后重试', snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      debugPrint('[pdd] promotionUrl 异常: $e');
      final String message = e is DioException ? '${e.message}' : '转链失败，请稍后重试';
      // 服务端现在对转链接口做了登录校验: 未登录直接去登录页
      if (message.contains('尚未登录')) {
        Get.toNamed('/login');
      } else {
        Get.snackbar('提示', message, snackPosition: SnackPosition.BOTTOM);
      }
    } finally {
      if (mounted) setState(() => buying = false);
    }
  }
}
