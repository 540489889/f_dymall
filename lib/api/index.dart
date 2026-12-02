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

  /// 首页「乐惠自营专区」: 按分类聚合的自营商品
  /// * 返回数组: [{category_id, category_name, description, image, goods_list: [...]}]
  static Future<List<Map<String, dynamic>>> categoryGoods() async {
    try {
      final dynamic res = await Request().get('/api/index/categoryGoods');
      if (res is List) {
        return res.whereType<Map>().map((Map e) => Map<String, dynamic>.from(e)).toList();
      }
      return const <Map<String, dynamic>>[];
    } catch (e) {
      debugPrint('[index] categoryGoods 失败: $e');
      return const <Map<String, dynamic>>[];
    }
  }
}
