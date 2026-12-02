/// 首页「乐惠自营」板块
/// * 数据来自 /api/index/goods: 直接返回自营商品数组(不再有分类信息)
///   商品字段: goods_id / goods_name / goods_image(逗号分隔多图) / price
///             / market_price(多为0) / sale_num / is_free_shipping
/// * 版式: 品牌标题行 + 固定三列商品网格, 最多展示 6 个(2 行), 其余走「查看更多」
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
  static const Color titleColor = Color(0xFF1A1A1A);
  static const Color subColor = Color(0xFFA8A099);
  static const Color imgBg = Color(0xFFF5F5F5);

  /// 每行固定 3 个商品
  static const int cols = 3;

  /// 最多展示 6 个(3 列 × 2 行), 超出的走「查看更多」
  static const int maxGoods = cols * 2;

  List<Map<String, dynamic>> goods = <Map<String, dynamic>>[];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  /// 供首页下拉刷新调用
  Future<void> reload() async {
    final List<Map<String, dynamic>> list = await IndexApi.selfGoods();
    if (!mounted) return;
    setState(() {
      goods = list;
      loading = false;
    });
  }

  static num _num(dynamic value) => num.tryParse('${value ?? ''}') ?? 0;

  @override
  Widget build(BuildContext context) {
    if (loading || goods.isEmpty) return const SizedBox.shrink();
    final List<Map<String, dynamic>> items = goods.take(maxGoods).toList();
    return Container(
      margin: const EdgeInsets.fromLTRB(10.0, 0.0, 10.0, 10.0),
      padding: const EdgeInsets.fromLTRB(12.0, 12.0, 12.0, 8.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildHeader(),
          const SizedBox(height: 12.0),
          // 固定三列: 每行 3 个竖卡, 不足 3 个时右侧留白(保持列宽一致)
          for (int i = 0; i < items.length; i += cols) ...<Widget>[
            if (i > 0) const SizedBox(height: 12.0),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int j = 0; j < cols; j++) ...<Widget>[
                  if (j > 0) const SizedBox(width: 8.0),
                  Expanded(
                    child: i + j < items.length ? _buildTile(items[i + j]) : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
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
            const Text(
              '乐惠自营',
              style: TextStyle(fontSize: 19.0, fontWeight: FontWeight.w900, color: titleColor),
            ),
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
        const SizedBox(height: 4.0),
        const Text('产地直采 · 品质保障 · 售后无忧', style: TextStyle(fontSize: 11.0, color: subColor)),
      ],
    );
  }

  /// 三列网格中的竖卡
  Widget _buildTile(Map<String, dynamic> item) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openGoods(item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(8.0),
            child: AspectRatio(
              aspectRatio: 1.0,
              child: _buildImage(item, memWidth: 330),
            ),
          ),
          const SizedBox(height: 6.0),
          // 商品名固定两行高度: 相邻两卡价格/销量才能水平对齐
          SizedBox(
            height: 30.0,
            child: Text(
              '${item['goods_name'] ?? ''}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, height: 1.25, color: Color(0xFF222222)),
            ),
          ),
          const SizedBox(height: 2.0),
          _buildPriceLine(item, priceSize: 13.5),
          const SizedBox(height: 3.0),
          SizedBox(height: 14.0, child: _buildSaleText(item)),
        ],
      ),
    );
  }

  Widget _buildImage(Map<String, dynamic> item, {required int memWidth}) {
    // goods_image 是多图逗号拼接, 取第一张
    final String url = '${item['goods_image'] ?? ''}'.split(',').first.trim();
    if (url.isEmpty) return const _ImageFallback();
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      memCacheWidth: memWidth,
      placeholder: (BuildContext context, String url) => const ColoredBox(color: imgBg),
      errorWidget: (BuildContext context, String url, Object error) => const _ImageFallback(),
    );
  }

  Widget _buildPriceLine(Map<String, dynamic> item, {required double priceSize}) {
    final num price = _num(item['price']);
    final num marketPrice = _num(item['market_price']);
    return SizedBox(
      height: priceSize + 4.0,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: <Widget>[
          Text(
            '¥',
            style: TextStyle(color: primary, fontSize: priceSize * 0.65, fontWeight: FontWeight.w700, height: 1.0),
          ),
          Text(
            price.toStringAsFixed(2),
            style: TextStyle(color: primary, fontSize: priceSize, fontWeight: FontWeight.w800, height: 1.0),
          ),
          // market_price 大量为 0.00: 只有确实大于售价时才显示划线价
          if (marketPrice > price) ...<Widget>[
            const SizedBox(width: 3.0),
            Flexible(
              child: Text(
                '¥${marketPrice.toStringAsFixed(2)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFBDBDBD),
                  fontSize: 9.0,
                  height: 1.0,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 已售数(为 0 时不占位)
  Widget _buildSaleText(Map<String, dynamic> item) {
    final int saleNum = int.tryParse('${item['sale_num'] ?? 0}') ?? 0;
    if (saleNum <= 0) return const SizedBox.shrink();
    return Text('已售$saleNum', style: const TextStyle(fontSize: 9.0, height: 1.2, color: subColor));
  }

  void _openGoods(Map<String, dynamic> item) {
    Get.toNamed('/goods', arguments: <String, dynamic>{'goodsId': item['goods_id']});
  }
}

/// 图片为空或加载失败时的占位
class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: SelfSupportSectionState.imgBg,
      child: Center(
        child: Icon(Icons.image_outlined, size: 22.0, color: Color(0xFFBBBBBB)),
      ),
    );
  }
}
