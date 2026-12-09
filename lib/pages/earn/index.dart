/// 赚钱页(推广中心): 收益概览 + 签到 + 立即提现 + 热门任务
/// * 界面参考用户提供的 UI 图
/// * 回到赚钱页(tab / 前后台 / 站内返回)统一刷新本页接口
/// * 任务进度以服务端 progress_num / limit_num 为准,不再本地累计
library;

import 'dart:async';
import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shirne_dialog/shirne_dialog.dart';
import '../../api/member.dart';
import '../../api/member_account.dart';
import '../../api/member_point.dart';
import '../../api/member_signin.dart';
import '../../api/member_task.dart';
import '../../components/task_countdown.dart';
import '../../config/index.dart';
import '../../controller/earn_preload.dart';
import '../../controller/main_tab.dart';
import '../../controller/app_config.dart';
import '../../utils/app_splash.dart';
import '../../api/member_withdraw.dart';
import '../../controller/auth_store.dart';
import '../../utils/ads.dart';
import '../../utils/ads_config.dart';

/// 底部导航切到赚钱 tab 的刷新信号(含重复点当前 tab)
/// * 赚钱页被 KeepAliveWrapper 保活, 不主动刷新的话任务列表一直停在首次进 tab 时的数据
final ValueNotifier<int> earnTabRefreshTick = ValueNotifier<int>(0);

class EarnPage extends StatefulWidget {
  const EarnPage({super.key, this.fromPush = false});

  /// 是否从推送/外部入口(通知点击「任务中心」)进来
  /// * 只有这种来源才显示右下角"回到首页"入口: 底部"赚钱"tab 进来时本来就在站内,
  ///   再给一个回首页按钮既多余又和 tab 栏语义冲突(与直播列表页 fromHome 同思路)
  final bool fromPush;

  @override
  State<EarnPage> createState() => _EarnPageState();
}

class _EarnPageState extends State<EarnPage> with WidgetsBindingObserver {
  // 主色
  static const Color primary = Color(0xFFFF5C33);
  static const Color coinGold = Color(0xFFFFE08A);

  // 收益数据(接口):
  // * 可提现 = 「我的余额」的现金余额(/api/memberaccount/info 的 balance_money)
  // * 金币位 = 会员积分(/api/memberaccount/point 的 point)
  double balanceMoney = 0.0;
  int point = 0;
  // 广告播放中: 防止连点重复拉广告
  bool adPlaying = false;
  // 上一次应用生命周期(页面在前台创建,初值 resumed): 只在「非前台 -> 前台」时刷新
  AppLifecycleState? lastLifecycleState = AppLifecycleState.resumed;

  // 签到: 走「每日签到」同一套规则(/api/membersignin/*), 不再用写死的演示奖励
  int signState = 0; // 签到开关(1 开启)
  int hasSign = 0; // 今日是否已签到
  int signDaysSeries = 0; // 连续签到天数
  int cycle = 0; // 周期天数
  List<Map<String, dynamic>> signRule = <Map<String, dynamic>>[]; // [{ day, point, growth }]
  bool signSubmitting = false;

  // 默认提现账户的收款授权(/api/memberbankaccount/defaultinfo)
  bool withdrawLoaded = false; // 是否已拉到账户信息
  bool withdrawAccountBound = false; // 是否已绑定提现账户
  bool withdrawIsWechat = false; // 默认账户是否微信
  bool withdrawAuthed = false; // 是否已微信免确认收款授权(auth_status != '0')

  /// 授权是否 OK: 已绑定账户,且微信账户已完成收款授权(与提现账户页 auth_status 同口径)
  bool get withdrawAuthOk => withdrawAccountBound && (!withdrawIsWechat || withdrawAuthed);

  /// 授权状态文案
  String get withdrawAuthText {
    if (!withdrawAccountBound) return '未绑定提现账户，绑定后才能提现';
    if (withdrawIsWechat && !withdrawAuthed) return '提现账户未微信免确认收款授权';
    return '提现账户已收款授权，提现免确认';
  }

  // 立即提现
  final double todayWithdraw = 0.30;

  // 热门任务(接口: /membertask/api/task/lists, 字段由 loadTasks 映射)
  List<Map<String, dynamic>> tasks = <Map<String, dynamic>>[];

  @override
  void initState() {
    super.initState();
    if (kDebugMode) debugPrint('[赚钱] EarnPage.initState fromPush=${widget.fromPush}');
    // 从推送/外部入口冷启进来的场景: 首屏就是赚钱页, 首页不会自己 dismiss 启动图,
    // 否则启动图会卡到 6s 兜底才消失(看起来像"没跳转/停在首页")。这里主动标记首屏就绪
    AppSplash.dismiss();
    WidgetsBinding.instance.addObserver(this);
    // 先同步填充启动预拉的缓存(进页面首帧即为真实内容, 不闪现)
    if (EarnPreload.signinLoaded) {
      signState = EarnPreload.signState;
      hasSign = EarnPreload.hasSign;
      signDaysSeries = EarnPreload.signDaysSeries;
      cycle = EarnPreload.cycle;
      signRule = EarnPreload.signRule;
    }
    if (EarnPreload.tasksLoaded) {
      tasks = EarnPreload.tasks;
    }
    // 每次进赚钱页都刷新当前页接口(缓存只用于首帧占位)
    unawaited(refreshAll());
    earnTabRefreshTick.addListener(_onTabRefreshTick);
    signinRefreshTick.addListener(_onSigninRefreshTick);
  }

  /// 任务中心列表(/membertask/api/task/lists)
  /// * 映射统一走 MemberTaskApi.toUiTask: limit_num/progress_num 决定进度与完成态
  /// * type 1 是激励视频(看视频领乐豆), 走激励视频广告; 其余走插屏
  Future<void> loadTasks() async {
    try {
      final List<Map<String, dynamic>> list = await MemberTaskApi.lists();
      if (!mounted) return;
      setState(() {
        tasks = list.map(MemberTaskApi.toUiTask).toList();
        // 写回启动预拉缓存(保持新鲜, 下次进页面直接读)
        EarnPreload.tasks = tasks;
        EarnPreload.tasksLoaded = true;
      });
      if (kDebugMode) {
        debugPrint('[赚钱]任务列表(/membertask/api/task/lists): ${tasks.length} 条 ${jsonEncode(list)}');
      }
    } catch (e) {
      if (kDebugMode) debugPrint('[赚钱]任务列表加载失败: $e');
    }
  }

  /// 刷新赚钱页全部接口(任务列表 / 签到 / 余额积分 / 提现账户授权)
  /// * 进页面、切 tab、前后台、站内返回都走这里,保证 progress_num 与积分始终是最新值
  Future<void> refreshAll() async {
    if (!mounted) return;
    await Future.wait<dynamic>(<Future<dynamic>>[
      loadTasks(),
      loadSignin(),
      load(),
      // iOS 上架版不请求提现账户接口(Config.walletVisible=false),
      // 同时让 MemberWithdrawApi 失去引用被 tree-shake 掉。
      if (Config.walletVisible) loadWithdrawAccount(),
    ]);
  }

  /// 切到赚钱 tab(含重复点当前 tab)
  /// * 从短剧 tab 等浏览任务页回来时结束全局倒计时,并刷新任务进度
  void _onTabRefreshTick() {
    TaskBrowseTimer.instance.stop();
    unawaited(refreshAll());
  }

  /// 从赚钱页跳出去(提现 / 登录 / 任务页等)再返回: 同样刷新当前页接口
  Future<void> pushAndRefresh(String route, {dynamic arguments}) async {
    await Get.toNamed<dynamic>(route, arguments: arguments);
    if (mounted) await refreshAll();
  }

  /// 应用从后台回到前台(含看完激励视频 / 广告页返回)
  /// * 只在「非前台 -> 前台」时刷新,首帧那次由 initState 的 refreshAll 负责
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final AppLifecycleState? previous = lastLifecycleState;
    lastLifecycleState = state;
    if (previous != null && previous != AppLifecycleState.resumed && state == AppLifecycleState.resumed) {
      // 广告页关闭回前台: 强制解锁按钮。
      // 双保险: 即使 showRewardVideo 的事件/生命周期信号都丢了还挂着,
      // 也不能让 `if (adPlaying) return` 把任务按钮锁死。
      if (adPlaying && mounted) setState(() => adPlaying = false);
      unawaited(refreshAll());
    }
  }

  /// 在「每日签到」页(或其他入口)完成签到后触发: 刷新赚钱页自己的签到板块 + 余额积分
  void _onSigninRefreshTick() {
    if (!mounted) return;
    unawaited(loadSignin());
    unawaited(load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    earnTabRefreshTick.removeListener(_onTabRefreshTick);
    signinRefreshTick.removeListener(_onSigninRefreshTick);
    super.dispose();
  }

  /// 现金余额 + 积分(并发拉取;失败静默,顶部保持 0,不影响其它板块)
  Future<void> load() async {
    try {
      final List<dynamic> res = await Future.wait<dynamic>(<Future<dynamic>>[
        MemberAccountApi.info(),
        MemberPointApi.point(),
      ]);
      if (!mounted) return;
      final Map<String, dynamic> account =
          res[0] is Map ? (res[0] as Map).cast<String, dynamic>() : <String, dynamic>{};
      final Map<String, dynamic> pointInfo =
          res[1] is Map ? (res[1] as Map).cast<String, dynamic>() : <String, dynamic>{};
      setState(() {
        balanceMoney = double.tryParse('${account['balance_money'] ?? 0}') ?? 0;
        point = int.tryParse('${pointInfo['point'] ?? 0}') ?? 0;
      });
    } catch (_) {
      // 静默: 未登录/接口异常时保持 0
    }
  }

  /// 每日默认积分(规则里 day == 1 那条)
  int get signDefaultPoint {
    for (final Map<String, dynamic> item in signRule) {
      if ('${item['day']}' == '1') return int.tryParse('${item['point'] ?? 0}') ?? 0;
    }
    return signRule.isEmpty ? 0 : (int.tryParse('${signRule.first['point'] ?? 0}') ?? 0);
  }

  /// 今日/明日可领积分(每日奖励 + 命中连签额外奖励)
  int get signPointTomorrow {
    final int next = signDaysSeries + 1;
    int point = signDefaultPoint;
    for (final Map<String, dynamic> item in signRule) {
      if ('${item['day']}' == '$next') point += int.tryParse('${item['point'] ?? 0}') ?? 0;
    }
    return point;
  }

  /// 展示的天数窗口(与「每日签到」页 showSignDays 同逻辑: 最多 7 天,末位为周期大奖)
  List<Map<String, dynamic>> get signDays {
    int defaultPoint = 0;
    final Map<int, int> reward = <int, int>{};
    final List<int> rewardRuleDay = <int>[];
    for (final Map<String, dynamic> item in signRule) {
      final int day = int.tryParse('${item['day'] ?? 0}') ?? 0;
      final int point = int.tryParse('${item['point'] ?? 0}') ?? 0;
      if (day == 1) {
        defaultPoint = point;
      } else {
        rewardRuleDay.add(day);
        reward[day] = point;
      }
    }
    final int totalDay = cycle;
    int startDay = 1;
    int endDay = 7;
    if (signDaysSeries > 5) startDay = signDaysSeries - 5;
    if (totalDay >= signDaysSeries + 1) endDay = signDaysSeries + 1;
    if (signDaysSeries <= 5) endDay = 8 - startDay;
    if ((endDay - startDay) < 7 && totalDay >= startDay + 6) endDay = startDay + 6;
    if (totalDay == signDaysSeries && signDaysSeries > 0) {
      startDay = signDaysSeries - 6;
      endDay = signDaysSeries;
    }
    final List<Map<String, dynamic>> days = <Map<String, dynamic>>[];
    for (int i = 1; i <= totalDay; i++) {
      if (i >= startDay && i <= endDay) {
        days.add(<String, dynamic>{'day': i, 'is_last': 0, 'point': defaultPoint});
      }
    }
    if (days.isNotEmpty) days.last['is_last'] = 1;
    for (final Map<String, dynamic> item in days) {
      final int day = item['day'] as int;
      // 连签额外奖励 = 额外奖励 + 每日默认奖励
      if (rewardRuleDay.contains(day)) item['point'] = (reward[day] ?? 0) + defaultPoint;
    }
    return days;
  }

  /// 签到信息(开关 + 是否已签 + 周期奖励);商家未开启签到时整块不展示
  Future<void> loadSignin() async {
    try {
      final int state = await MemberSigninApi.status();
      if (!mounted || state != 1) return;
      // 逐个兜底,不能用裸的 Future.wait:
      // /api/member/info 需要登录,游客进页面时它一定会失败,一个失败会让整块签到卡都不显示
      // (游客看到的就是"没有签到板块"); 连续天数拿不到就按 0 处理,规则照常展示
      final List<dynamic> res = await Future.wait<dynamic>(<Future<dynamic>>[
        MemberApi.info().catchError((_) => null),
        MemberSigninApi.isSign().catchError((_) => 0),
        MemberSigninApi.award().catchError((_) => <String, dynamic>{}),
      ]);
      if (!mounted) return;
      final dynamic info = res[0];
      final Map<String, dynamic> award =
          res[2] is Map ? (res[2] as Map).cast<String, dynamic>() : <String, dynamic>{};
      final dynamic reward = award['reward'];
      setState(() {
        signState = state;
        if (info is Map) signDaysSeries = int.tryParse('${info['sign_days_series'] ?? 0}') ?? 0;
        hasSign = int.tryParse('${res[1]}') ?? 0;
        cycle = int.tryParse('${award['cycle'] ?? 0}') ?? 0;
        signRule = reward is List
            ? reward.whereType<Map>().map((Map e) => e.cast<String, dynamic>()).toList()
            : <Map<String, dynamic>>[];
        // 写回启动预拉缓存(保持新鲜, 下次进页面直接读)
        EarnPreload.signState = signState;
        EarnPreload.hasSign = hasSign;
        EarnPreload.signDaysSeries = signDaysSeries;
        EarnPreload.cycle = cycle;
        EarnPreload.signRule = signRule;
        EarnPreload.signinLoaded = true;
      });
      if (kDebugMode) {
        debugPrint('[earn]签到: state=$state cycle=$cycle 规则${signRule.length}条 连签=$signDaysSeries 今日已签=$hasSign 有会员信息=${info is Map}');
      }
    } catch (_) {
      // 静默: 接口异常时不展示签到卡
    }
  }

  /// 默认提现账户 + 收款授权状态(/api/memberbankaccount/defaultinfo)
  /// * auth_status == '0' 为未授权(与提现账户页同口径),其它值视为已授权
  Future<void> loadWithdrawAccount() async {
    try {
      final Map<String, dynamic> info = await MemberWithdrawApi.accountDefaultInfo();
      if (!mounted) return;
      final int id = int.tryParse('${info['id'] ?? 0}') ?? 0;
      setState(() {
        withdrawLoaded = true;
        withdrawAccountBound = id > 0;
        withdrawIsWechat = '${info['withdraw_type'] ?? ''}' == 'wechatpay';
        withdrawAuthed = '${info['auth_status'] ?? ''}' != '0';
      });
    } catch (_) {
      // 静默: 未登录/接口异常时保持原说明文案
    }
  }

  /// 执行签到(/api/membersignin/signin)
  Future<void> _signin() async {
    if (signState != 1 || hasSign == 1 || signSubmitting) return;
    // 游客: 签到接口要求登录, 点了只会报错; 先去登录, 回来再刷一次签到状态
    if (!AuthStore.to.isLogin) {
      await pushAndRefresh('/login');
      return;
    }
    setState(() => signSubmitting = true);
    try {
      final Map<String, dynamic> tip = await MemberSigninApi.signin();
      if (!mounted) return;
      final int point = int.tryParse('${tip['point'] ?? 0}') ?? 0;
      MyDialog.toast(point > 0 ? '签到成功，获得$point${AppConfig.to.pointName()}' : '签到成功');
      // 先本地置为已签(接口返回可能有延迟), 再拉最新规则
      if (mounted) {
        setState(() {
          hasSign = 1;
          signDaysSeries += 1;
        });
      }
      await loadSignin();
      await load();
    } catch (e) {
      if (mounted) MyDialog.toast(MemberSigninApi.errorMsg(e, '签到失败'));
    } finally {
      if (mounted) setState(() => signSubmitting = false);
    }
  }

  String _fmtCoin(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (Match match) => ',',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: Scaffold(
            backgroundColor: const Color(0xFFFCF7EE),
            // 从推送进来时, 右下角悬浮"回到首页"入口(与直播列表页一致)
            floatingActionButton: widget.fromPush ? _buildHomeFab() : null,
            body: CustomScrollView(
              slivers: <Widget>[
                SliverToBoxAdapter(child: _buildHeader()),
                SliverToBoxAdapter(child: _buildSignIn()),
                // 立即提现: 暂时隐藏(板块代码仍在 _buildWithdraw, 要恢复就注掉下面这行前面的注释)
                // SliverToBoxAdapter(child: _buildWithdraw()),
                SliverToBoxAdapter(child: _buildHotTasks()),
                // 横幅广告位(暂时不需要, 注释掉)
                // if (AdsConfig.enabled && AdsConfig.currentBannerId.isNotEmpty)
                //   SliverToBoxAdapter(child: _buildBanner()),
                const SliverToBoxAdapter(child: SizedBox(height: 24.0)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 回到首页悬浮按钮(仅从推送进来时显示, widget.fromPush)
  /// * 质感与直播列表页"回到首页"一致(白粉渐变 + 主色描边 + 双层投影)
  /// * offAllNamed('/'): 清空栈后落在底部导航的首页
  Widget _buildHomeFab() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Get.offAllNamed('/'),
      child: Container(
        width: 46.0,
        height: 46.0,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFFFFFFFF), Color(0xFFFFF1F4)],
          ),
          borderRadius: BorderRadius.circular(23.0),
          border: Border.all(color: const Color(0x33FF2C55), width: 1.0),
          boxShadow: const <BoxShadow>[
            BoxShadow(color: Color(0x2EFF2C55), blurRadius: 14.0, offset: Offset(0.0, 4.0)),
            BoxShadow(color: Color(0x0F000000), blurRadius: 4.0, offset: Offset(0.0, 1.0)),
          ],
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.home_outlined, size: 22.0, color: Color(0xFFFF2C55)),
      ),
    );
  }

  // 顶部橙色区域：标题 + 收益概览 + 去领取
  Widget _buildHeader() {
    final double statusTop = MediaQuery.of(context).padding.top;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        image: const DecorationImage(
          image: AssetImage('assets/images/make/qianyin_header_bg.png'),
          fit: BoxFit.cover,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24.0),
          bottomRight: Radius.circular(24.0),
        ),
      ),
      child: Stack(
        children: <Widget>[
          Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(height: statusTop),
          // 标题(左右边距同卡片,和下面各板块左边缘对齐)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            child: Row(
              children: <Widget>[
                const Text(
                  '赚钱',
                  style: TextStyle(color: Colors.white, fontSize: 22.0, fontWeight: FontWeight.w900),
                ),
                const SizedBox(width: 4.0),
                // 原图是黑色, 顶部橙底背景上染成白色(透明区域保持透明)
                Image.asset(
                  'assets/images/zq-ico.png',
                  height: 28.0,
                  color: Colors.white,
                  colorBlendMode: BlendMode.srcIn,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8.0),
          // 收益概览（整块统一橙色盒子）
          // * 左右边距与其它卡片(签到/热门任务)一致用 12, 否则盒子会比下面的卡片窄一截
          Padding(
            padding: const EdgeInsets.fromLTRB(12.0, 0.0, 12.0, 6.0),
            child: Container(
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: const Color(0xFFFE7A4E),
                borderRadius: BorderRadius.circular(14.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    // 三列都垂直居中: 「去领取」是矮按钮, 顶部对齐会显得贴着上边
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Expanded(child: _headerCoinColumn()),
                      // iOS 上架版不展示「可提现」与「去领取」:
                      // 这两块引用了提现账户与 /my/withdraw 路由, 条件化后
                      // 相关类与方法失去引用, 连同中文字符串一起被 AOT 移除。
                      if (Config.walletVisible) ...<Widget>[
                      const SizedBox(width: 8.0),
                      Expanded(child: _headerWithdrawColumn()),
                      const SizedBox(width: 8.0),
                      // 第三列: 去掉「昨日待结算」, 换成从右上角移下来的「去领取」
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _headerClaimButton(),
                        ),
                      ),
                      ],
                    ],
                  ),
                  if (Config.walletVisible) ...<Widget>[
                  const SizedBox(height: 12.0),
                  // 底部说明（盒内：半透明白底 + 提现账户收款授权状态;未拉到数据时先显示原说明）
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(40),
                      borderRadius: BorderRadius.circular(20.0),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        if (!withdrawLoaded) ...<Widget>[
                          const Icon(Icons.verified_user, color: Colors.white, size: 14.0),
                          const SizedBox(width: 4.0),
                          const Text(
                            '现金余额可提现至微信账户',
                            style: TextStyle(color: Colors.white, fontSize: 12.0),
                          ),
                        ] else ...<Widget>[
                          Icon(
                            withdrawAuthOk ? Icons.verified_user : Icons.error_outline,
                            color: withdrawAuthOk ? Colors.white : coinGold,
                            size: 14.0,
                          ),
                          const SizedBox(width: 4.0),
                          Flexible(
                            child: Text(
                              withdrawAuthText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 12.0),
                            ),
                          ),
                          if (!withdrawAuthOk) ...<Widget>[
                            const SizedBox(width: 6.0),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => pushAndRefresh('/my/withdraw_account'),
                              child: Text(
                                withdrawAccountBound ? '去授权' : '去绑定',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w700,
                                  decoration: TextDecoration.underline,
                                  decorationColor: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    ],
  ),
);
  }

  Widget _headerCoinColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Flexible(
              child: Text('我的${AppConfig.to.pointName()}', style: const TextStyle(color: Colors.white70, fontSize: 11.0), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        const SizedBox(height: 6.0),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                _fmtCoin(point),
                style: const TextStyle(color: Colors.white, fontSize: 22.0, fontWeight: FontWeight.w900, fontFamily: 'Arial'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _headerWithdrawColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Flexible(
              child: Text('可提现（元）', style: const TextStyle(color: Colors.white70, fontSize: 11.0), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        const SizedBox(height: 6.0),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                balanceMoney.toStringAsFixed(2),
                style: const TextStyle(color: Colors.white, fontSize: 22.0, fontWeight: FontWeight.w900, fontFamily: 'Arial'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// 「去领取」: 进申请提现页(/my/withdraw)
  Widget _headerClaimButton() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => pushAndRefresh('/my/withdraw'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 9.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // 与「我的」门店支付绿条上方图标一致(wxpay.png); 此处按钮是白底,保留原色才能看清,不染白
            Image.asset('assets/images/wxpay.png', width: 20.0, height: 20.0, fit: BoxFit.contain),
            const SizedBox(width: 4.0),
            const Text('去领取', style: TextStyle(color: primary, fontSize: 14.0, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  // 签到卡(规则取 /api/membersignin/award;商家未开启签到时整块不展示)
  Widget _buildSignIn() {
    final List<Map<String, dynamic>> days = signDays;
    if (signState != 1 || days.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(12.0, 4.0, 12.0, 0.0),
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // 标题行
          Row(
            children: <Widget>[
              Image.asset(
                'assets/images/sing-1.png',
                width: 22.0,
                height: 22.0,
                color: primary,
                colorBlendMode: BlendMode.srcIn,
              ),
              const SizedBox(width: 8.0),
              const Text('签到领 ', style: TextStyle(color: Colors.black87, fontSize: 16.0, fontWeight: FontWeight.w800)),
              Text('$signPointTomorrow', style: const TextStyle(color: primary, fontSize: 16.0, fontWeight: FontWeight.w800)),
              Text(' ${AppConfig.to.pointName()}', style: const TextStyle(color: Colors.black87, fontSize: 16.0, fontWeight: FontWeight.w800)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                decoration: BoxDecoration(
                  color: primary.withAlpha(18),
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: Text('已连续签到$signDaysSeries天', style: const TextStyle(color: primary, fontSize: 11.0)),
              ),
            ],
          ),
          const SizedBox(height: 14.0),
          // 周期奖励窗口(第N天 + 可得积分, 已签到的高亮)
          Row(
            children: days.map((Map<String, dynamic> item) {
              final int day = item['day'] as int;
              final int point = item['point'] as int;
              final bool isLast = '${item['is_last']}' == '1';
              final bool signed = day <= signDaysSeries;
              return Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: isLast ? 0.0 : 6.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 6.0),
                        decoration: BoxDecoration(
                          color: signed ? primary : const Color(0xFFF9F9F9),
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            isLast
                                ? Icon(Icons.card_giftcard, size: 22.0, color: signed ? Colors.white : const Color(0xFFCCCCCC))
                                : Image.asset('assets/images/sign-icon.png', width: 22.0, height: 22.0, fit: BoxFit.contain),
                            const SizedBox(height: 4.0),
                            Text('+$point', style: TextStyle(color: signed ? Colors.white : const Color(0xFFFFA500), fontSize: 12.0, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2.0),
                      Text('第$day天', style: const TextStyle(color: Colors.black54, fontSize: 11.0)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14.0),
          // 签到按钮
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: (hasSign == 1 || signSubmitting) ? null : _signin,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              decoration: BoxDecoration(
                gradient: hasSign == 1
                    ? null
                    : LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const <double>[0.0, 0.55, 1.0],
                        colors: <Color>[
                          Color.alphaBlend(Colors.white.withAlpha(90), primary),
                          primary,
                          Color.alphaBlend(Colors.black.withAlpha(30), primary),
                        ],
                      ),
                // 已签到: 柔和完成态(主题色浅底 + 浅描边), 与卡片内已签天格一致, 不再用死灰
                color: hasSign == 1 ? primary.withAlpha(16) : null,
                borderRadius: BorderRadius.circular(24.0),
                border: hasSign == 1
                    ? Border.all(color: primary.withAlpha(45), width: 1.0)
                    : null,
                boxShadow: hasSign == 1
                    ? null
                    : <BoxShadow>[
                        BoxShadow(
                          color: primary.withAlpha(60),
                          blurRadius: 12.0,
                          offset: const Offset(0, 6),
                        ),
                      ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  hasSign == 1
                      // 已签到: 主题色实心对勾圆, 比灰色描边图标更精神
                      ? Container(
                          width: 18.0,
                          height: 18.0,
                          decoration: BoxDecoration(
                            color: primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.check, color: Colors.white, size: 13.0),
                        )
                      : Image.asset(
                          'assets/images/sing-1.png',
                          width: 18.0,
                          height: 18.0,
                          color: Colors.white,
                          colorBlendMode: BlendMode.srcIn,
                        ),
                  const SizedBox(width: 6.0),
                  Text(
                    hasSign == 1 ? '今日已签到' : '签到领$signPointTomorrow${AppConfig.to.pointName()}',
                    style: TextStyle(
                      color: hasSign == 1 ? primary : Colors.white,
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 立即提现卡(暂时不展示: 见 build 里的注释, 恢复时把 build 那行注回来)
  // ignore: unused_element
  Widget _buildWithdraw() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12.0, 10.0, 12.0, 0.0),
      padding: const EdgeInsets.fromLTRB(14.0, 14.0, 14.0, 14.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 56.0,
            height: 56.0,
            decoration: BoxDecoration(
              color: primary.withAlpha(18),
              borderRadius: BorderRadius.circular(28.0),
            ),
            child: Center(
              child: Image.asset(
                'assets/images/make/money_icon_gift.png',
                width: 44.0,
                height: 44.0,
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Text('立即提现', style: TextStyle(color: Colors.black87, fontSize: 15.0, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 6.0),
                    Text(
                      todayWithdraw.toStringAsFixed(1),
                      style: const TextStyle(color: Colors.black87, fontSize: 15.0, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 4.0),
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 1.0),
                      decoration: BoxDecoration(
                        color: primary.withAlpha(18),
                        borderRadius: BorderRadius.circular(4.0),
                      ),
                      child: const Text('天天提', style: TextStyle(color: primary, fontSize: 11.0, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 6.0),
                    const Text('福利用户专属，每日可提', style: TextStyle(color: Colors.black45, fontSize: 12.0)),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5.0),
            decoration: BoxDecoration(
              color: primary,
              borderRadius: BorderRadius.circular(16.0),
            ),
            child: const Text('去提现', style: TextStyle(color: Colors.white, fontSize: 12.0, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  // 热门任务
  Widget _buildHotTasks() {
    if (tasks.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(12.0, 10.0, 12.0, 0.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.0),
        child: Stack(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(14.0, 14.0, 14.0, 14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: const <Widget>[
                      Icon(Icons.local_fire_department, color: primary, size: 20.0),
                      SizedBox(width: 6.0),
                      Text('热门任务', style: TextStyle(color: Colors.black87, fontSize: 16.0, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 4.0),
                  Column(
                    children: tasks.asMap().entries.expand<Widget>((MapEntry<int, Map<String, dynamic>> e) sync* {
                      final Map<String, dynamic> task = e.value;
                      final bool done = task['done'] == true;
                      yield Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: <Widget>[
                            Container(
                              width: 56.0,
                              height: 56.0,
                              decoration: BoxDecoration(
                                color: primary.withAlpha(18),
                                borderRadius: BorderRadius.circular(28.0),
                              ),
                              child: Center(
                                child: CachedNetworkImage(
                                  imageUrl: '${task['icon']}',
                                  width: 44.0,
                                  height: 44.0,
                                  fit: BoxFit.contain,
                                  fadeInDuration: Duration.zero,
                                  placeholder: (BuildContext c, String u) =>
                                      const SizedBox(width: 44.0, height: 44.0),
                                  errorWidget: (BuildContext c, String u, Object e) =>
                                      const Icon(Icons.card_giftcard, color: primary, size: 24.0),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10.0),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    '${task['title']}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.black87, fontSize: 14.0, fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2.0),
                                  Text(
                                    '${task['desc']}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.black45, fontSize: 12.0),
                                  ),
                                  const SizedBox(height: 2.0),
                                  Text(
                                    '${task['reward']}',
                                    style: const TextStyle(color: Color(0xFFFFA500), fontSize: 12.0, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8.0),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: <Widget>[
                                GestureDetector(
                                  onTap: done ? null : () => _onTaskTap(task),
                                  behavior: HitTestBehavior.opaque,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5.0),
                                    decoration: BoxDecoration(
                                      color: done ? const Color(0xFFF5F5F5) : primary,
                                      borderRadius: BorderRadius.circular(16.0),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        Text(
                                          done ? '已完成' : '${task['btn']}',
                                          style: TextStyle(
                                            color: done ? Colors.black38 : Colors.white,
                                            fontSize: 12.0,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        if (!done) ...[
                                          const SizedBox(width: 2.0),
                                          const Icon(Icons.chevron_right, color: Colors.white, size: 12.0),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                                if ('${task['progress_text'] ?? ''}'.isNotEmpty) ...[
                                  const SizedBox(height: 4.0),
                                  Text(
                                    '${task['progress_text']}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.black38, fontSize: 11.0),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      );
                      if (e.key != tasks.length - 1) {
                        yield Divider(height: 1.0, thickness: 0.5, color: Colors.grey.shade100);
                      }
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 任务按钮: 激励视频看完后刷新服务端进度/奖励, 其他任务走插屏
  Future<void> _onTaskTap(Map<String, dynamic> task) async {
    if (adPlaying) return;
    // progress_num 已达 limit_num: 服务端不再发奖,客户端也不让继续看
    if (task['done'] == true) {
      MyDialog.toast('该任务已完成');
      return;
    }
    // 热门任务(广告 / 逛商城 / 看短剧 / 看直播)的进度与发奖都按用户维度,
    // 游客先登录即可: pushAndRefresh 回来会刷新本页任务列表/签到/余额,
    // 不自动继续执行任务, 由用户再点一次「去完成」
    if (!AuthStore.to.isLogin) {
      await pushAndRefresh('/login');
      return;
    }
    // 浏览类任务(type 2 逛商城 / type 3 看短剧 / type 4 看直播):
    // 启动全局倒计时(num 秒),归零后上报 /membertask/api/task/complete
    final String type = '${task['type']}';
    final int seconds = int.tryParse('${task['seconds'] ?? task['num'] ?? 0}') ?? 0;
    final int taskId = int.tryParse('${task['task_id'] ?? 0}') ?? 0;
    final String taskName = '${task['title'] ?? ''}';
    // type 3 短剧是底部 tab,没有命名路由: 用主框架控制器切过去
    // * 切走后赚钱页仍保活,计时继续; 切回赚钱 tab 时由 _onTabRefreshTick 结束计时并刷新进度
    if (type == '3') {
      TaskBrowseTimer.instance.start(seconds: seconds, taskId: taskId, taskName: taskName);
      if (widget.fromPush) {
        // 推送进来的 /earn 是独立页面,不先回主框架的话切 tab 会被当前路由盖住
        await Get.offAllNamed<dynamic>('/');
        // 等主框架 initState 注册完切 tab 回调
        await Future<void>.delayed(Duration.zero);
      }
      MainTabController.switchTo('video');
      return;
    }
    // type 4 观看直播: 倒计时与完成上报先关掉,只跳直播列表页
    // * 恢复方式: 删掉本分支,把下面映射里注释的 '4': '/live/list' 放开
    if (type == '4') {
      await pushAndRefresh('/live/list');
      return;
    }
    // type 2 浏览商品: 跳商品列表页,倒计时在列表页与详情页显示
    // * 路由返回赚钱页时停止计时并刷新任务进度,下一次从任务进来重新计
    final String browseRoute = <String, String>{
          '2': '/goods/list',
          // '4': '/live/list', // 观看直播任务倒计时/提交暂时关闭
        }[type] ??
        '';
    if (browseRoute.isNotEmpty) {
      TaskBrowseTimer.instance.start(seconds: seconds, taskId: taskId, taskName: taskName);
      await Get.toNamed(browseRoute);
      TaskBrowseTimer.instance.stop();
      if (mounted) await refreshAll();
      return;
    }
    // H5 没有广告实现: 直接提示, 不进广告流程(否则报 MissingPluginException)
    if (!Ads.supported) {
      MyDialog.toast('当前环境暂不支持广告');
      return;
    }
    final String adType = '${task['adType'] ?? ''}';
    setState(() => adPlaying = true);
    bool rewarded = false;
    try {
      if (adType == 'reward') {
        // 广告服务端回调按 userId 识别会员、按 customData 识别任务;
        // 这里必须传真实 member_id, 不能再传演示金币值。
        int memberId = AuthStore.to.memberId;
        if (memberId <= 0) {
          await AuthStore.to.loadMemberInfo();
          memberId = AuthStore.to.memberId;
        }
        final String taskId = '${task['task_id'] ?? ''}';
        debugPrint('[赚钱] 激励广告 userId=member_$memberId task=$taskId');
        rewarded = await Ads.showRewardVideo(
          customData: 'earn_task_$taskId',
          userId: memberId > 0 ? '$memberId' : '',
        );
      } else {
        await Ads.showInterstitial();
        rewarded = true;
      }
    } finally {
      // 广告页一返回就解锁按钮: 不把解锁压在 refreshAll() 之后,
      // 否则网络请求慢/卡住时用户点任务会被 `if (adPlaying) return` 吞掉, 表现为卡死。
      if (mounted) setState(() => adPlaying = false);
    }
    if (!mounted) return;
    if (adType == 'reward') {
      if (!rewarded) {
        // 区分两种 false: 没配广告位 / 广告没拉起来(有 errCode)
        final String msg = AdsConfig.currentRewardVideoId.isEmpty
            ? '激励视频广告位未配置'
            : '广告加载失败，请稍后再试';
        MyDialog.toast(msg);
        return;
      }
      // showRewardVideo 只确认"广告已拉起", 是否看完由服务端按观看记录判定;
      // 这里中性提示, 进度/奖励以 refreshAll 拿到的服务端 progress_num 为准。
      MyDialog.toast('广告已结束，正在更新进度');
    } else if (AdsConfig.currentInterstitialId.isEmpty) {
      MyDialog.toast('插屏广告位未配置');
    }
    // 刷新走后台, 不阻塞按钮交互
    unawaited(refreshAll());
  }

  // 底部 Banner 广告位(暂时不展示,见 build 里的注释)
  // ignore: unused_element
  Widget _buildBanner() {
    // H5 不支持广告: 整块不渲染(否则只剩一个空白白卡)
    if (!Ads.supported) return const SizedBox.shrink();
    // 模板按 600x150 创建, 高度同比例换算, 避免广告被拉伸
    final double width = MediaQuery.of(context).size.width - 24.0 - 12.0;
    final double height = width * 150 / 600;
    return Container(
      margin: const EdgeInsets.fromLTRB(12.0, 10.0, 12.0, 0.0),
      padding: const EdgeInsets.all(6.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: AdsBanner(
        posId: AdsConfig.currentBannerId,
        width: width,
        height: height,
        refreshSeconds: 30,
      ),
    );
  }
}

/// 赚钱页顶部背景装饰花纹：右上角大弧形光斑 + 底部波浪 + 小圆点
class HeaderPatternPainter extends CustomPainter {
  const HeaderPatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // 顶部右侧大弧形光斑
    final Paint highlight = Paint()
      ..color = const Color(0xFFFFF8F5).withAlpha(35)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.82, size.height * 0.18),
      size.width * 0.45,
      highlight,
    );

    // 底部波浪纹理
    final Paint wave = Paint()
      ..color = const Color(0xFFFFF8F5).withAlpha(22)
      ..style = PaintingStyle.fill;

    final Path wavePath = Path()
      ..moveTo(0, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.25,
        size.height * 0.68,
        size.width * 0.55,
        size.height * 0.80,
      )
      ..quadraticBezierTo(
        size.width * 0.80,
        size.height * 0.92,
        size.width,
        size.height * 0.74,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(wavePath, wave);

    // 小装饰圆点
    final Paint dot = Paint()
      ..color = const Color(0xFFFFF8F5).withAlpha(40)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.12, size.height * 0.35),
      size.width * 0.08,
      dot,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


