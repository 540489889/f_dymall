/// 未成年模式(青少年模式): 服务端开关 + 本地缓存, 全局单例
///
/// * 开关以服务端为准: /api/member/modifyteenager 设置, /api/member/info 下发 is_teenager
/// * [syncFromMember] 在登录/拉取会员信息成功后调用, 把服务端状态同步到本地缓存
/// * [setMode] 调接口切换(未登录不支持); 成功后同步本地缓存
/// * 使用方: 设置页(开启/关闭), 直播/短剧/聊天/充值等拦截点读 [enabled]
library;

import 'package:flutter/foundation.dart' show ValueNotifier, debugPrint;
import 'package:get_storage/get_storage.dart';

import '../api/member.dart';
import '../controller/auth_store.dart';

class TeenMode {
  TeenMode._();
  static final TeenMode to = TeenMode._();

  static const String _kEnabled = '__teen_enabled';

  /// 开关变化通知(设置页/拦截点监听重绘)
  final ValueNotifier<bool> enabledNotifier = ValueNotifier<bool>(false);

  bool get enabled => enabledNotifier.value;

  /// App 启动时调用(main.dart GetStorage.init 之后), 先恢复本地缓存,
  /// 登录态下拉会员信息后再以服务端 is_teenager 校准
  void init() {
    enabledNotifier.value = GetStorage().read<bool>(_kEnabled) ?? false;
  }

  /// 用会员信息里的 is_teenager 同步本地状态(loadMemberInfo 成功后调用)
  /// * 服务端不回该字段(旧后端)时不动本地缓存
  void syncFromMember(Map<String, dynamic> member) {
    final dynamic v = member['is_teenager'];
    if (v == null) return;
    final bool on = '$v' == '1' || '$v'.toLowerCase() == 'true';
    _apply(on);
  }

  /// 切换开关(需登录): 调 /api/member/modifyteenager, 成功后同步本地缓存
  /// * 未登录/接口失败抛异常, 由调用方 toast 提示
  Future<void> setMode(bool on, String password) async {
    if (!AuthStore.to.isLogin) {
      throw Exception('请先登录');
    }
    await MemberApi.modifyTeenager(isTeenager: on ? 1 : 0, password: password);
    _apply(on);
  }

  void _apply(bool on) {
    GetStorage().write(_kEnabled, on);
    enabledNotifier.value = on;
    debugPrint('[TeenMode] 未成年模式(服务端) -> ${on ? '开启' : '关闭'}');
  }
}
