/// 首页「乐惠自营」板块
/// * 数据来自 /api/index/categoryGoods: 分类 + 该分类下的自营商品
/// * 版式: 顶部品牌标题 + 每个分类一个区块(分类标题横排 + 下方 3 个等宽商品卡)
/// * 每个分类最多展示 3 个商品, 无数据整体隐藏
library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../api/index.dart';

class SelfSupportSection extends StatefulWidget {
  const SelfSupportSection({super.key});

  @override
  State<SelfSupportSection> createState() => SelfSupportSectionState();
}

class SelfSupportSectionState extends State<SelfSupportSection> {
  static const Color primary = Color(0xFFFF2C55);

  List<Map<String, dynamic>> cats = <Map<String, dynamic>>[];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  /// 供首页下拉刷新调用
  Future<void> reload() async {
    final List<Map<String, dynamic>> list = await IndexApi.categoryGoods();
    if (!mounted) return;
    setState(() {
      cats = list;
      loading = false;
    });
  }

  static num _num(dynamic value) => num.tryParse('${value ?? ''}') ?? 0;

  static List<Map<String, dynamic>> _goodsOf(Map<String, dynamic> cat) {
    final dynamic list = cat['goods_list'];
    if (list is List) {
      return list.whereType<Map>().map((Map e) => Map<String, dynamic>.from(e)).toList();
    }
    return const <Map<String, dynamic>>[];
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const SizedBox.shrink();
    final List<Map<String, dynamic>> rows = cats.where((Map<String, dynamic> c) => _goodsOf(c).isNotEmpty).toList();
    if (rows.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(10.0, 0.0, 10.0, 10.0),
      padding: const EdgeInsets.fromLTRB(12.0, 12.0, 12.0, 4.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildHeader(),
          for (int i = 0; i < rows.length; i++) ...<Widget>[
            if (i > 0) const Divider(height: 1.0, thickness: 0.5, color: Color(0xFFF2F2F2)),
            _buildCategoryBlock(rows[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Image.asset(
              'assets/images/self-support-ico.png',
              width: 24.0,
              height: 24.0,
              fit: BoxFit.contain,
              isAntiAlias: true,
            ),
            const SizedBox(width: 6.0),
            const Text('乐惠自营', style: TextStyle(fontSize: 19.0, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A))),
            const Spacer(),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Get.toNamed('/goods/list'),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text('查看更多', style: TextStyle(fontSize: 12.0, color: Color(0xFF999999))),
                  Icon(Icons.chevron_right, size: 16.0, color: Color(0xFF999999)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 3.0),
        const Text('产地直采 · 品质保障 · 售后无忧', style: TextStyle(fontSize: 11.0, color: Color(0xFFAAA399))),
      ],
    );
  }

  Widget _buildCategoryBlock(Map<String, dynamic> cat) {
    final List<Map<String, dynamic>> goods = _goodsOf(cat).take(3).toList();
    return Padding(
      padding: const EdgeInsets.only(top: 12.0, bottom: 6.0),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          // 一行正好露 3 个商品; 向右滑第 4 个位置是分类跳转卡
          final double itemWidth = (constraints.maxWidth - 16.0) / 3.0;
          final double cardHeight = itemWidth + 76.0;
          return SizedBox(
            height: cardHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: goods.length + 1,
              separatorBuilder: (BuildContext context, int index) => const SizedBox(width: 8.0),
              itemBuilder: (BuildContext context, int index) {
                if (index >= goods.length) {
                  return SizedBox(
                    width: itemWidth,
                    child: _buildCategoryEntryCard(cat, itemWidth),
                  );
                }
                return SizedBox(width: itemWidth, child: _buildGoodsItem(goods[index], itemWidth));
              },
            ),
          );
        },
      ),
    );
  }

  /// 第 4 个位置: 与商品卡同骨架的「分类入口卡」
  /// * 方形浅色图区(圆形箭头) + 分类名 + 分类简介, 避免整块色板与商品卡断层
  Widget _buildCategoryEntryCard(Map<String, dynamic> cat, double width) {
    final String catId = '${cat['category_id'] ?? ''}';
    final String catName = '${cat['category_name'] ?? ''}';
    final String desc = '${cat['description'] ?? ''}';
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Get.toNamed('/goods/list', arguments: <String, dynamic>{
        'categoryId': catId,
        'categoryName': catName,
      }),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // 与商品图同尺寸的浅色图区(品牌红系, 与白色板块更协调)
          Container(
            width: width,
            height: width,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4F6),
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(color: const Color(0xFFFFE3E9), width: 0.5),
            ),
            child: Container(
              width: 36.0,
              height: 36.0,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[Color(0xFFFF6B8A), primary],
                ),
              ),
              child: const Icon(Icons.arrow_forward_rounded, size: 19.0, color: Colors.white),
            ),
          ),
          const SizedBox(height: 6.0),
          // 与商品标题同一高度, 三张卡基线对齐
          SizedBox(
            height: 30.0,
            child: Text(
              catName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.0, height: 1.25, fontWeight: FontWeight.w700, color: Color(0xFF222222)),
            ),
          ),
          const SizedBox(height: 2.0),
          // 与商品价格行同高
          SizedBox(
            height: 19.0,
            child: Row(
              children: <Widget>[
                const Text('查看全部', style: TextStyle(fontSize: 11.0, color: primary, fontWeight: FontWeight.w600)),
                const SizedBox(width: 1.0),
                const Icon(Icons.chevron_right, size: 14.0, color: primary),
              ],
            ),
          ),
          const SizedBox(height: 2.0),
          // 与商品「已售」行同高
          SizedBox(
            height: 13.0,
            child: Text(
              desc,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 9.0, height: 1.4, color: Color(0xFFA8A099)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoodsItem(Map<String, dynamic> item, double width) {
    final String image = '${item['goods_image'] ?? ''}'.split(',').first;
    final num price = _num(item['price']);
    final num marketPrice = _num(item['market_price']);
    final int saleNum = int.tryParse('${item['sale_num'] ?? 0}') ?? 0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Get.toNamed('/goods', arguments: <String, dynamic>{'goodsId': item['goods_id']}),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(8.0),
            child: CachedNetworkImage(
              imageUrl: image,
              width: width,
              height: width,
              fit: BoxFit.cover,
              memCacheWidth: (width * 3).round(),
              placeholder: (BuildContext context, String url) => Container(
                width: width,
                height: width,
                color: const Color(0xFFF5F5F5),
              ),
              errorWidget: (BuildContext context, String url, Object error) => Container(
                width: width,
                height: width,
                color: const Color(0xFFF5F5F5),
                alignment: Alignment.center,
                child: const Icon(Icons.image_outlined, size: 24.0, color: Color(0xFFBBBBBB)),
              ),
            ),
          ),
          const SizedBox(height: 6.0),
          // 固定两行高度: 三张卡的价格行始终对齐
          SizedBox(
            height: 30.0,
            child: Text(
              '${item['goods_name'] ?? ''}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.0, height: 1.25, color: Color(0xFF222222)),
            ),
          ),
          const SizedBox(height: 2.0),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text('¥', style: const TextStyle(color: primary, fontSize: 10.0, fontWeight: FontWeight.w700)),
              Text(price.toStringAsFixed(2), style: const TextStyle(color: primary, fontSize: 16.0, fontWeight: FontWeight.w700)),
              if (marketPrice > price) ...<Widget>[
                const SizedBox(width: 3.0),
                Flexible(
                  child: Text(
                    '¥${marketPrice.toStringAsFixed(2)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.grey, fontSize: 9.0, decoration: TextDecoration.lineThrough),
                  ),
                ),
              ],
            ],
          ),
          if (saleNum > 0)
            Text('已售$saleNum', style: const TextStyle(fontSize: 9.0, height: 1.4, color: Color(0xFFA8A099))),
        ],
      ),
    );
  }
}
