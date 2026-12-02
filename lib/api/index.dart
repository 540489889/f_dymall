/// 首页聚合配置接口(/api/index/index)
/// 返回 banner_info(轮播) / nav_info(金刚区) / popup_info(弹窗) / timestamp
library;

import 'package:flutter/foundation.dart' show debugPrint;

import '../utils/request.dart';

class IndexApi {
  /// 首页聚合配置
  /// * 返回 { popup_info, banner_info, nav_info, timestamp }
  static Future<Map<String, dynamic>> index() async {
    final dynamic res = await Request().get('/api/index/index');
    if (res is Map) return Map<String, dynamic>.from(res);
    return const {};
  }

  /// 首页「乐惠自营专区」: 自营商品列表
  /// * 返回数组: [{goods_id, goods_name, goods_image, price, market_price, sale_num, ...}]
  /// * 不再按分类返回, 直接是商品数组
  static Future<List<Map<String, dynamic>>> selfGoods() async {
    try {
      final dynamic res = await Request().get('/api/index/goods');
      if (res is List) {
        return res.whereType<Map>().map((Map e) => Map<String, dynamic>.from(e)).toList();
      }
      return const <Map<String, dynamic>>[];
    } catch (e) {
      debugPrint('[index] goods 失败: $e');
      return const <Map<String, dynamic>>[];
    }
  }
}
