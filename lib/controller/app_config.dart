/// APP 全局配置(启动时拉取 /api/config/init,全 App 共享)
library;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:get/get.dart';
import '../api/config.dart';
import '../utils/app_splash.dart';

class AppConfig extends GetxController {
  static AppConfig get to => Get.find<AppConfig>();

  /// 配置数据(启动拉取成功后写入,初始为空)
  final Rx<Map<String, dynamic>> data = Rx<Map<String, dynamic>>({});

  /// 便捷读取整份配置
  Map<String, dynamic> get config => data.value;

  /// 按 key 读取某项(取不到返回 [fallback])
  dynamic get(String key, [dynamic fallback]) =>
      data.value.containsKey(key) ? data.value[key] : fallback;

  /// 虚拟币名称(积分/金币等)
  /// * 取 /api/config/init 的 point_config.name, 缺失/为空时返回 [fallback]
  String pointName([String fallback = '积分']) {
    final dynamic cfg = data.value['point_config'];
    final String name = cfg is Map ? '${cfg['name'] ?? ''}' : '';
    return name.isNotEmpty ? name : fallback;
  }

  /// 首页「热门短剧」板块显示开关
  /// * /api/config/init 的 is_short_movie == "1" 时显示, 其他(缺失/0/空)不显示
  bool get showHotDrama => '${data.value['is_short_movie'] ?? ''}'.trim() == '1';

  /// 首页「乐惠自营」板块显示开关
  /// * /api/config/init 的 is_self 为 0 / "0" / false / "false" 时隐藏
  /// * 与 is_short_movie 相反: 自营是既有板块, 字段未下发时不能让它凭空消失,
  ///   故默认显示, 只有后台明确关掉才隐藏
  /// * 兼容后端返回字符串("1"/"0")或布尔(true/false)两种写法
  bool get showSelf {
    final dynamic raw = data.value['is_self'];
    if (raw == null) return true;
    final String v = '$raw'.trim().toLowerCase();
    return v != '0' && v != 'false';
  }

  /// 首页商品数据源开关
  /// * /api/config/init 的 is_pinduoduo == "1" 时, 分类 tab 与商品列表走拼多多接口
  ///   (/pdd/api/goods/recommendType + /pdd/api/goods/recommend),
  ///   不再调用 /api/goodscategory/tree 与 /api/index/goodsList
  bool get isPinduoduo => '${data.value['is_pinduoduo'] ?? ''}'.trim() == '1';

  /// 拉取失败后的最大重试次数
  static const int maxRetry = 3;

  bool _fetching = false;
  // 首启拉取中的 Future: reload()/首页可先等它结束, 避免第一轮还没拿到 is_pinduoduo 就走了默认数据源
  Future<void>? _fetchFuture;
  int _retries = 0;

  @override
  void onInit() {
    super.onInit();
    // 进入 App 即拉取配置
    fetch();
  }

  /// 配置为空时补拉一次
  /// * 幂等: 已有配置或正在拉取时直接返回, 多处调用不会重复发请求
  /// * 主要场景见 [fetch] 的重试说明: 首启那次请求失败后再给一次机会
  Future<void> fetchIfEmpty() async {
    if (data.value.isNotEmpty || _fetching) return;
    await fetch();
  }

  /// 强制重新拉取(下拉刷新用): 无论本地是否已有配置都发一次请求
  /// * 成功后整体替换 data(全局开关如 is_short_movie 即时生效)
  /// * 失败静默保留旧配置, 不影响刷新流程
  Future<void> reload() async {
    // 首启 fetch 还没回来: 等它结束, 否则首页会误判 is_pinduoduo=0 去请求旧接口
    if (_fetchFuture != null) {
      await _fetchFuture;
      if (data.value.isNotEmpty) return;
    }
    if (_fetching) return;
    try {
      final Map<String, dynamic> res = await ConfigApi.init();
      if (res.isNotEmpty) {
        data.value = res;
        _retries = 0;
      }
    } catch (e) {
      // 拉取失败保留旧配置(AppConfig 主流程在启动时已做重试兜底)
      debugPrint('[AppConfig] 下拉刷新拉取配置失败: $e');
    }
  }

  /// 拉取 /api/config/init 并写入 data(并发调用复用同一个 Future)
  Future<void> fetch() {
    final Future<void>? pending = _fetchFuture;
    if (pending != null) return pending;
    final Future<void> task = _doFetch();
    _fetchFuture = task;
    return task.whenComplete(() => _fetchFuture = null);
  }

  Future<void> _doFetch() async {
    _fetching = true;
    try {
      final Map<String, dynamic> res = await ConfigApi.init();
      if (res.isNotEmpty) {
        data.value = res;
        _retries = 0;
        return;
      }
      // 首启(iOS 首次安装)时这个请求经常被系统网络授权弹窗打断: 弹窗没点之前请求直接失败,
      // 而它只拉这一次, 失败后本次启动就一直拿不到 diy 底部导航 -> 底部 tab 只剩文字没有图标。
      // 这里退避重试几次, 覆盖"用户点完授权弹窗 / 网络刚连上"这段时间
      // * 用循环而不是递归调 fetch(): 递归会被上面的 _fetching 拦掉(重试一直没生效)
      while (_retries < maxRetry && data.value.isEmpty) {
        _retries += 1;
        await Future<void>.delayed(Duration(seconds: 2 * _retries));
        if (data.value.isNotEmpty) break;
        final Map<String, dynamic> again = await ConfigApi.init();
        if (again.isNotEmpty) {
          data.value = again;
          _retries = 0;
          break;
        }
      }
    } finally {
      _fetching = false;
      // 请求成功 / 重试到放弃都算"配置阶段结束": 启动图还要等这个信号才关闭(见 AppSplash)
      AppSplash.markConfigReady();
    }
  }
}
