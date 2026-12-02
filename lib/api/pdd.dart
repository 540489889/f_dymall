/// 拼多多商品推荐接口(/pdd/api/goods/*)
/// * 首页 /api/config/init 的 is_pinduoduo == "1" 时, 分类 tab 与商品列表全部改用本接口
/// * recommendType: 渠道列表(channel_type / name / default)
/// * recommend: 渠道商品(list / total), 分页参数是 offset(不是 page)
library;

import 'package:flutter/foundation.dart' show debugPrint;
import '../utils/request.dart';

class PddApi {
  /// 推荐渠道列表: {list: [{channel_type: 5, name: 今日推荐}...], default: 5}
  static Future<Map<String, dynamic>> recommendType() async {
    try {
      final dynamic res = await Request().post('/pdd/api/goods/recommendType');
      if (res is Map) return Map<String, dynamic>.from(res);
      return <String, dynamic>{};
    } catch (e) {
      debugPrint('[pdd] recommendType 失败: $e');
      return <String, dynamic>{};
    }
  }

  /// 渠道商品: {list: [...], total: 736, list_id: ...}
  /// * offset = (page - 1) * limit, 下一页 offset += limit
  /// * limit 服务端钳制到 10-100(小于 10 按 10 处理)
  /// * list_id: 首次不传, 翻页回传上一次响应值提升稳定性
  static Future<Map<String, dynamic>> recommend({
    required int channelType,
    required int offset,
    int limit = 12,
    String? listId,
  }) async {
    try {
      final Map<String, dynamic> data = <String, dynamic>{
        'channel_type': channelType,
        'offset': offset,
        'limit': limit,
      };
      // 文档要求首次不传; 服务端返回空串时后续也不传
      if (listId != null && listId.isNotEmpty) data['list_id'] = listId;
      final dynamic res = await Request().post(
        '/pdd/api/goods/recommend',
        data: data,
      );
      if (res is Map) return Map<String, dynamic>.from(res);
      return <String, dynamic>{};
    } catch (e) {
      debugPrint('[pdd] recommend 失败: $e');
      return <String, dynamic>{};
    }
  }

  /// PDD 商品 -> 首页 CardItem 所需结构(价格取券后价, 划线价取原群价)
  static List<Map<String, dynamic>> toCardList(List<dynamic> list) {
    final List<Map<String, dynamic>> cards = <Map<String, dynamic>>[];
    for (final dynamic item in list) {
      if (item is! Map) continue;
      final num couponPrice = _toNum(item['coupon_price_yuan']);
      final num groupPrice = _toNum(item['min_group_price_yuan']);
      final List<dynamic> tags = item['tags'] is List ? item['tags'] as List : const <dynamic>[];
      final String shop = tags.isEmpty ? '' : '${tags.last}';
      cards.add(<String, dynamic>{
        'id': '${item['goods_id'] ?? ''}',
        'goodsSign': '${item['goods_sign'] ?? ''}',
        'pdd': true,
        'image': '${item['goods_thumbnail_url'] ?? ''}',
        'title': '${item['goods_name'] ?? ''}',
        'price': couponPrice > 0 ? couponPrice : groupPrice,
        'marketPrice': groupPrice,
        'couponMoney': _toNum(item['coupon_discount_yuan']),
        'stock': 0,
        'saleNum': '${item['sales_tip'] ?? ''}',
        'shop': shop,
      });
    }
    return cards;
  }

  /// 商品类目: /pdd/api/goods/cats
  /// * parent_cat_id=0 取一级类目; 传 cat_id 取下一级, 返回空数组表示叶子
  static Future<Map<String, dynamic>> cats({required int parentCatId}) async {
    try {
      final dynamic res = await Request().post(
        '/pdd/api/goods/cats',
        data: <String, dynamic>{'parent_cat_id': parentCatId},
      );
      if (res is Map) return Map<String, dynamic>.from(res);
      return <String, dynamic>{};
    } catch (e) {
      debugPrint('[pdd] cats 失败: $e');
      return <String, dynamic>{};
    }
  }

  /// 商品搜索: /pdd/api/goods/search
  /// * page 从 1 开始, 翻页回传 list_id; 切换关键词/类目时重置
  static Future<Map<String, dynamic>> search({
    String keyword = '',
    int? catId,
    required int page,
    required int pageSize,
    String? listId,
  }) async {
    try {
      final Map<String, dynamic> data = <String, dynamic>{
        'page': page,
        'page_size': pageSize,
      };
      if (keyword.trim().isNotEmpty) data['keyword'] = keyword.trim();
      if (catId != null && catId > 0) data['cat_id'] = catId;
      if (listId != null && listId.isNotEmpty) data['list_id'] = listId;
      final dynamic res = await Request().post('/pdd/api/goods/search', data: data);
      if (res is Map) return Map<String, dynamic>.from(res);
      return <String, dynamic>{};
    } catch (e) {
      debugPrint('[pdd] search 失败: $e');
      return <String, dynamic>{};
    }
  }

  /// 商品详情: /pdd/api/goods/detail
  /// * goods_sign 保持字符串, 禁止转数字; search_id 来自 search 列表, 有则透传
  static Future<Map<String, dynamic>> detail({
    required String goodsSign,
    String? searchId,
  }) async {
    try {
      final Map<String, dynamic> data = <String, dynamic>{'goods_sign': goodsSign};
      if (searchId != null && searchId.isNotEmpty) data['search_id'] = searchId;
      final dynamic res = await Request().post('/pdd/api/goods/detail', data: data);
      if (res is Map) return Map<String, dynamic>.from(res);
      return <String, dynamic>{};
    } catch (e) {
      debugPrint('[pdd] detail 失败: $e');
      rethrow;
    }
  }

  /// 推广链接: /pdd/api/goods/promotionUrl (每次点击实时请求, 不缓存)
  static Future<Map<String, dynamic>> promotionUrl({required String goodsSign}) async {
    try {
      final dynamic res = await Request().post(
        '/pdd/api/goods/promotionUrl',
        data: <String, dynamic>{
          'goods_sign': goodsSign,
          'generate_schema_url': 1,
          'generate_we_app': 1,
        },
      );
      debugPrint('[pdd] promotionUrl 返回: $res');
      if (res is Map) return Map<String, dynamic>.from(res);
      return <String, dynamic>{};
    } catch (e) {
      debugPrint('[pdd] promotionUrl 失败: $e');
      rethrow;
    }
  }

  static num _toNum(dynamic value) => num.tryParse('${value ?? ''}') ?? 0;
}
