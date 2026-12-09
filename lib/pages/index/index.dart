/// 首页模板
library;

import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../components/common_empty.dart';
import 'package:flutter/rendering.dart';
import 'package:get/get.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../behavior/custom_scroll_behavior.dart';
import '../../components/custom_sticky_header.dart';
import '../../components/loading.dart';
import '../../components/skeleton.dart';
import '../../utils/app_splash.dart';
import '../../components/live_playing_bars.dart';
import '../../widgets/live_chat_ticker.dart';
import '../../components/backtop.dart';
import '../../components/custom_pageview_indicator.dart';
import '../../utils/player_config.dart';
import '../../utils/index.dart';
import '../../utils/push.dart';
import '../../api/goods.dart';
import '../../api/live.dart';
import '../../pages/live/index.dart';
import '../../pages/live/scan.dart';
import '../../api/seckill.dart';
import '../../api/cart.dart';
import '../../controller/auth_store.dart';
import '../../controller/app_config.dart';
import '../../controller/my_preload.dart';
import '../../api/index.dart';
import '../../api/pdd.dart';
import '../../components/hot_drama_section.dart';
import '../../components/self_support_section.dart';
import 'package:flutter/services.dart';
class IndexPage extends StatefulWidget {
  const IndexPage({super.key});
  @override
  State<IndexPage> createState() => _IndexPageState();
}

class _IndexPageState extends State<IndexPage> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // 首页分类 tab: 只取 /api/goodscategory/tree(「推荐」固定第一), 不再内置默认分类
  // * 接口未返回前 tabList 为空 -> 不渲染分类吸顶条(见 SliverLayoutBuilder 里的空判断), 只显示推荐瀑布流
  List<String> tabList = <String>[];

  // 瀑布流列表
  List waterfallData = [
    {
    'price': 69.00,
    'title': '一家超级美貌的面包甜品店🎅🏻🎄。',
    'shop': '甜品治愈店',
    'image': 'https://qcloud.dpfile.com/pc/v1bIsYHx3Y87jclud6DDqfNBYql3vxbAqq-znhZU9TH6C11FNL1SypW4dSClWkDpY0q73sB2DyQcgmKUxZFQtw.jpg',
    'saleNum': '8764'
  },
  {
    'price': 139.00,
    'title': '尝了第一口，立马决定加单了，真正的咸甜永动机啊🍬 ',
    'shop': '薄荷牛舌卷旗舰店',
    'image': 'https://qcloud.dpfile.com/pc/bPtiRX0q9JgU1nEzQCdo1YTkckPFWjHP0R9JSmB0C7Msmqt_iFFDpyVDwTmNHIV2Y0q73sB2DyQcgmKUxZFQtw.jpg',
    'saleNum': '1639'
  },
  {
    'price': 468.00,
    'title': '皮尔卡丹男装羽绒服男女同款冬季新款长款过膝加长加厚情侣款外套 黑色（可拆卸帽） 2XL',
    'shop': '皮尔卡丹专卖店',
    'image': 'https://img14.360buyimg.com/mobilecms/s360x360_jfs/t1/39114/14/20805/86340/638b4940E942d72fb/348e214e2d5c22f1.jpg',
    'saleNum': '1200'
  },
  {
    'price': 19.00,
    'title': '半价圣诞蛋糕🎄',
    'shop': '萨莉亚专卖店',
    'image': 'https://qcloud.dpfile.com/pc/YJ4OOVWA5sj34gPWC8Nkwpc8wuTQF9y4IfNQ2cimzKkuclZKFe3DWF0_YvlhKe8mY0q73sB2DyQcgmKUxZFQtw.jpg',
    'saleNum': '2.1万'
  },
  {
    'price': 2099.00,
    'title': '小米 REDMI K80 国家补贴 第三代骁龙 8 6550mAh大电池 澎湃OS 玄夜黑 12GB+256GB 红米5G至尊手机',
    'shop': '小米京东自营旗舰店',
    'image': 'https://img10.360buyimg.com/n1/s450x450_jfs/t1/264409/38/13856/102861/678dcfdaFb723c58f/5b97cf154bbba96c.jpg',
    'saleNum': '9726'
  },
  {
    'price': 1.00,
    'title': '圣菲尔伯爵法国红酒Saintfilcount干红葡萄酒珍藏13.5度单瓶送礼红酒 一元试饮',
    'shop': '小森葡萄酒专营店',
    'image': 'https://img10.360buyimg.com/n7/jfs/t1/226168/23/3411/118733/65537e5fF2db2d109/7d1d11a8013d6e8f.jpg',
    'saleNum': '9.9万'
  },
  {
    'price': 1499.90,
    'title': '茅台（MOUTAI）飞天 53%vol 500ml 贵州茅台酒（带杯）',
    'shop': '茅台京东自营旗舰店',
    'image': 'https://img13.360buyimg.com/n1/jfs/t1/97097/12/15694/245806/5e7373e6Ec4d1b0ac/9d8c13728cc2544d.jpg',
    'saleNum': '1254'
  },
  {
    'price': 42.00,
    'title': '美的（Midea）LED便携充电小台灯书桌学习阅读灯学生宿舍卧室床头灯学习台灯',
    'shop': '美的（Midea）旗舰店',
    'image': 'https://img14.360buyimg.com/mobilecms/s360x360_jfs/t1/226233/4/10194/156936/658e8f88Fcfc9cb40/cea4a48783f11a7a.jpg',
    'saleNum': '5106'
  },
  {
    'price': 19.90,
    'title': '『 江西炒米粉 』本次最佳😋香就一个字话。锅气的香🔥干辣椒的焦香🌶️油的润香🐷蔬菜混合的清香🥬',
    'shop': '去月球野餐嗎',
    'image': 'https://qcloud.dpfile.com/pc/pOAOL-DQRBWfkVZIWYVoy0mMQf6_UutNlOpEpGkT_nz3b1n7ZbpikPgtXMhMsjXNY0q73sB2DyQcgmKUxZFQtw.jpg',
    'saleNum': '3.2万'
  },
  {
    'price': 22.90,
    'title': '蒙都 羊杂500g 加热即食 京东超市肉干肉脯及礼包11.11真便宜',
    'shop': '蒙都旗舰店',
    'image': 'https://img10.360buyimg.com/n7/jfs/t1/155306/32/25324/231912/62d22fb8E4ffab855/c6001ee702fb240a.jpg',
    'saleNum': '1.6万'
    },
  ];
  // 列表
  List dataList = [];
  // 是否加载中
  bool isLoading = false;
  // 是否首次加载(首屏进入 / 切换分类): 该阶段用骨架屏占位,不落到"暂无商品"空态,
  // 避免数据没回来时先闪一下空态、再跳成列表
  bool firstLoad = true;
  // 是否下拉刷新中(刷新时不显示底部"加载中",列表本身也不清空)
  bool isRefreshing = false;
  // 商品列表是否横向单列布局(默认横向单列)
  bool isHorizontalList = true;
  // goods_format 是否已应用为默认排版(仅首次, 之后以用户手动切换为准)
  bool _goodsFormatApplied = false;
  // 监听 /api/config/init 的 worker(页面销毁时取消, 避免泄漏)
  Worker? _goodsFormatWorker;
  // 监听 goods_list_config(商品列表字段开关)的 worker: 配置异步到达后重建商品卡片
  Worker? _goodsListCfgWorker;
  // 监听首页板块开关(is_self 等)的 worker: 配置晚于首屏返回时重建, 否则板块会一直按默认状态
  Worker? _homeSectionCfgWorker;
  // 热搜词(/api/goods/hotSearchWords): 在搜索框内轮播展示, 每 10s 换一个
  List<String> hotWords = <String>[];
  int hotWordIndex = 0;
  Timer? _hotWordTimer;
  // 当前页码
  int page = 1;
  // 每页条数
  final int pageSize = 12;
  // 是否还有更多数据
  bool hasMore = true;
  // 当前选中的分类id(0 = 推荐, 走 /api/index/goodsList)
  int currentCategoryId = 0;
  // 吸顶 tab 板块缓存: SliverLayoutBuilder 滚动中每帧回调,缓存后不再每帧重建 TabBar 子树
  Widget? _stickyTabsHeader;
  Widget? _normalTabsHeader;
  // 请求序号: 切换分类时自增, 用于丢弃在途的旧请求响应
  int requestSeq = 0;
  // tab 板块的吸顶滚动偏移(SliverLayoutBuilder 布局时记录, 即该 sliver 到达视口顶部的偏移)
  double tabStickyOffset = 0;
  // 分类栏开始“视觉吸顶”的滚动偏移(扣掉顶部 AppBar 占位), 悬浮专区入口据此显隐
  double tabPinnedStart = 0;

  // iOS 首启网络授权弹窗拦截后, 生命周期 resumed 时自动重试首页数据
  Timer? _resumeRetryTimer;
  int _resumeRetryCount = 0;
  static const int _maxResumeRetries = 3;

  // 网络可用性监听: 网络从无到有时触发首页重刷
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  ConnectivityResult? _lastConnectivity;

  // 首页直播信息(无直播间时为 null,直播板块不展示)
  Map<String, dynamic>? liveRoom;
  // 首页直播卡片消息/观看数轮询(每 15 秒刷新 getRoomRecentMsg)
  Timer? _liveMsgTimer;
  // 首页直播预览播放器(静音播放 push_link,点进直播间才有声音)
  Player? livePlayer;
  VideoController? liveVideoController;
  LiveReconnector? liveReconnector;
  // 重入锁: 防止 loadLiveRoom 并发进入(首启时 initState 与生命周期 resumed 重试可能同时调用,
  // 两者都会 dispose 旧 Player 再新建, 并发会互相 dispose 掉正在创建的 Player, 导致起播失败、封面一直盖住画面)
  bool _liveLoading = false;
  // 已起播的拉流地址: 首页重刷时若还是同一条地址, 就不要销毁重建播放器
  // * 重建会把刚出来的画面弄没(旧 player 被 dispose, 新的要重新建连 + 缓冲), 观感就是"播了一下又没了"
  String _livePlayingSrc = '';
  // 直播卡片key: 用于判断卡片是否滚出视口
  final GlobalKey liveCardKey = GlobalKey();
  // 乐惠自营专区 key: 下拉刷新时同步刷新该板块
  final GlobalKey<SelfSupportSectionState> selfSupportKey = GlobalKey<SelfSupportSectionState>();
  // 直播预览是否已出首帧(出帧后隐藏封面,避免封面盖住画面)
  final ValueNotifier<bool> liveFirstFrame = ValueNotifier(false);
  // "画面稳定"判定定时器: 见 _scheduleLiveCoverHide
  Timer? _liveStableTimer;
  // 排障用(仅 debug): 起播后的状态巡检定时器
  Timer? _liveDiagTimer;
  // 直播预览"播放多少秒后切回封面"(来自 getTopRoom 的 playtime); 0 = 不限制, 一直播
  int _livePlaytime = 0;
  // playtime 倒计时: 到点把预览画面切回封面
  Timer? _livePlaytimeTimer;
  // play=1: 直接进入直播间(不展示静音预览卡片, 加载完自动跳转)
  bool _liveDirectPlay = false;
  // 防止自动跳转重复触发(并发/重复调度)
  bool _liveAutoJumping = false;
  // play=1: 是否已自动进过直播间(只"首次进入APP"跳一次, 退出后/回到前台都不再强制)
  // * 必须是 static(进程级): 直播列表的"回到首页"走 Get.offAllNamed('/'), 会重建 IndexPage,
  //   实例字段会跟着重置成 false, 导致回到首页后又自动跳一次直播间
  static bool _liveDirectPlayUsed = false;
  // 是否显示封面(盖住视频): true=封面, false=视频; 初始 / 重连 / 到点均为 true
  final ValueNotifier<bool> liveShowCover = ValueNotifier(true);

  // 限时秒杀板块: 当前场次
  SeckillTime? seckillTime;
  // 当前场次状态: 0 已结束 / 1 抢购中 / 2 即将开始
  int seckillStatus = 1;
  // 限时秒杀板块: 商品(首页展示前 10 个)
  List<Map<String, dynamic>> seckillGoods = [];
  // 服务器当日秒数 + 同步时刻(秒),用于无漂移倒计时
  int seckillServerSeconds = 0;
  int seckillSyncedAt = 0;
  // 剩余秒数(每秒刷新,局部重建倒计时)
  final ValueNotifier<int> seckillRemain = ValueNotifier<int>(0);
  Timer? seckillTimer;
  // 滚动停止判定: 滚动中先暂停直播预览(解码 + 纹理合成抢 GPU),停手 300ms 后再按可见性恢复
  Timer? liveScrollIdleTimer;
  // 切后台前预览是否在播: 回前台据此恢复(在直播间里切后台时为 false, 不做恢复)
  bool _livePlayingBeforeBackground = false;
  // 回前台后恢复预览的复查定时器(见 _restoreLivePreviewAfterResume)
  Timer? _liveResumeTimer;

  // 首页 tab 分类(来自 /api/goodscategory/tree 一级分类)
  List<Map<String, dynamic>> categoryList = [];
  // 拼多多渠道(来自 /pdd/api/goods/recommendType, is_pinduoduo == 1 时替代 categoryList)
  // * currentCategoryId 在 PDD 模式下复用为 channel_type
  List<Map<String, dynamic>> pddChannels = [];
  // /pdd/api/goods/recommend 翻页标识: 首次不传, 后续回传上一次响应值
  String pddListId = '';

  // 首页聚合配置(来自 /api/index/index): 轮播 / 金刚区 / 弹窗
  List bannerList = [];
  List navList = [];
  Map<String, dynamic> popupInfo = {};
  // 首页直播板块上/下广告(来自 /api/index/index 的 live_top_info / live_bottom_info)
  // * 用可空 + 默认值: 热重载已有实例的新字段会是 undefined, 读取处用 ?./?? 容错避免崩溃
  List? liveTopInfo = const [];
  List? liveBottomInfo = const [];
  bool _popupShown = false;
  int cartCount = 0;

late ScrollController scrollController = ScrollController();

// 金刚区翻页控制器(PageView, 每页 5 个, 配合下方 CustomPageViewIndicator)
final PageController pageController = PageController();

// 轮播图翻页控制器(配合底部 CustomPageViewIndicator, 下标与金刚区一致)
final PageController bannerController = PageController();
// 轮播图自动播放定时器(每 4 秒翻一页)
Timer? _bannerTimer;
// 记录滚动位置
final ValueNotifier<double> scrollOffset = ValueNotifier(0);
// TabBar 的 tabs 由 tabList 生成, 并统一用 DefaultTabController 托管(长度=tabList.length),
// 避免手动 TabController 与 tabs 数量不同步而断言崩溃

// 滚动回调: 每一帧都会执行,只放轻量逻辑
void _onScroll() {
  scrollOffset.value = scrollController.offset;
  // 直播预览: 滚动过程中直接暂停解码(视频解码 + 纹理合成会抢 GPU/CPU,是滚动掉帧的主因之一),
  // 停手 300ms 后再按卡片可见性恢复;滚动期间不再做 RenderObject 计算
  if(livePlayer != null) {
    if(livePlayer!.state.playing) livePlayer!.pause();
    liveScrollIdleTimer?.cancel();
    liveScrollIdleTimer = Timer(const Duration(milliseconds: 300), () {
      if(mounted) syncLivePlayState();
    });
  }
  // 提前一屏触发加载更多,避免滑到底部才发请求造成停顿
  if(isLoading || !hasMore) return;
  final ScrollPosition position = scrollController.position;
  if(position.maxScrollExtent - position.pixels <= 300) {
    loadMoreData();
  }
}
// 加载更多(上拉触底 / 首次进入)
// * refresh = true 为下拉刷新: 用第一页数据整体替换列表,不清空,避免列表闪一下(空态 + 加载中转一圈)
Future<void> loadMoreData({bool refresh = false}) async {
  if(isLoading || !hasMore) return;
  // is_pinduoduo == 1: 商品列表走拼多多渠道接口, 不调用 /api/index/goodsList 与 /api/goodssku/page
  if (AppConfig.to.isPinduoduo) {
    await loadPddGoods(refresh: refresh);
    return;
  }
  setState(() {
    isLoading = true;
  });
  // 记录请求序号: 请求返回时若已切换分类, 该响应直接丢弃
  final int seq = requestSeq;
  try {
    // 推荐(0)走首页推荐接口 /api/index/goodsList, 其余分类走 /api/goodssku/page?category_id=
    final Map<String, dynamic> res = currentCategoryId > 0
      ? await GoodsApi.pageList(page: page, pageSize: pageSize, categoryId: currentCategoryId)
      : await GoodsApi.goodsList(page: page, pageSize: pageSize);
    final List list = res['list'] as List;
    final int pageCount = (res['page_count'] ?? 1) as int;
    final List<Map<String, dynamic>> cardList = GoodsApi.toCardList(list);
    if(!mounted || seq != requestSeq) return;
    setState(() {
      // 刷新: 整页替换(旧数据一直留在屏幕上,直到新数据到位);加载更多: 追加
      if(refresh) {
        dataList = cardList;
      } else {
        dataList.addAll(cardList);
      }
      page += 1;
      hasMore = page <= pageCount;
      isLoading = false;
      // 首屏数据已到位(可能为空): 结束骨架屏,空的话才显示"暂无商品"
      firstLoad = false;
    });
  } catch (e) {
    if(!mounted || seq != requestSeq) return;
    setState(() {
      isLoading = false;
      // 请求失败同样结束骨架屏: 否则会一直转占位,空态也出不来
      firstLoad = false;
    });
    debugPrint('[index]商品列表加载失败: $e');
  }
}

// 拼多多商品列表: /pdd/api/goods/recommend
// * offset 分页(服务端不认 page), total 判断是否还有更多
Future<void> loadPddGoods({bool refresh = false}) async {
  if(isLoading || !hasMore) return;
  setState(() {
    isLoading = true;
  });
  final int seq = requestSeq;
  final int offset = (page - 1) * pageSize;
  try {
    final Map<String, dynamic> res = await PddApi.recommend(
      channelType: currentCategoryId,
      offset: offset,
      limit: pageSize,
      // 刷新/切渠道时不带; 加载更多回传上一次的 list_id
      listId: refresh ? null : pddListId,
    );
    final List list = res['list'] as List? ?? const <dynamic>[];
    final int total = int.tryParse('${res['total'] ?? 0}') ?? 0;
    final List<Map<String, dynamic>> cardList = PddApi.toCardList(list);
    final String nextListId = '${res['list_id'] ?? ''}';
    if(!mounted || seq != requestSeq) return;
    setState(() {
      pddListId = nextListId;
      if(refresh) {
        dataList = cardList;
      } else {
        dataList.addAll(cardList);
      }
      page += 1;
      hasMore = offset + cardList.length < total;
      isLoading = false;
      firstLoad = false;
    });
  } catch (e) {
    if(!mounted || seq != requestSeq) return;
    setState(() {
      isLoading = false;
      firstLoad = false;
    });
    debugPrint('[index]拼多多商品加载失败: $e');
  }
}

// tab 下标 -> 一级分类id(0 表示推荐 tab); PDD 模式下返回 channel_type
int _categoryIdOfTab(int index) {
  if (AppConfig.to.isPinduoduo) {
    if (index < 0 || index >= pddChannels.length) return 0;
    return int.tryParse('${pddChannels[index]['channel_type']}') ?? 0;
  }
  if(index <= 0) return 0;
  final int position = index - 1;
  if(position >= categoryList.length) return 0;
  return int.tryParse('${categoryList[position]['category_id']}') ?? 0;
}

// 分类 tab 点击: 切换分类并重新拉第一页商品
void _onTabTap(int index) {
  final int categoryId = _categoryIdOfTab(index);
  if(categoryId == currentCategoryId) return;
  // 分类变了: 丢弃在途请求 + 重置分页
  requestSeq += 1;
  setState(() {
    currentCategoryId = categoryId;
    page = 1;
    hasMore = true;
    isLoading = false;
    // PDD 渠道切换: 旧 list_id 属于上一渠道, 必须清空
    pddListId = '';
    // 高亮药丸依赖选中下标: 清缓存强制重建分类栏
    _stickyTabsHeader = null;
    _normalTabsHeader = null;
    // 关键: 不清空 dataList(保留旧商品撑住滚动高度), 否则列表骤缩会被框架 clamp 回顶部;
    // 也不进入 firstLoad 骨架屏, 切换分类只静默替换商品, 无"刷新界面"观感
  });
  // refresh=true: 新数据回来后整体替换旧列表(旧商品一直留在屏幕上, 直到新数据到位)
  loadMoreData(refresh: true);
}

// 滚动到 tab 吸顶位置: 让分类栏正好落在吸顶 AppBar 正下方,且首个商品完整露出
// * 关键 1: precedingScrollExtent 包含 AppBar 的整个占位,直接滚到 tabStickyOffset 会多滚,
//   首个商品顶到顶部被吸顶栏盖住一半,所以目标要减掉 AppBar 的占位高度。
// * 关键 2: SliverAppBar 是 primary 的,占位 = 状态栏高度 + toolbarHeight(94),
//   只减 94 会少减一个状态栏高度(约 44/47),分类栏被压到搜索栏下面、商品又被分类栏盖住一截。
Future<void> _scrollToStickyTabs() async {
  if(!mounted || !scrollController.hasClients) return;
  final ScrollPosition position = scrollController.position;
  // 吸顶栏实际占位: 状态栏 + SliverAppBar.toolbarHeight(94)
  double statusBar = 0.0;
  final BuildContext? ctx = position.context.notificationContext;
  if(ctx != null) {
    try {
      statusBar = MediaQuery.of(ctx).padding.top;
    } catch (_) {
      statusBar = 0.0;
    }
  }
  final double target = (tabStickyOffset - (statusBar + 94.0)).clamp(0.0, position.maxScrollExtent);
  if((position.pixels - target).abs() < 1.0) return;
  await scrollController.animateTo(
    target,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeInOutCubic,
  );
}

// 拼多多模式首屏: 先拿渠道 tab, 再按 default 渠道拉第一页商品
Future<void> _loadPddData() async {
  await _guard(loadPddChannels());
  await _guard(loadPddGoods(refresh: true));
}

// 下拉刷新
// * 不清空列表: 旧商品一直留在屏幕上,新数据回来后整体替换,避免"列表空白 + 加载中"闪一下
// * 刷新范围: 商品列表第一页 + 轮播/金刚区 + 分类 + 直播 + 秒杀(倒计时重新对时),全部重新请求
Future<void> handleRefresh() async {
  // 丢弃在途的分页请求(其响应会因序号不匹配被丢弃,不会覆盖刷新结果)
  requestSeq += 1;
  page = 1;
  hasMore = true;
  isLoading = false;
  isRefreshing = true;
  try {
    // 先等配置(/api/config/init)到位: is_pinduoduo 决定分类/商品数据源, 不能在拿到它之前乱请求
    await _guard(AppConfig.to.reload());
    // 并发发起: 逐个 await 会让刷新指示器多停好几秒(每个接口一个往返)
    // * 首屏渲染只依赖这几块, 齐了就关启动图
    await Future.wait(<Future<void>>[
      _guard(loadIndexConfig()),
      _guard(loadSeckill()),
      // 乐惠自营专区与整体刷新同步
      _guard(selfSupportKey.currentState?.reload() ?? Future<void>.value()),
      if (AppConfig.to.isPinduoduo)
        // 拼多多模式: 渠道 tab + 渠道商品, 不请求 /api/goodscategory/tree 与 /api/index/goodsList
        _loadPddData()
      else
        Future.wait(<Future<void>>[
          _guard(loadMoreData(refresh: true)),
          _guard(loadCategory()),
        ]),
    ]);
    // 首屏(商品第一页 + 秒杀板块 + 轮播/金刚区 + 分类)已到位, 但启动图关闭交给 loadLiveRoom 把关:
    // * play=1 时 loadLiveRoom 会先跳进直播间, 再关启动图(避免露出首页);
    // * 其余情况 loadLiveRoom 起播前关启动图(露出首页)
    // 直播起播可能要等平台视图创建(iOS 最多 3s),放到启动图关闭之后再等,不拖慢首屏
    await _guard(loadLiveRoom());
  } finally {
    isRefreshing = false;
    // 兜底: play=1 由 _autoEnterLiveRoom 在跳完直播间后关; 其余情况这里补关(防 loadLiveRoom 被跳过/异常)
    if(!_liveDirectPlay) AppSplash.dismiss();
    if(mounted) setState(() {});
  }
}

/// 刷新兜底: 单个板块请求失败不中断其它板块,也不让刷新指示器卡住
Future<void> _guard(Future<void> task) async {
  try {
    await task;
  } catch (e) {
    debugPrint('[index]首页刷新异常: $e');
  }
}

// 首页直播信息(无直播间时不展示直播板块): 拿到拉流地址后首页静音预览
// * 用 _liveLoading 防止并发重入: initState 的调用与生命周期 resumed 重试可能同时进入,
//   并发会互相 dispose 掉正在创建的 Player, 导致起播失败(封面一直盖着视频, 观感=不播放)
Future<void> loadLiveRoom() async {
  if (_liveLoading) return;
  _liveLoading = true;
  try {
  final Map<String, dynamic>? room = await LiveApi.topRoom();
  if(!mounted) return;
  final String sn = room == null ? '' : '${room['sn'] ?? ''}';
  final String pushLink = room == null ? '' : '${room['push_link'] ?? ''}';
  // playtime: 首页直播板块播放多少秒后切回封面(0 表示不限制, 一直播)
  _livePlaytime = int.tryParse('${room?['playtime'] ?? 0}') ?? 0;
  // getTopRoom 拿到 sn 后, 再拉「最近消息」(首页直播卡片展示用), 同时拿到在线人数
  List<Map<String, dynamic>> recentMsg = const <Map<String, dynamic>>[];
  int online = int.tryParse('${room?['online'] ?? 0}') ?? 0;
  if (sn.isNotEmpty) {
    try {
      final Map<String, dynamic> rm = await LiveApi.roomRecentMsg(sn);
      final dynamic rawList = rm['list'];
      recentMsg = rawList is List ? rawList.whereType<Map<String, dynamic>>().toList() : const <Map<String, dynamic>>[];
      final int rmOnline = int.tryParse('${rm['online'] ?? 0}') ?? 0;
      if (rmOnline > 0) online = rmOnline;
    } catch (e) {
      if (kDebugMode) debugPrint('[live]首页最近消息加载失败: $e');
    }
  }
  setState(() {
    // 并回 room, 供直播卡片直接读取(room 为 null 时整块不展示, 无需展示消息)
    liveRoom = room == null ? null : <String, dynamic>{...room, 'recentMsg': recentMsg, 'online': online};
  });
  // play=1 且本次启动还没自动进过: 直接进入直播间(不展示静音预览卡片, 也不起播首页预览播放器)
  // * 已自动进过(_liveDirectPlayUsed)时这里为 false, 走下面正常的预览分支:
  //   退出直播间/回到首页后直播卡片照常展示, 只是不再强制进房
  _liveDirectPlay = '${room?['play'] ?? ''}' == '1' && !_liveDirectPlayUsed;
  if(_liveDirectPlay) {
    _autoEnterLiveRoom();
    return;
  }
  // 非 play=1: 关启动图(露出首页),直播预览播放器在后面异步起播, 不阻塞首屏
  AppSplash.dismiss();
  // 有直播间则启动 15 秒轮询, 刷新聊天消息与观看人数; 无直播则停掉轮询
  // * 只在「首页 tab 可见 且 不在直播间里」时轮: 否则离开首页后还在后台请求 getRoomRecentMsg
  _syncLiveMsgPollingByVisibility();
  // 排查用: 封面取的是 feeds_img(见 liveCover), 打出来看它有没有被拼错/被丢弃
  if(kDebugMode) debugPrint('[live]首页直播封面: 原始=${room?['feeds_img']} 使用=$liveCover');
  if(kDebugMode) debugPrint('[live]首页直播间字段: ${room == null ? 'null' : room.keys.toList()}');
  if(pushLink.isEmpty && sn.isEmpty) return;
  // 起播地址统一用 push_link(与直播间详情页一致), 不再等 getPullUrl
  // * 之前 iOS 会先请求 getPullUrl 并用它的返回值覆盖 push_link, 实测首页在 iOS 上播不出来;
  //   而详情页在 iOS 上能播 —— 详情页进房用的就是首页传过去的 push_link(rtmp),
  //   说明 iOS 上 push_link 这条 rtmp 是能播的, 问题出在接口返回的那条地址上(同一条链接在两端表现不一致)
  // * 接口地址不再参与起播, 只作兜底: push_link 起不来时由 LiveReconnector 重连换用它(见 srcProvider)
  // * 少等一个接口往返, 起播也更快
  String src = pushLink;
  // getTopRoom 有些环境下不下发 push_link: 这时只能走接口拿一条地址, 否则首页永远不起播
  if(src.isEmpty && sn.isNotEmpty) {
    src = (await LiveApi.pullUrl(sn)).trim();
    if(kDebugMode) debugPrint('[live]首页 push_link 为空, 改用 getPullUrl: sn=$sn url=$src');
  }
  if(src.isEmpty) return;
  if(kDebugMode) debugPrint('[live]首页预览起播地址: sn=$sn push_link=$pushLink src=$src');
  // 同一条地址已在播: 首页重刷时不要再销毁重建(重建会把刚出来的画面弄没)
  if(_livePlayingSrc == src && livePlayer != null && liveVideoController != null) {
    if(kDebugMode) debugPrint('[live]首页预览已在播同一地址, 跳过重建');
    return;
  }
  // 重新加载时先释放上一个播放器
  // 注意: VideoController 没有 dispose,随 Player 释放
  liveReconnector?.dispose();
  _livePlaytimeTimer?.cancel();
  await livePlayer?.dispose();
  final Player player = createLivePlayer();
  livePlayer = player;
  final LiveReconnector reconnector = LiveReconnector(
    player,
    // 重连时才取接口地址兜底(起播不用它), 且只对 iOS 生效
    // * Android 不能换: Surface 重建打断 rtmp 后要靠"用同一个 push_link 重连一次"来恢复,
    //   换成接口那条地址反而连不上, 重连 3 次后就是黑屏(之前 Android 能播就是这个原因)
    srcProvider: (sn.isNotEmpty && isIosPlatform)
        ? () async {
            final String url = await LiveApi.pullUrl(sn);
            if(kDebugMode) debugPrint('[live]iOS 兜底拉流地址: sn=$sn url=$url');
            return url;
          }
        : null,
    // 重连时把封面显示回来: "首帧已渲染"后封面是隐藏的, 重连这几秒 Video 没画面就会露出白板
    onReconnecting: () {
      if (!mounted) return;
      // 取消"画面已稳定、待隐藏封面"的那次计时: 接下来画面会空一会儿
      _liveStableTimer?.cancel();
      _liveStableTimer = null;
      liveFirstFrame.value = false;
      // 重连期间画面为空, 把封面重新盖回来
      liveShowCover.value = true;
    },
  );
  liveReconnector = reconnector;
  // Android 配置见 androidLiveVideoConfig(mediacodec-copy)
  final VideoController controller = VideoController(
  player,
  configuration: isAndroidPlatform
    ? androidLiveVideoConfig
    : const VideoControllerConfiguration(),
  );
  liveVideoController = controller;
  liveFirstFrame.value = false;
  liveShowCover.value = true;
  // 起播前先把 Surface 尺寸设成视频实际尺寸: 出帧后那次 SetSize 就会因尺寸一致被跳过,
  // Surface 不重建 -> 不触发 seek -> RTMP 不断 -> 不用重连(见 presetLiveSurfaceSize)
  await presetLiveSurfaceSize(player, controller);
  // 真机排障日志: 拉流地址 / 播放状态 / 解码尺寸
  // * 这些流(尤其 mpv log)回调非常频繁,release 下直接不订阅,省掉主线程的字符串处理开销
  if(kDebugMode) {
    debugPrint('[live]拉流地址: $src');
    player.stream.error.listen((String error) => debugPrint('[live]播放错误: $error'));
    // mpv 层日志: 只看报错 / 视频输出 / rtmp 相关
    player.stream.log.listen((PlayerLog log) {
      final String line = '${log.prefix}: ${log.text}';
      final String lower = line.toLowerCase();
      if(lower.contains('error') || lower.contains('fail') || lower.contains('rtmp') || lower.contains('vo:') || lower.contains('vo ') || lower.contains('gpu')) {
        debugPrint('[live][mpv] $line');
      }
    });
    player.stream.playing.listen((bool playing) => debugPrint('[live]playing=$playing'));
    player.stream.buffering.listen((bool buffering) => debugPrint('[live]buffering=$buffering'));
    player.stream.width.listen((int? width) {
      debugPrint('[live]视频尺寸: ${width ?? 0}x${player.state.height ?? 0}');
      // 不能用解码尺寸判定首帧: 拿到尺寸时纹理可能还没渲染, 这时隐藏封面会露出卡片白底(一块白板)
    });
    player.stream.videoParams.listen((VideoParams params) {
      debugPrint('[live]videoParams: ${params.dw}x${params.dh} rotate=${params.rotate}');
    });
  }
  // 视频输出诊断: 纹理id / 输出矩形 / 首帧是否真的渲染出来
  // * 首帧以"纹理已创建 / 首帧已渲染"为准, 才不会被过早隐藏封面
  controller.id.addListener(() {
    if(kDebugMode) debugPrint('[live]textureId=${controller.id.value}');
    // iOS 上 id 是视频 UIView 的 tag: 视图一创建就有值(此时还没有画面),
    // 拿它当"已出首帧"会在 iOS 上过早隐藏封面 -> 露出空白;
    // Android 的 id 是纹理 id(出画面才创建),照旧用它; iOS 只认 waitUntilFirstFrameRendered
    if(isAndroidPlatform && (controller.id.value ?? -1) > 0) _scheduleLiveCoverHide('textureId');
  });
  if(kDebugMode) controller.rect.addListener(() => debugPrint('[live]输出rect=${controller.rect.value}'));
  controller.waitUntilFirstFrameRendered.then((_) {
    if(kDebugMode) debugPrint('[live]首帧已渲染');
    if(mounted) _scheduleLiveCoverHide('首帧已渲染');
  });
  // 兜底: 解码出尺寸(视频轨就绪)也算已出帧, 隐藏封面
  // * 必须两端都启用, 两个原因:
  //   1. waitUntilFirstFrameRendered 是个 Future, 只会完成一次; 重连时被 onReconnecting 置回 false 的
  //      封面不会再被它打开 -> 重连成功后画面一直被封面盖着, 观感就是"播了一下又没了"
  //   2. waitUntilFirstFrameRendered 在部分 iOS 机型/版本上根本不回调
  // * Android 那条 textureId > 0 的判定实测也不生效(真机打出来 textureId=0), 只能靠这里
  // * Video 有 fill 深色兜底, 提前 1~2 帧隐藏封面不会露出白板
  player.stream.width.listen((int? width) {
    if((width ?? 0) > 0) {
      if(mounted) _scheduleLiveCoverHide('视频轨就绪');
      return;
    }
    // 视频轨没了(被 seek 打断 / 重连中): 取消待隐藏的封面, 避免"画面一闪又盖回封面"
    _liveStableTimer?.cancel();
    _liveStableTimer = null;
    if(mounted && liveFirstFrame.value) liveFirstFrame.value = false;
    if(mounted && !liveShowCover.value) liveShowCover.value = true;
  });
  // 首页是静音预览: 直接禁掉音频轨(不只是静音),省掉 OpenSLES/AudioTrack 初始化与音频同步等待
  // * 起播更快(日志里 AudioTrack createTrack_l / underrun 那一串就是这部分开销)
  // * 只作用于首页这个 Player: 进直播间是另一路 Player,该有声音还是有声音
  try {
    await player.setAudioTrack(AudioTrack.no());
  } catch (e) {
    if(kDebugMode) debugPrint('[live]首页预览禁用音频轨失败(忽略): $e');
  }
  await player.setVolume(0.0);
  if(!mounted) return;
  // 先把 Video 控件挂上树、等平台视图真正创建好,再起播
  // * iOS 的 Video 是平台视图(UiKitView): 起播之后再 setState 创建视图,
  //   画面会"一闪而过然后变空白"(视图创建时播放器已在播,画面接不上)
  setState(() {});
  await WidgetsBinding.instance.endOfFrame;
  if(!mounted) return;
  // iOS 的 Video 是平台视图(UiKitView),一帧的时间不够它真正创建出来:
  // 这时起播就会命中上面的"画面接不上"问题 -> 一直空白。
  // controller.id 在 iOS 上是视频视图的 tag, 视图一创建就有值, 拿它当"视图就绪"信号
  // * 最多等 3s, 超时也照常起播(卡片可能在视口外要等滚动才创建, 不让起播无限延后)
  if(isIosPlatform) {
    for(int i = 0; i < 30 && mounted; i++) {
      if((controller.id.value ?? -1) > 0) break;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    if(kDebugMode) debugPrint('[live]iOS 视频视图就绪: id=${controller.id.value}');
  }
  // 走 LiveReconnector: 抵消 Surface 重建触发的 seek 对 RTMP 直播的打断
  await reconnector.open(src, play: true);
  _livePlayingSrc = src;
  _startLiveDiag();
  if(!mounted) return;
  // 卡片挂载可能晚于接口返回(此刻 liveCardKey.currentContext 还是 null): 首帧后再同步一次,
  // 否则这一轮同步会直接 return, 之后只有滚动才会恢复预览
  WidgetsBinding.instance.addPostFrameCallback((_) => syncLivePlayState());
  // 卡片若已滚出视口则不播放
  syncLivePlayState();
  } catch (e) {
    // 直播间拉取/起播失败: 无论如何先放启动图, 不卡首屏(走普通首页, 无直播预览)
    if(kDebugMode) debugPrint('[live]首页直播间加载失败: $e');
    AppSplash.dismiss();
  } finally {
    _liveLoading = false;
  }
}

// 首页直播卡片消息/人数轮询: 每 15 秒拉一次 getRoomRecentMsg, 更新聊天飘屏与观看人数
// 首页直播卡片消息/观看数轮询: 每 15 秒拉一次 getRoomRecentMsg
// * 只在首页 tab 可见时才由 loadLiveRoom / _onHomeTabActive 调起;
//   切走 tab / 切后台 / dispose 都会 cancel, 离开首页后不再请求
void _startLiveMsgPolling(String sn) {
  if (sn.isEmpty) return;
  _liveMsgTimer?.cancel();
  _liveMsgTimer = Timer.periodic(const Duration(seconds: 15), (_) => _refreshLiveMsg(sn));
}

// 直播消息轮询开关: 只有「首页 tab 可见 且 人不在直播间里」时才轮询
// * 切到别的 tab / 进直播间 / 切后台都不轮: 否则离开首页后 getRoomRecentMsg 还在后台每 15s 请求一次
void _syncLiveMsgPollingByVisibility() {
  if (!mounted) return;
  if (!homeTabActive.value || livePreviewSuspended.value) {
    _liveMsgTimer?.cancel();
    _liveMsgTimer = null;
    return;
  }
  final String sn = '${liveRoom?['sn'] ?? ''}';
  if (sn.isNotEmpty) _startLiveMsgPolling(sn);
}

// 首页 tab 可见性变化: 离开首页停掉直播消息轮询, 回到首页(有直播间)再恢复
// * 首页被 KeepAliveWrapper 保活, 切 tab 不销毁, 只能靠这个信号停轮询
void _onHomeTabActive() => _syncLiveMsgPollingByVisibility();

void _refreshLiveMsg(String sn) async {
  if (!mounted || sn.isEmpty) return;
  try {
    final Map<String, dynamic> rm = await LiveApi.roomRecentMsg(sn);
    final dynamic rawList = rm['list'];
    final List<Map<String, dynamic>> list = rawList is List ? rawList.whereType<Map<String, dynamic>>().toList() : const <Map<String, dynamic>>[];
    final int rmOnline = int.tryParse('${rm['online'] ?? 0}') ?? 0;
    if (!mounted) return;
    setState(() {
      if (liveRoom == null) return;
      final Map<String, dynamic> next = <String, dynamic>{...liveRoom!};
      next['recentMsg'] = list;
      if (rmOnline > 0) next['online'] = rmOnline;
      liveRoom = next;
    });
  } catch (e) {
    if (kDebugMode) debugPrint('[live]首页消息轮询失败: $e');
  }
}

// 画面稳定一会儿再隐藏封面
// * 起播第一轮画面常常刚出来就被 Surface 重建打断(videoParams 变回 null、画面黑掉),
//   一有画面就隐藏封面, 观感是"封面 -> 画面一闪 -> 封面 -> 黑屏 -> 再出画面";
//   稳住 700ms 再隐藏, 观感就是干净的"封面 -> 画面"
// * 这 700ms 里画面又没了(被打断)就不隐藏, 等下一轮重新计时
// * 代价: 出画面的时刻比"一有帧就显示"晚 0.7s, 换来的是中间不闪
void _scheduleLiveCoverHide(String from) {
  if(!mounted) return;
  _liveStableTimer?.cancel();
  if(kDebugMode) debugPrint('[live]画面出现($from), 稳住 700ms 再隐藏封面');
  _liveStableTimer = Timer(const Duration(milliseconds: 700), () {
    _liveStableTimer = null;
    if(!mounted) return;
    if((livePlayer?.state.width ?? 0) <= 0) return;
    if(!liveFirstFrame.value) liveFirstFrame.value = true;
    // 首帧稳定 -> 显示视频, 并启动 playtime 倒计时(到点切回封面)
    if(!liveShowCover.value) return; // 已在显示视频(如重连后二次触发), 不重复起计时
    liveShowCover.value = false;
    _startLivePlaytimeCountdown();
    if(kDebugMode) debugPrint('[live]画面已稳定, 隐藏封面');
  });
}

// playtime 倒计时: 到点把预览画面切回封面并暂停解码(省 GPU/流量),
// 返回直播间 / 回前台时由 _resumeLivePreview 重新来一轮
void _startLivePlaytimeCountdown() {
  _livePlaytimeTimer?.cancel();
  _livePlaytimeTimer = null;
  if(_livePlaytime <= 0) return; // 0 = 不限制, 一直播
  _livePlaytimeTimer = Timer(Duration(seconds: _livePlaytime), () {
    _livePlaytimeTimer = null;
    if(!mounted) return;
    // 切回封面并暂停; Player/Video 实例保留, 用户返回时再 play
    liveShowCover.value = true;
    livePlayer?.pause();
  });
}

// 从直播间返回 / 回前台: 重新显示视频并再播 playtime 秒(若从未出过帧则交给通用逻辑)
void _resumeLivePreview() {
  if(!mounted || livePlayer == null) return;
  if(!liveFirstFrame.value) {
    syncLivePlayState();
    return;
  }
  liveShowCover.value = false;
  _startLivePlaytimeCountdown();
  if(!livePlayer!.state.playing) livePlayer!.play();
}

// 排障用(仅 debug): 起播后定时打印预览链路的关键状态, 区分"播放器没画面"和"画面出来了但 UI 没画出来"
// * 播放器层: playing / buffering / 视频宽高(有没有解码出画面)
// * 输出层:   textureId / rect / notifier(纹理有没有交给 Flutter)
// * UI 层:    卡片有没有挂载、尺寸多少、封面是不是还盖着
// * 打印 6 次(约 12s)后自动停, 覆盖一次起播 + 一次自动重连的完整过程
void _startLiveDiag() {
  if (!kDebugMode) return;
  _liveDiagTimer?.cancel();
  int tick = 0;
  _liveDiagTimer = Timer.periodic(const Duration(seconds: 2), (Timer timer) {
    tick += 1;
    if (!mounted) {
      timer.cancel();
      return;
    }
    final VideoController? c = liveVideoController;
    final Player? p = livePlayer;
    final RenderObject? obj = liveCardKey.currentContext?.findRenderObject();
    debugPrint('[live]巡检$tick'
        ' 播放器: playing=${p?.state.playing} buffering=${p?.state.buffering} 尺寸=${p?.state.width}x${p?.state.height}'
        ' | 输出: notifier=${c?.notifier.value != null} textureId=${c?.id.value} rect=${c?.rect.value}'
        ' | UI: 卡片挂载=${liveCardKey.currentContext != null} 卡片尺寸=${obj is RenderBox ? obj.size : null}'
        ' 封面隐藏=${liveFirstFrame.value} 显示封面=${liveShowCover.value}');
    if (tick >= 6) {
      timer.cancel();
      _liveDiagTimer = null;
    }
  });
}

// 直播预览播放状态: 卡片滚出视口自动暂停,滚回视口恢复播放
// * 进了直播间(livePreviewSuspended)一律不播: 那时候直播间那一路才是主角, 解码器留给它
void syncLivePlayState() {
  final Player? player = livePlayer;
  if(player == null) return;
  if(livePreviewSuspended.value && player.state.playing) {
    debugPrint('[index]已在直播间,暂停首页预览');
    player.pause();
    return;
  }
  if(livePreviewSuspended.value) return;
  final BuildContext? cardContext = liveCardKey.currentContext;
  if(cardContext == null) return;
  final RenderObject? cardObject = cardContext.findRenderObject();
  if(cardObject is! RenderBox || !cardObject.attached) return;
  // 用全局坐标求卡片矩形与视口矩形的交集,避免吸顶 AppBar 造成的偏移误差
  final RenderObject? viewObject = RenderAbstractViewport.of(cardObject);
  if(viewObject is! RenderBox || !viewObject.attached) return;
  final Rect cardRect = cardObject.localToGlobal(Offset.zero) & cardObject.size;
  final Rect viewRect = viewObject.localToGlobal(Offset.zero) & viewObject.size;
  final bool visible = cardRect.intersect(viewRect).height > 0;
  if(visible) {
    // 已因 playtime 切到封面(parked): 不自动恢复, 等用户离开再回来(_resumeLivePreview)才重播
    if(liveShowCover.value) return;
    if(!player.state.playing) {
      debugPrint('[index]直播卡片进入视口,恢复预览');
      player.play();
    }
  } else if(player.state.playing) {
    debugPrint('[index]直播卡片离开视口,暂停预览');
    player.pause();
  }
}

// 切后台: 暂停首页预览, 并记下"切走前是否在播"供回前台恢复
// * 后台期间 Surface 可能被系统回收, RTMP 会断流; 那种情况光 play() 救不回来,
//   所以回前台还要复查一次(见 _restoreLivePreviewAfterResume)
void _suspendLivePreviewForBackground() {
  final Player? player = livePlayer;
  if(player == null) return;
  _liveResumeTimer?.cancel();
  _liveResumeTimer = null;
  _livePlayingBeforeBackground = player.state.playing;
  if(player.state.playing) player.pause();
}

// 回到前台恢复预览: 先按卡片可见性 play(), 再复查一次, 没画面就重新起播
// * 时序: 刚 resumed 时 Surface 往往还没重建好, 立刻 play() 常常无效, 所以先等 600ms 再动,
//   再等 900ms 看画面有没有真的回来(playing + 有视频轨), 没有就交给 LiveReconnector 重连
// * 在直播间里切后台的场景不在这里处理: 那时首页预览本来就是挂起的(_livePlayingBeforeBackground=false)
void _restoreLivePreviewAfterResume() {
  if(!mounted) return;
  // 之前在播, 或已因 playtime 停在封面(都说明有可用预览) -> 回前台都重新来一轮
  if(!_livePlayingBeforeBackground && !liveFirstFrame.value) return;
  _liveResumeTimer?.cancel();
  _liveResumeTimer = Timer(const Duration(milliseconds: 600), () {
    if(!mounted) return;
    // 预览压根没起来过: 重走一次加载
    if(!liveFirstFrame.value && livePlayer == null) {
      unawaited(loadLiveRoom());
      return;
    }
    _resumeLivePreview();
    _liveResumeTimer = Timer(const Duration(milliseconds: 900), () {
      _liveResumeTimer = null;
      if(!mounted || livePreviewSuspended.value) return;
      final Player? player = livePlayer;
      final LiveReconnector? reconnector = liveReconnector;
      final String src = _livePlayingSrc;
      if(player == null || reconnector == null || src.isEmpty) {
        unawaited(loadLiveRoom());
        return;
      }
      final bool playing = player.state.playing;
      final bool hasVideo = (player.state.width ?? 0) > 0;
      if(playing && hasVideo) return;
      if(kDebugMode) {
        debugPrint('[live]回前台后预览未恢复(playing=$playing 视频轨=$hasVideo), 重新起播');
      }
      unawaited(reconnector.open(src, play: true));
    });
  });
}

// play=1: 加载完直播间后自动进入直播间(不展示静音预览卡片)
// * 每次从直播间返回首页 / 回到前台, 都会再自动跳(活动强引流)
// * 已在直播间(Get.currentRoute == '/live')时不重复跳, 避免叠加路由
void _autoEnterLiveRoom() {
  // 只"首次进入APP"跳一次: 已经自动进过就不再强制(退出直播间/回前台都不再跳)
  if(!_liveDirectPlay || _liveDirectPlayUsed || _liveAutoJumping || !mounted) return;
  if(Get.currentRoute == '/live') return;
  _liveDirectPlayUsed = true;
  _liveAutoJumping = true;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if(!mounted) { _liveAutoJumping = false; return; }
    if(Get.currentRoute == '/live') { _liveAutoJumping = false; return; }
    if(kDebugMode) debugPrint('[live]play=1, 首次进入APP自动进入直播间');
    // 先跳进直播间(入栈), 再关闭启动图: 淡出时栈顶已是 /live, 直接露出直播间而非首页
    Get.toNamed('/live', arguments: <String, dynamic>{
      'sn': liveText(const ['sn'], ''),
      'name': liveText(const ['name'], ''),
      'src': liveText(const ['push_link'], ''),
      'type': liveText(const ['type'], ''),
      'cover': liveCover,
    })?.then((dynamic _) {
      _liveAutoJumping = false;
      // 退出直播间后: 恢复首页直播卡片(可手动点进, 不再强制)
      // * 直接进房那次跳过了预览播放器与消息轮询, 这里重新 loadLiveRoom 补上;
      //   此时 _liveDirectPlayUsed 已为 true, loadLiveRoom 不会再走自动进房分支
      if(!mounted) return;
      setState(() => _liveDirectPlay = false);
      loadLiveRoom();
    });
    AppSplash.dismiss();
  });
}

// 进出直播间信号: 进直播间暂停预览, 回来按卡片可见性恢复(见 syncLivePlayState)
void _onLivePreviewSuspended() {
  if(!mounted) return;
  // 离开直播间(suspended 复位) -> 重新来一轮预览; 进入直播间 -> 暂停即可
  if(!livePreviewSuspended.value) _resumeLivePreview();
  else syncLivePlayState();
  // 同步直播消息轮询: 进直播间停(人已在看直播, 首页卡片飘屏没必要再刷), 出来再恢复
  _syncLiveMsgPollingByVisibility();
}

// 直播间字段取值(真实字段名待确认: 按候选键依次取,取不到用默认文案)
String liveText(List<String> keys, String fallback) {
  final Map<String, dynamic> room = liveRoom ?? const <String, dynamic>{};
  for(final String key in keys) {
    final String val = '${room[key] ?? ''}'.trim();
    if(val.isNotEmpty && val != 'null') return val;
  }
  return fallback;
}

// 直播间封面 feeds_img(相对路径补全域名,取不到返回空)
String get liveCover {
  final String cover = liveText(const ['feeds_img', 'cover', 'cover_img'], '');
  return cover.isEmpty ? '' : LiveApi.fixImage(cover);
}

// 直播间最近消息(首页 getRoomRecentMsg 拉取, 存于 liveRoom['recentMsg'])
List<Map<String, dynamic>> get liveRecentMsg {
  final dynamic raw = liveRoom?['recentMsg'];
  if (raw is! List) return const <Map<String, dynamic>>[];
  return raw.whereType<Map<String, dynamic>>().toList();
}

// 主播头像 anchor_img
String get liveAnchorImg {
  final String img = liveText(const ['anchor_img'], '');
  return img.isEmpty ? '' : LiveApi.fixImage(img);
}

// 副标题: 接口无 slogan 字段,有主播名时展示主播,否则用默认文案
String get liveSubtitle {
  final String anchor = liveText(const ['anchor_name'], '');
  return anchor.isEmpty ? '创新设计 享受品质生活' : '主播 $anchor';
}

// 直播卡片背景: 有封面用封面,否则用渐变兜底
Widget liveBg() {
  final BoxDecoration decoration = BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF7A1418), Color(0xFF3A0708)],
    ),
  );
  if (liveCover.isEmpty) {
    // 排查用: 接口没给封面就只能是渐变兜底(看到"一片背景色"时先看这行)
    if(kDebugMode) debugPrint('[index]直播封面为空(用渐变兜底): liveRoom=$liveRoom');
    return Container(decoration: decoration);
  }
  return CachedNetworkImage(
    imageUrl: liveCover,
    // 限制解码尺寸(卡片宽约 200 逻辑像素,高清屏按 3x 折算)
    memCacheWidth: 720,
    fit: BoxFit.cover,
    placeholder: (BuildContext context, String url) => Container(decoration: decoration),
    errorWidget: (BuildContext context, String url, Object error) {
      // 排查用: 地址拼错 / 防盗链(403) / 证书问题都会走到这里, 表现就是只剩背景色
      if(kDebugMode) debugPrint('[index]直播封面加载失败: $url -> $error');
      return Container(decoration: decoration);
    },
  );
}

@override
void initState() {
  super.initState();
  // 推送初始化 + 通知授权: 等首页首帧渲染完成后再做。
  // 阿里云推送 init / 厂商通道注册 / 本地通知通道创建 / 通知权限申请
  // 在华为/鸿蒙上都会触发「是否允许发送通知」系统弹窗, 统一延到这里,
  // 保证弹窗一定出现在「用户同意隐私政策并进入首页」之后。
  WidgetsBinding.instance.addPostFrameCallback((_) {
    PushService.to.init();
  });
  // 首页商品列表默认排版跟随 /api/config/init 的 goods_format:
  // "1"=单排一个商品(横向单列, 默认); 其余取值(如 "2")=双列瀑布流
  // * config 可能在首屏渲染后才返回, 故用 ever 监听而非一次性读取
  // * 仅首次应用, 之后以用户手动切换布局为准
  _applyGoodsFormat(AppConfig.to.config);
  _goodsFormatWorker = ever(AppConfig.to.data, (_) => _applyGoodsFormat(AppConfig.to.config));
  // goods_list_config(商品列表字段开关)也是 config 返回后才到位: 到了就重建一次商品卡片
  // * 首屏渲染时配置还没回, 先按默认(金额/划线价/已售显示)渲染, 配置回来再按配置收敛
  _goodsListCfgWorker = ever(AppConfig.to.data, (_) {
    if (!mounted) return;
    if (AppConfig.to.config.containsKey('goods_list_config')) setState(() {});
  });
  // 首页板块开关(is_self 等)同理: 首屏渲染时配置可能还没回来, 到了就重建一次,
  // 否则自营板块会一直停留在「默认显示」的状态, 后台关掉也不生效
  _homeSectionCfgWorker = ever(AppConfig.to.data, (_) {
    if (mounted) setState(() {});
  });
  scrollController.addListener(_onScroll);

  // 预拉「我的」页首屏数据(启动时已拉过就跳过, 幂等): 进「我的」时首帧就有内容
  MyPreload.start();

  // 已登录但会员信息为空(启动时拉取失败): 补拉一次, 避免门店绑定状态拿不到还显示"去绑定门店"
  if (Get.isRegistered<AuthStore>() && AuthStore.to.isLogin && AuthStore.to.memberInfo.isEmpty) {
    AuthStore.to.loadMemberInfo();
  }

  // 初始化加载(首屏 = 一次完整刷新: 商品列表 + 轮播/金刚区 + 分类 + 直播 + 秒杀)
  // * 启动图关闭交给 loadLiveRoom 把关: play=1 先跳进直播间再关(不露首页), 其余起播前关
  handleRefresh();
  // 购物车数量(搜索栏角标)
  loadCartCount();
  // 热搜词(搜索框内轮播展示)
  loadHotSearchWords();
  // 秒杀倒计时(每秒局部刷新)
  seckillTimer = Timer.periodic(const Duration(seconds: 1), (_) => _tickSeckill());

  // 监听 App 生命周期: iOS 首次网络授权后 resumed 触发首页重试
  WidgetsBinding.instance.addObserver(this);

  // 进出直播间: 进直播间暂停首页预览(把硬解码器让给直播间), 离开直播间再按可见性恢复
  livePreviewSuspended.addListener(_onLivePreviewSuspended);
  // 首页 tab 可见性: 切到别的 tab 就停直播消息轮询, 回来再恢复
  homeTabActive.addListener(_onHomeTabActive);

  // 监听网络可用性: 网络从无到有时重刷首页(监听授权后网络真正可用)
  try {
    _connectivitySub = Connectivity().onConnectivityChanged.listen(_onConnectivityChanged);
  } catch (e) {
    debugPrint('[index] 网络监听注册异常: $e');
  }
  }

  // 商品列表字段开关(来自 /api/config/init 的 goods_list_config)
  // * price=1 显示金额 / market_price=1 显示划线价 / stock=1 显示库存 / sale_num=1 显示已售
  // * 配置未到位前: 金额/划线价/已售按原样显示(兜底 true), 库存默认不显示(兜底 false)
  bool get _cfgGoodsShowPrice => _goodsCfgFlag('price');
  bool get _cfgGoodsShowMarketPrice => _goodsCfgFlag('market_price');
  bool get _cfgGoodsShowStock => _goodsCfgFlag('stock', fallback: false);
  bool get _cfgGoodsShowSaleNum => _goodsCfgFlag('sale_num');

  bool _goodsCfgFlag(String key, {bool fallback = true}) {
    final dynamic raw = AppConfig.to.get('goods_list_config');
    if (raw is! Map || !raw.containsKey(key)) return fallback;
    final String v = '${raw[key]}'.trim().toLowerCase();
    if (v == '1' || v == 'true') return true;
    if (v == '0' || v == 'false' || v.isEmpty) return false;
    return fallback;
  }

  // 根据 /api/config/init 的 goods_format 设置首页商品列表默认排版(仅首次应用)
  // "1"=单排一个商品(横向单列); 其余取值(如 "2")=双列瀑布流
  // * 仅首次: 之后以用户在切换布局按钮上的手动选择为准
  void _applyGoodsFormat(Map<String, dynamic> cfg) {
    if (_goodsFormatApplied) return;
    if (!cfg.containsKey('goods_format')) return; // 配置尚未拉到
    _goodsFormatApplied = true;
    if ('${cfg['goods_format']}' != '1') {
      if (!mounted) return;
      setState(() {
        isHorizontalList = false;
        // 布局变了: 作废吸顶 / 未吸顶两份 header 缓存(复用旧子树会让切换图标不更新)
        _stickyTabsHeader = null;
        _normalTabsHeader = null;
      });
    }
  }

  // 拼多多渠道 tab: /pdd/api/goods/recommendType
  // * 返回 list(channel_type / name) 与 default, 直接作为首页分类吸顶条
  // * currentCategoryId 复用为 channel_type; 下拉刷新时保留用户当前选中的渠道
  Future<void> loadPddChannels() async {
    try {
      final Map<String, dynamic> res = await PddApi.recommendType();
      final List list = res['list'] as List? ?? const <dynamic>[];
      if (list.isEmpty || !mounted) return;
      final List<Map<String, dynamic>> channels = <Map<String, dynamic>>[];
      for (final dynamic e in list) {
        if (e is! Map) continue;
        final int type = int.tryParse('${e['channel_type'] ?? ''}') ?? 0;
        final String name = '${e['name'] ?? ''}'.trim();
        if (type > 0 && name.isNotEmpty) {
          channels.add(<String, dynamic>{'channel_type': type, 'name': name});
        }
      }
      if (channels.isEmpty) return;
      final List<String> tabs = channels.map((Map<String, dynamic> e) => '${e['name']}').toList();
      final int defaultType = int.tryParse('${res['default'] ?? ''}') ?? channels.first['channel_type'] as int;
      final bool selectedValid = channels.any((Map<String, dynamic> e) => e['channel_type'] == currentCategoryId);
      final int selectedType = selectedValid ? currentCategoryId : defaultType;
      if (tabs.join('|') == tabList.join('|') && selectedType == currentCategoryId) return;
      setState(() {
        pddChannels = channels;
        tabList = tabs;
        currentCategoryId = selectedType;
        // tab 内容变了: 作废吸顶 header 缓存, 否则 TabBar 还是旧的 tabs
        _stickyTabsHeader = null;
        _normalTabsHeader = null;
      });
    } catch (e) {
      debugPrint('[index]拼多多渠道加载失败: $e');
    }
  }

  // 首页 tab 分类: 取一级分类树(/api/goodscategory/tree)
  // * 第一个 tab 固定「推荐」(对应首页瀑布流), 后面接接口返回的分类
  // * 接口失败/为空时不显示分类吸顶条(首页仍是完整的推荐瀑布流), 不内置兜底分类
  Future<void> loadCategory() async {
    try {
      final List<Map<String, dynamic>> list = await GoodsApi.categoryTree();
      if (!mounted || list.isEmpty) return;
      final List<String> tabs = <String>['推荐'];
      for (final Map<String, dynamic> item in list) {
        final String name = '${item['category_name'] ?? ''}'.trim();
        if (name.isNotEmpty) tabs.add(name);
      }
      if (tabs.length < 2) return;
      // 分类没变(下拉刷新时每次都会重拉): 不要重建 TabBar
      // * 重建会回到第一个 tab(推荐), 而商品列表还停在当前分类, 观感就是"高亮推荐 + 内容是别的分类"
      if (tabs.join('|') == tabList.join('|')) return;
      setState(() {
        categoryList = list;
        tabList = tabs;
        // tab 内容变了: 作废吸顶 header 缓存,否则 TabBar 还是旧的 tabs
        _stickyTabsHeader = null;
        _normalTabsHeader = null;
        // 控制器由外层 DefaultTabController(length: tabList.length) 托管,
        // tabList 一变,其 length 自动跟随,无需手动重建/释放
      });
    } catch (_) {
      // 分类加载失败保留默认 tab
    }
  }

  /// 首页聚合配置: /api/index/index 的 banner_info / nav_info / popup_info
  Future<void> loadIndexConfig() async {
    try {
      final Map<String, dynamic> data = await IndexApi.index();
      if (!mounted) return;
      setState(() {
        bannerList = (data['banner_info'] as List? ?? const []).toList();
        navList = (data['nav_info'] as List? ?? const []).toList();
        liveTopInfo = (data['live_top_info'] as List? ?? const []).toList();
        liveBottomInfo = (data['live_bottom_info'] as List? ?? const []).toList();
        popupInfo = data['popup_info'] is Map
            ? Map<String, dynamic>.from(data['popup_info'] as Map)
            : <String, dynamic>{};
      });
      // 轮播图拿到数据后启动自动播放(数量 <2 时不转)
      _startBannerAutoPlay();
      // 弹窗: 仅首次进入弹一次
      if (!_popupShown &&
          popupInfo.isNotEmpty &&
          '${popupInfo['state']}' == '1' &&
          '${popupInfo['adv_image'] ?? ''}'.isNotEmpty) {
        _showPopupAd();
      }
    } catch (e) {
      debugPrint('[index]首页配置加载失败: $e');
    }
  }

  /// 直播板块上/下广告(live_top_info / live_bottom_info)
  /// * 不轮播, 多张直接上下排列; adv_url 非空时点击按统一跳转入口跳(外链浏览器 / 内部路由带参)
  Widget _buildLiveAds(List ads) {
    if (ads.isEmpty) return const SizedBox.shrink();
    // 与直播板块同款白卡圆角, 多张图上下堆叠
    return Container(
      margin: EdgeInsets.fromLTRB(10.0, 0.0, 10.0, 10.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.0),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: ads.map<Widget>((dynamic item) {
          final Map<String, dynamic> ad = item is Map
              ? item.cast<String, dynamic>()
              : <String, dynamic>{};
          final String image = '${ad['adv_image'] ?? ''}'.trim();
          final String url = '${ad['adv_url'] ?? ''}'.trim();
          if (image.isEmpty) return const SizedBox.shrink();
          final Widget img = CachedNetworkImage(
            imageUrl: image,
            width: double.infinity,
            fit: BoxFit.cover,
            placeholder: (BuildContext c, String u) =>
                Container(height: 90.0, color: const Color(0xFFF2F2F2)),
            errorWidget: (BuildContext c, String u, Object e) =>
                Container(height: 90.0, color: const Color(0xFFF2F2F2)),
          );
          // adv_url 非空: 点击按统一跳转入口处理(外链浏览器 / 内部路由带参)
          if (url.isEmpty) return img;
          return GestureDetector(
            onTap: () => Utils.openAppLink(url),
            child: img,
          );
        }).toList(),
      ),
    );
  }

  /// 购物车商品数量(用于搜索栏购物车角标)
  Future<void> loadCartCount() async {
    try {
      final int total = await CartApi.count();
      if (!mounted) return;
      setState(() => cartCount = total);
    } catch (e) {
      debugPrint('[index]购物车数量加载失败: $e');
    }
  }

  /// 启动弹窗广告
  void _showPopupAd() {
    _popupShown = true;
    Future.delayed(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      final String img = '${popupInfo['adv_image'] ?? ''}';
      showDialog(
        context: context,
        barrierColor: Colors.black54,
        barrierDismissible: true,
        builder: (BuildContext ctx) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              GestureDetector(
                onTap: () {
                  Navigator.of(ctx).pop();
                  _handleNavUrl('${popupInfo['adv_url'] ?? ''}');
                },
                child: CachedNetworkImage(
                  imageUrl: img,
                  width: 300.0,
                  fit: BoxFit.contain,
                  placeholder: (BuildContext c, String u) => const SizedBox.shrink(),
                ),
              ),
              const SizedBox(height: 16.0),
              GestureDetector(
                onTap: () => Navigator.of(ctx).pop(),
                child: Container(
                  width: 36.0,
                  height: 36.0,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, color: Colors.black54, size: 22.0),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  /// 解析 nav_url / adv_url(JSON 字符串) 中的 name 跳转到对应页面
  /// * 统一走 Utils.openAppLink(与首页广告位同一套跳转协议)
  void _handleNavUrl(String navUrlJson) => Utils.openAppLink(navUrlJson);

  // 首页限时秒杀板块: 取当前(或最近一场)场次的前 10 个商品
  Future<void> loadSeckill() async {
    try {
      final Map<String, dynamic> res = await SeckillApi.timeList();
      final List<SeckillTime> times = (res['list'] as List? ?? const []).cast<SeckillTime>();
      // 接口返回空场次(无进行中/即将开始的秒杀)时, 也要刷新 UI 并清空板块,
      // 不再静默 return 保留上一轮(首屏)的旧数据, 否则会出现"下拉刷新但秒杀没更新"的错觉
      if (times.isEmpty) {
        if (mounted) {
          setState(() {
            seckillTime = null;
            seckillGoods = const [];
          });
        }
        return;
      }
      final int timestamp = int.tryParse('${res['timestamp'] ?? 0}') ?? 0;
      final DateTime serverTime = timestamp > 0
          ? DateTime.fromMillisecondsSinceEpoch(timestamp * 1000)
          : DateTime.now();
      seckillServerSeconds = serverTime.hour * 3600 + serverTime.minute * 60 + serverTime.second;
      seckillSyncedAt = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      // 优先展示进行中的场次,其次即将开始的场次
      SeckillTime time = times.first;
      for (final SeckillTime t in times) {
        if (t.isNow(seckillServerSeconds)) {
          time = t;
          break;
        }
      }
      // 用 lists(不分页) —— page 接口会漏商品且 goods_stock 返回负值
      final List<Map<String, dynamic>> goods = await SeckillApi.goodsList(
        seckillTimeId: time.id,
        type: time.type,
      );
      if (!mounted) return;
      setState(() {
        seckillTime = time;
        seckillGoods = goods.take(10).toList();
      });
      _tickSeckill();
    } catch (e) {
      // 秒杀板块加载失败不阻塞首页(下拉刷新时这里失败,板块会保留上一次的数据)
      debugPrint('[index]秒杀板块加载失败: $e');
    }
  }

  // 秒杀倒计时: 每秒更新剩余秒数(只对时一次,之后按本机时间推算)
  void _tickSeckill() {
    final SeckillTime? time = seckillTime;
    if (time == null) return;
    final int now = seckillServerSeconds + (DateTime.now().millisecondsSinceEpoch ~/ 1000 - seckillSyncedAt);
    seckillStatus = time.statusOf(now);
    final int remain = seckillStatus == 1 ? time.endTime - now : time.remainSeconds(now);
    seckillRemain.value = remain < 0 ? 0 : remain;
  }

  // 秒杀倒计时文案(距结束 / 距开场)
  Widget _buildSeckillCountDown(int remain) {
    final String tip = seckillStatus == 1 ? '距结束' : (seckillStatus == 0 ? '已结束' : '距开场');
    final int h = remain ~/ 3600;
    final int m = (remain % 3600) ~/ 60;
    final int s = remain % 60;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: Color(0xFFFFEFEF),
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tip, style: TextStyle(color: Color(0xFFFF2C55), fontSize: 13.0, fontWeight: FontWeight.w600)),
          if (seckillStatus != 0) ...[
            SizedBox(width: 5.0),
            Text(_two(h), style: TextStyle(color: Color(0xFFFF2C55), fontSize: 13.0, fontWeight: FontWeight.w700, fontFamily: 'Arial')),
            Text(':', style: TextStyle(color: Color(0xFFFF2C55), fontSize: 13.0)),
            Text(_two(m), style: TextStyle(color: Color(0xFFFF2C55), fontSize: 13.0, fontWeight: FontWeight.w700, fontFamily: 'Arial')),
            Text(':', style: TextStyle(color: Color(0xFFFF2C55), fontSize: 13.0)),
            Text(_two(s), style: TextStyle(color: Color(0xFFFF2C55), fontSize: 13.0, fontWeight: FontWeight.w700, fontFamily: 'Arial')),
          ],
        ],
      ),
    );
  }

  String _two(int v) => v < 10 ? '0$v' : '$v';

  /// 热搜词(/api/goods/hotSearchWords): 拉到后在搜索框内轮播展示
  /// * 接口异常 / 返回为空时保持默认占位文案("请输入关键字搜索"), 不展示热搜
  Future<void> loadHotSearchWords() async {
    final List<String> words = await GoodsApi.hotSearchWords();
    if (!mounted || words.isEmpty) return;
    setState(() {
      hotWords = words;
      hotWordIndex = 0;
    });
    _startHotWordTimer();
  }

  /// 轮播图自动播放: 每 4 秒翻一页; 仅 2 页以上才转, 否则没必要
  void _startBannerAutoPlay() {
    _bannerTimer?.cancel();
    _bannerTimer = null;
    if (bannerList.length < 2) return;
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || bannerList.isEmpty) return;
      final int cur = bannerController.page?.round() ?? 0;
      bannerController.animateToPage(
        (cur + 1) % bannerList.length,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    });
  }

  /// 热搜词轮播: 每 10s 换一个(只有一个词时没必要轮播)
  void _startHotWordTimer() {
    _hotWordTimer?.cancel();
    if (hotWords.length < 2) return;
    _hotWordTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted || hotWords.isEmpty) return;
      setState(() => hotWordIndex = (hotWordIndex + 1) % hotWords.length);
    });
  }

  /// 当前搜索框内展示的热搜词(无热搜时回退默认占位文案)
  String get _hotWordText =>
      hotWords.isEmpty ? '请输入关键字搜索' : hotWords[hotWordIndex % hotWords.length];

  // 秒杀商品卡(首页板块): 图 + 标题 + 秒杀价 + 原价
  Widget _buildSeckillItem(Map<String, dynamic> item) {
    final String image = '${item['image'] ?? ''}';
    final num seckillPrice = item['seckillPrice'] as num? ?? 0;
    final num price = item['price'] as num? ?? 0;
    final int stock = (item['stock'] as num? ?? 0).toInt();
    return GestureDetector(
      onTap: () => Get.toNamed('/seckill/detail', arguments: <String, dynamic>{'seckillId': item['id']}),
      child: SizedBox(
        width: 104.0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8.0),
                  child: image.isEmpty
                    ? Container(
                        width: 104.0,
                        height: 104.0,
                        color: Colors.grey[100],
                        alignment: Alignment.center,
                        child: Icon(Icons.image_outlined, color: Colors.grey[300], size: 26.0),
                      )
                    : CachedNetworkImage(
                        imageUrl: image,
                        // 限制解码尺寸(104 逻辑像素小图)
                        memCacheWidth: 320,
                        width: 104.0,
                        height: 104.0,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(width: 104.0, height: 104.0, color: Colors.grey[100]),
                        errorWidget: (context, url, error) => Container(
                          width: 104.0,
                          height: 104.0,
                          color: Colors.grey[100],
                          alignment: Alignment.center,
                          child: Icon(Icons.image_outlined, color: Colors.grey[300], size: 26.0),
                        ),
                      ),
                ),
                if (stock <= 0)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(110),
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                      alignment: Alignment.center,
                      child: Text('已抢完', style: TextStyle(color: Colors.white, fontSize: 12.0)),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 5.0),
            // 标题字号与首页商品列表卡片统一(15sp): 两个板块标题看起来一致
            Text(
              '${item['title'] ?? ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 15.0, height: 1.2, color: Colors.black87),
            ),
            SizedBox(height: 2.0),
            // 价格行: 卡片只有 104px 宽, 两个价格都包 Flexible + 省略号
            // * 正常长度按自身宽度渲染不压缩; 长原价 / Arial 回退成宽字形时省略而不是撑爆右侧
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('¥', style: TextStyle(color: Color(0xFFFF2C55), fontSize: 10.0)),
                Flexible(
                  child: Text(
                    seckillPrice.toStringAsFixed(2),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Color(0xFFFF2C55), fontSize: 15.0, fontWeight: FontWeight.bold, fontFamily: 'Arial'),
                  ),
                ),
                if (price > seckillPrice) ...[
                  SizedBox(width: 4.0),
                  Flexible(
                    child: Text(
                      '¥${price.toStringAsFixed(2)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.grey, fontSize: 10.0, decoration: TextDecoration.lineThrough),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 拼多多风格商品卡片(双列瀑布流): 大图 + 券额角标 + 券后价大字 + 原价划线 + 已售
  Widget _buildPddCard(dynamic item) {
    final num price = (item['price'] as num?) ?? 0;
    final num marketPrice = (item['marketPrice'] as num?) ?? 0;
    final num couponMoney = (item['couponMoney'] as num?) ?? 0;
    final String saleNum = '${item['saleNum'] ?? ''}';
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openPddGoodsDetail(item),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Stack(
              children: <Widget>[
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(10.0)),
                  child: CachedNetworkImage(
                    imageUrl: '${item['image'] ?? ''}',
                    memCacheWidth: 540,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (BuildContext context, String url) => Container(
                      height: 170.0,
                      color: const Color(0xFFEEEEEE),
                    ),
                    errorWidget: (BuildContext context, String url, Object error) => Container(
                      height: 170.0,
                      color: const Color(0xFFEEEEEE),
                      alignment: Alignment.center,
                      child: const Icon(Icons.broken_image_outlined, color: Colors.grey, size: 30.0),
                    ),
                  ),
                ),
                if (couponMoney > 0)
                  Positioned(
                    left: 6.0,
                    top: 6.0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF2C55),
                        borderRadius: BorderRadius.circular(4.0),
                      ),
                      child: Text(
                        '券¥${couponMoney.toStringAsFixed(2)}',
                        style: const TextStyle(color: Colors.white, fontSize: 10.0, height: 1.2),
                      ),
                    ),
                  ),
              ],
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
                            style: const TextStyle(color: Color(0xFFFF2C55), fontSize: 12.0, fontWeight: FontWeight.w700, fontFamily: 'Arial'),
                            children: <TextSpan>[
                              const TextSpan(text: '¥'),
                              TextSpan(text: price.toStringAsFixed(2), style: const TextStyle(fontSize: 18.0)),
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

  // 吸顶 tab 板块: 始终占 45 高
  // * 未吸顶时也不再隐藏(之前返回 0 高度,导致不滚动到顶就看不到分类、且要滚过商品才吸顶),
  //   现在在流里就显示,滚到顶部时吸顶固定,出现更早
  Widget _buildStickyTabs(bool sticky, int selectedIndex) {
    return SliverPersistentHeader(
      // tab 内容 / 列表布局变化时换 key 强制重建 header
      // * CustomStickyHeader.shouldRebuild 只比高度(吸顶/普通两个 header 都是 45), 恒为 false,
      //   不换 key 就会一直复用首次构建的旧 TabBar(旧 tabs / 旧的布局切换图标),点了没反应
      // * 分类接口返回后 DefaultTabController 的 length 变成新值, 而 TabBar 还是旧 tabs,
      //   于是断言 "Controller's length property (13) does not match the number of tabs (11)"
      key: ValueKey<String>('${tabList.join('|')}#${isHorizontalList ? 'h' : 'g'}#${AppConfig.to.isPinduoduo ? 'p$selectedIndex' : 'n'}'),
      pinned: true,
      delegate: CustomStickyHeader(
        child: PreferredSize(
          preferredSize: const Size.fromHeight(45.0),
          child: Container(
            color: Color(0xFFFCF7EE),
            height: 45.0,
            child: Row(
              children: [
                Expanded(
                  child: TabBar(
                    // 点击分类 tab: 拉取该分类下的商品(PDD 模式走渠道接口)
                    onTap: _onTabTap,
                    tabs: AppConfig.to.isPinduoduo
                        ? List<Widget>.generate(tabList.length, (int i) {
                            final bool selected = i == selectedIndex;
                            return Tab(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 5.0),
                                decoration: BoxDecoration(
                                  color: selected ? const Color(0xFFFFE9ED) : Colors.transparent,
                                  borderRadius: BorderRadius.circular(16.0),
                                ),
                                child: Text(
                                  tabList[i],
                                  style: TextStyle(
                                    fontSize: 14.0,
                                    fontFamily: 'Microsoft YaHei',
                                    color: selected ? const Color(0xFFFF2C55) : Colors.grey.shade700,
                                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                                  ),
                                ),
                              ),
                            );
                          })
                        : tabList.map((String v) => Tab(text: v)).toList(),
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    overlayColor: WidgetStateProperty.all(Colors.transparent),
                    unselectedLabelColor: AppConfig.to.isPinduoduo ? Colors.grey.shade700 : Colors.black87,
                    labelColor: const Color(0xFFFF2C55),
                    indicatorColor: const Color(0xFFFF2C55),
                    // PDD 模式用背景药丸表示选中, 不再画下划线; 普通模式保留原下划线
                    indicator: AppConfig.to.isPinduoduo ? const BoxDecoration() : null,
                    indicatorSize: AppConfig.to.isPinduoduo ? TabBarIndicatorSize.label : TabBarIndicatorSize.tab,
                    indicatorWeight: AppConfig.to.isPinduoduo ? 3.0 : 2.0,
                    unselectedLabelStyle: const TextStyle(fontSize: 15.0, fontFamily: 'Microsoft YaHei'),
                    labelStyle: const TextStyle(fontSize: 15.0, fontFamily: 'Microsoft YaHei', fontWeight: FontWeight.w700),
                    dividerHeight: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 10.0),
                    labelPadding: EdgeInsets.symmetric(horizontal: AppConfig.to.isPinduoduo ? 2.0 : 10.0),
                    indicatorPadding: AppConfig.to.isPinduoduo
                        ? const EdgeInsets.symmetric(horizontal: 10.0, vertical: 3.0)
                        : const EdgeInsets.symmetric(horizontal: 15.0, vertical: 5.0),
                  ),
                ),
                // 布局切换按钮(Pdd 模式固定双列, 不显示; 专区入口改为右侧悬浮胶囊)
                if (!AppConfig.to.isPinduoduo)
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        isHorizontalList = !isHorizontalList;
                        // 布局变了: 作废吸顶 / 未吸顶两份 header 缓存
                        // * 不清除的话 SliverLayoutBuilder 会复用缓存的旧子树,
                        //   两处分类栏右边的切换图标都不会跟着变(列表样式已切换,图标还是旧的)
                        _stickyTabsHeader = null;
                        _normalTabsHeader = null;
                      });
                    },
                    child: Container(
                      width: 44.0,
                      alignment: Alignment.center,
                      child: isHorizontalList
                          // 单列(一个)态: 显示 shu.png 竖排列表图标(点击切到双列)
                          ? Image.asset(
                              'assets/images/shu.png',
                              width: 22.0,
                              height: 22.0,
                              fit: BoxFit.contain,
                            )
                          // 双列(二个)态: 显示 heng.png 图标
                          : Image.asset(
                              'assets/images/heng.png',
                              width: 22.0,
                              height: 22.0,
                              fit: BoxFit.contain,
                            ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 金刚区: 后端 nav_info 渲染(图片图标 + 名称 + 点击跳转), 每页 5 个翻页
  // 金刚区: 后端 nav_info 渲染(图片图标 + 名称 + 点击跳转), 每页 4 个翻页
  Widget _buildNavGrid() {
    return PageView.builder(
      controller: pageController,
      itemCount: (navList.length / 4).ceil(),
      itemBuilder: (BuildContext context, int index) {
        final int start = index * 4;
        final int end = min(start + 4, navList.length);
        final List group = navList.sublist(start, end);
        return GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisExtent: 94.0,
            crossAxisSpacing: 0.0,
            mainAxisSpacing: 12.0,
          ),
          itemCount: group.length,
          itemBuilder: (BuildContext context, int i) {
            final Map<String, dynamic> n = group[i] as Map<String, dynamic>;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _handleNavUrl('${n['nav_url'] ?? ''}'),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10.0),
                alignment: Alignment.center,
                child: Column(
                  spacing: 4.0,
                  children: [
                    CachedNetworkImage(
                      imageUrl: '${n['nav_image'] ?? ''}',
                      width: 48.0,
                      height: 48.0,
                      fit: BoxFit.contain,
                      placeholder: (BuildContext c, String u) => const SizedBox.shrink(),
                      errorWidget: (BuildContext c, String u, Object e) =>
                          const Icon(Icons.image, size: 48.0, color: Colors.grey),
                    ),
                    Text('${n['nav_name'] ?? ''}', style: const TextStyle(fontSize: 13.0, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    livePreviewSuspended.removeListener(_onLivePreviewSuspended);
    homeTabActive.removeListener(_onHomeTabActive);
    _resumeRetryTimer?.cancel();
    _liveResumeTimer?.cancel();
    _connectivitySub?.cancel();
    _goodsFormatWorker?.dispose();
    _goodsListCfgWorker?.dispose();
    _homeSectionCfgWorker?.dispose();
    _hotWordTimer?.cancel();
    _bannerTimer?.cancel();
    scrollController.dispose();
    seckillTimer?.cancel();
    liveScrollIdleTimer?.cancel();
    _liveStableTimer?.cancel();
    _liveDiagTimer?.cancel();
    _liveMsgTimer?.cancel();
    _livePlaytimeTimer?.cancel();
    liveReconnector?.dispose();
    livePlayer?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _tryReloadOnResume();
      // 回到前台: 把切后台时暂停的直播预览恢复回来(流断了还会重新起播)
      _restoreLivePreviewAfterResume();
      // 回到前台: 按可见性恢复直播消息轮询
      _syncLiveMsgPollingByVisibility();
      return;
    }
    // 切后台/失去焦点: 先暂停预览(后台继续解码既耗电, RTMP 也常被系统掐断)
    _suspendLivePreviewForBackground();
    // 切后台: 同时停掉直播消息轮询, 后台不要再请求 getRoomRecentMsg
    _liveMsgTimer?.cancel();
    _liveMsgTimer = null;
  }

  /// 网络可用性变化: 仅在「无网络 -> 有网络」跳变时重刷首页
  void _onConnectivityChanged(List<ConnectivityResult> results) {
    if (results.isEmpty) return;
    final ConnectivityResult current = results.first;
    final ConnectivityResult? last = _lastConnectivity;
    _lastConnectivity = current;
    // 首次回调只是把当前网络状态同步过来(插件一注册就会推一次), 不是"网络从无到有", 不能触发重刷
    // * 之前首启就会误判成网络恢复 -> 多刷一整轮首页(每个接口都重复一遍)
    if (last == null) return;
    // 状态未变化则跳过(避免重复触发)
    if (last == current) return;
    if (current == ConnectivityResult.none) return;
    debugPrint('[index] 网络恢复($current), 触发首页重刷');
    _tryReloadOnResume();
  }

  /// iOS 首次安装: 网络授权弹窗后 App resumed, 若首页关键数据仍为空则自动重试
  void _tryReloadOnResume() {
    if (!mounted) return;
    // 数据已就绪则不再重试
    if (dataList.isNotEmpty && bannerList.isNotEmpty && categoryList.isNotEmpty) return;
    if (_resumeRetryCount >= _maxResumeRetries) return;
    _resumeRetryTimer?.cancel();
    _resumeRetryTimer = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      // 500ms 后再次检查, 防止在途请求已返回
      if (dataList.isNotEmpty && bannerList.isNotEmpty && categoryList.isNotEmpty) return;
      // 首屏请求还在途就别再发一轮: 500ms 时接口通常还没回来, 之前这里必然多刷一整轮
      // * 只有真的失败了(请求都已结束且数据仍为空)才重试
      if (isLoading || isRefreshing) {
        debugPrint('[index] 首屏请求仍在途, 跳过本次重试');
        return;
      }
      _resumeRetryCount += 1;
      debugPrint('[index] 生命周期 resumed, 首页数据为空, 触发第 $_resumeRetryCount 次重试');
      // handleRefresh 内部已包含 商品列表/轮播/金刚区/分类/直播/秒杀, 这里不要再单独调一次
      handleRefresh();
      loadCartCount();
    });
  }

  @override
  Widget build(BuildContext context) {
    // 页面级 loading: 首屏/切换分类时,列表尚无数据,用全屏 loading 覆盖内容区
    final bool showPageLoading = firstLoad && dataList.isEmpty;

    return Scaffold(
    backgroundColor: Color(0xFFFCF7EE),
    // 左下角 AI 客服入口与列表同层: 用 Stack 叠在内容之上,不占列表高度、不随滚动
    body: Stack(
      children: <Widget>[
    ScrollConfiguration(
      behavior: CustomScrollBehavior().copyWith(scrollbars: false),
      child: RefreshIndicator(
        backgroundColor: Color(0xFFFCF7EE),
        color: Color(0xFFFF2C55),
        displacement: 10.0,
        onRefresh: handleRefresh,
        child: DefaultTabController(
          // 分类未返回时 tabList 为空, 先按 1 占位(TabController 长度不能为 0); 此时也不会渲染 TabBar
          length: tabList.isEmpty ? 1 : tabList.length,
          child: CustomScrollView(
          controller: scrollController,
          slivers: [
            SliverAppBar(
              // 顶部板块渐变: backgroundColor 只吃纯色,渐变要放到 flexibleSpace(铺在 title 背后)
              backgroundColor: Colors.transparent,
              // 顶部比页面底色(#FCF7EE)暖一档,往下渐变回底色,
              // 滚动时与下方内容同色衔接,不会出现色块断层
              // * 用 SizedBox.expand 撑满: AppBar 里 flexibleSpace 拿到的是 loose 约束,
              //   直接放 DecoratedBox 会塌成 0 高度
              flexibleSpace: const SizedBox.expand(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      // 顶部暖橙黄 -> 中间过渡 -> 页面底色: 顶部加深、浓色占比更大,
                      // 渐变更明显; 最后仍收到底色,滚动时和下方内容同色衔接
                      colors: <Color>[Color(0xFFF3B35E), Color(0xFFFBE3BE), Color(0xFFFCF7EE)],
                      stops: <double>[0.0, 0.5, 1.0],
                    ),
                  ),
                ),
              ),
              foregroundColor: Colors.black87,
              pinned: true,
              toolbarHeight: 94.0,
              elevation: 0,
              scrolledUnderElevation: 0,
              shadowColor: Colors.transparent,
              titleSpacing: 0.0,
              automaticallyImplyLeading: false,
              centerTitle: false,
              title: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 第一行: logo | 内部门店
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Image.asset(
                          'assets/images/home_logo.png',
                          width: 142.0,
                          height: 42.0,
                          fit: BoxFit.contain,
                          isAntiAlias: true,
                          errorBuilder: (context, error, stackTrace) => const SizedBox(width: 142.0, height: 42.0),
                        ),
                        Spacer(),
                        Obx(() {
                          final bool bound = AuthStore.to.hasStore;
                          final String name = AuthStore.to.storeName;
                          // 已绑定就显示门店名(拿不到名字才回退"内部门店"),未绑定显示"绑定门店"
                          final String label = bound ? (name.isNotEmpty ? name : '内部门店') : '绑定门店';
                          // 门店名超过 8 个字才省略(取前 8 个字 + 省略号)
                          final String shown = label.length > 8 ? '${label.substring(0, 8)}…' : label;
                          return Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18.0),
                              onTap: () {
                                if (!bound) {
                                  Get.toNamed('/bind_store');
                                  return;
                                }
                                final int sid = AuthStore.to.storeId.value;
                                if (sid == 0) {
                                  Get.snackbar('提示', name.isNotEmpty ? '已绑定门店：$name' : '已绑定门店');
                                  return;
                                }
                                Get.toNamed('/store/detail', arguments: <String, dynamic>{'store_id': sid});
                              },
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(8.0, 6.0, 8.0, 6.0),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFFFF8A75), Color(0xFFFF5A4D)],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  ),
                                  borderRadius: BorderRadius.circular(18.0),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    const Icon(Icons.store, color: Colors.white, size: 18.0),
                                    const SizedBox(width: 5.0),
                                    // 门店名超过 8 个字才省略(上面已按字数截断)
                                    Text(
                                      shown,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.0,
                                        fontWeight: FontWeight.w600,
                                        height: 1.1,
                                      ),
                                    ),
                                    const SizedBox(width: 2.0),
                                    const Icon(Icons.chevron_right, color: Colors.white, size: 18.0),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  SizedBox(height: 8.0),
                  // 搜索框 + 购物车(在搜索框外右侧)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 36.0,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(30.0),
                              border: Border.all(color: Color(0xFFEEEEEE), width: 1.0),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x14000000),
                                  blurRadius: 8.0,
                                  offset: Offset(0.0, 2.0),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                SizedBox(width: 12.0),
                                Icon(Icons.search, color: Color(0xFF999999), size: 20.0),
                                SizedBox(width: 8.0),
                                Expanded(
                                  // 搜索框只是入口: 点击跳搜索页,首页内不直接输入
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => Get.toNamed('/search'),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      // 热搜词轮播: 每 10s 换一个, 淡入 + 上滑过渡
                                      child: AnimatedSwitcher(
                                        duration: const Duration(milliseconds: 400),
                                        transitionBuilder: (Widget child, Animation<double> animation) =>
                                            FadeTransition(
                                          opacity: animation,
                                          child: SlideTransition(
                                            position: Tween<Offset>(
                                              begin: const Offset(0.0, 0.4),
                                              end: Offset.zero,
                                            ).animate(animation),
                                            child: child,
                                          ),
                                        ),
                                        child: Text(
                                          _hotWordText,
                                          // key 变化才会触发切换动画
                                          key: ValueKey<String>(_hotWordText),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(color: Color(0xFFBBBBBB), fontSize: 14.0),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                InkWell(
                                  // 与直播页扫一扫一致: 进扫码/直播码入口页(不再直接拉起相机)
                                  onTap: () => Get.to(() => const LiveScanPage()),
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 8.0),
                                    child: Image.asset('assets/images/icon_sm.png', width: 22.0, height: 22.0, fit: BoxFit.contain, isAntiAlias: true),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(width: 10.0),
                        InkWell(
                          onTap: () => Get.toNamed('/cart'),
                          child: Padding(
                            padding: EdgeInsets.only(right: 2.0),
                            child: Badge.count(
                              count: cartCount,
                              isLabelVisible: cartCount > 0,
                              backgroundColor: Color(0xFFFB431D),
                              child: Image.asset('assets/images/newico/cat-ico.png', width: 24.0, height: 24.0, fit: BoxFit.contain, isAntiAlias: true),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (showPageLoading)
              _buildPageLoading()
            else ...<Widget>[
              // 轮播图卡片(无数据时不占位)
              if (bannerList.isNotEmpty) SliverToBoxAdapter(
                child: Container(
                  margin: EdgeInsets.fromLTRB(10.0, 8.0, 10.0, 6.0),
                  height: 150.0,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Stack(
                  children: <Widget>[
                    PageView(
                      controller: bannerController,
                      children: bannerList.isEmpty
                          ? <Widget>[Container(color: Color(0xFFFF9C55))]
                          : bannerList.map<Widget>((dynamic b) {
                              final String img = '${b['adv_image'] ?? ''}';
                              return GestureDetector(
                                onTap: () => _handleNavUrl('${b['adv_url'] ?? ''}'),
                                child: CachedNetworkImage(
                                  imageUrl: img,
                                  memCacheWidth: 1080,
                                  placeholder: (BuildContext c, String u) => Container(color: Color(0xFFFF9C55)),
                                  fit: BoxFit.cover,
                                ),
                              );
                            }).toList(),
                    ),
                    // 轮播下标
                    Positioned(
                      left: 0.0,
                      right: 0.0,
                      bottom: 8.0,
                      child: IgnorePointer(
                        child: CustomPageViewIndicator(
                          controller: bannerController,
                          count: bannerList.isEmpty ? 1 : bannerList.length,
                          color: const Color(0xFFCECECE),
                          activeColor: const Color(0xFFFF2C55),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 金刚区(来自 /api/index/index 的 nav_info;每页 5 个, 可翻页)
          if (navList.isNotEmpty) SliverToBoxAdapter(
            child: Container(
              margin: EdgeInsets.fromLTRB(10.0, 12.0, 10.0, 10.0),
              height: 112.0,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10.0),
              ),
              child: Column(
                children: <Widget>[
                  Expanded(
                    child: _buildNavGrid(),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10.0, top: 2.0),
                    child: CustomPageViewIndicator(
                      controller: pageController,
                      count: (navList.length / 4).ceil(),
                      color: const Color(0xFFCECECE),
                      activeColor: const Color(0xFFFF2C55),
                    ),
                  ),
                ],
              ),
            ),
          ),

            // 直播板块上广告(来自 /api/index/index 的 live_top_info; 无直播间时整块隐藏; 不轮播, 多张上下排列)
            if (liveRoom != null && !_liveAutoJumping && (liveTopInfo?.isNotEmpty ?? false)) SliverToBoxAdapter(
              child: _buildLiveAds(liveTopInfo ?? const []),
            ),

            // App直播板块(无直播间时隐藏)
            if (liveRoom != null && !_liveAutoJumping) SliverToBoxAdapter(
              child: Container(
                key: liveCardKey,
                margin: EdgeInsets.fromLTRB(10.0, 0.0, 10.0, 10.0),
                padding: EdgeInsets.all(10.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 标题行
                    Row(
                      children: [
                        Text('App', style: TextStyle(color: Color(0xFFFF2C55), fontSize: 20.0, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, fontFamily: 'Arial')),
                        Text('直播', style: TextStyle(color: Colors.black87, fontSize: 20.0, fontWeight: FontWeight.w900)),
                        Spacer(),
                        GestureDetector(
                          // 标记来源: 直播列表页据此显示右下角"回到首页"入口
                          onTap: () => Get.to(() => const LivePage(fromHome: true)),
                          behavior: HitTestBehavior.opaque,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('全部', style: TextStyle(color: Colors.grey, fontSize: 13.0)),
                              Icon(Icons.chevron_right, color: Colors.grey, size: 18.0),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10.0),
                    // 直播卡片(点击跳转直播页面)
                    GestureDetector(
                      onTap: () {
                        // 携带直播间信息: sn 房间号(即 getRoomInfo 的 no 参数)
                        // src 拉流地址(push_link) / name 标题
                        // 进直播间前暂停首页预览,返回后恢复
                        livePlayer?.pause();
                        Get.toNamed('/live', arguments: <String, dynamic>{
                          'sn': liveText(const ['sn'], ''),
                          'name': liveText(const ['name'], ''),
                          'src': liveText(const ['push_link'], ''),
                          // 横竖屏: getTopRoom 的 type(horizontal 横屏), 进直播间后由 getRoomInfo 再校准
                          'type': liveText(const ['type'], ''),
                          // 封面: 进房先拿首页这张, 避免等 getRoomInfo 返回期间露出黑底
                          'cover': liveCover,
                        })?.then((dynamic _) {
                          if (!mounted) return;
                          // 从直播间返回首页: 重新拉直播板块接口(主播下播/换房/在线人数变化)。
                          // * 首页被保活, Get.back() 退栈不会重走 initState, 必须在这里主动刷;
                          //   play=1 自动进房那条路径已有同样的刷新(见 _autoEnterLiveRoom)
                          loadLiveRoom();
                          // 返回首页后恢复预览,若卡片已滚出视口则下一次滚动时再暂停
                          livePlayer?.play();
                          syncLivePlayState();
                        });
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12.0),
                        child: Column(
                        children: [
                          // 直播画面
                          // * 必须给 width: double.infinity: 外层 Column 是 crossAxisAlignment.start,
                          //   宽度约束是松的(0..320); 而封面隐藏时 Stack 里那个 SizedBox.shrink() 是非定位子元素,
                          //   非定位子元素决定 Stack 尺寸 -> 宽度会塌成 0, Positioned.fill 的 Video 也跟着变 0 宽,
                          //   画面一点都画不出来(观感就是一块白板)。
                          // * 给了 infinity 后宽度变紧约束, 塌不下去(直播间详情页就是这么写的)
                          SizedBox(
                            height: 200.0,
                            width: double.infinity,
                            child: Stack(
                              children: [
                                // 直播画面(首页静音预览)
                                if (liveVideoController != null)
                                  Positioned.fill(
                                    child: Video(
                                      controller: liveVideoController!,
                                      fit: BoxFit.cover,
                                      // 无控制条
                                      controls: NoVideoControls,
                                      // 没出帧时用深色兜底: 默认透明会露出卡片白底, 观感就是一块白板
                                      fill: const Color(0xFF2A0A0B),
                                    ),
                                  ),
                                // 背景: 有封面用封面,无封面用渐变;已出帧则隐藏,避免封面盖住画面
                                // * 必须排在 Video 之后: Stack 后面的子元素才画在上层,
                                //   放在 Video 之前会被它不透明的 fill 完全盖住, 封面永远看不见
                                ValueListenableBuilder<bool>(
                                  valueListenable: liveShowCover,
                                  builder: (BuildContext context, bool showCover, Widget? child) {
                                    // showCover=true 显示封面(盖住视频); false 显示视频
                                    return showCover ? Positioned.fill(child: liveBg()) : const SizedBox.expand();
                                  },
                                ),
                                // 观看人数 + 直播中标签
                                Positioned(
                                  top: 10.0,
                                  left: 10.0,
                                  right: 10.0,
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withAlpha(110),
                                          borderRadius: BorderRadius.circular(20.0),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.videocam, color: Colors.white, size: 15.0),
                                            SizedBox(width: 4.0),
                                            Text('${liveText(const ['online'], '0')}观看', style: TextStyle(color: Colors.white, fontSize: 11.0)),
                                          ],
                                        ),
                                      ),
                                      // 右上角「直播中」标签已隐藏: 中间「点击看直播」按钮里的
                                      // 红色动效已经能表达在播状态, 画面顶部只留左侧观看数
                                      Spacer(),
                                    ],
                                  ),
                                ),
                                // 信息区: 标题/副标题/看直播在画面正中(水平 + 垂直都居中)
                                Positioned.fill(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10.0),
                                    child: Center(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            padding: EdgeInsets.fromLTRB(6.0, 5.0, 22.0, 5.0),
                                            decoration: BoxDecoration(
                                              // 整体仍是半透明黑遮罩: 白字压在画面上更清晰
                                              color: Colors.black.withAlpha(130),
                                              borderRadius: BorderRadius.circular(22.0),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                // 只有动效图标用红底包裹(与右上「直播中」同一套红 + 白动效)
                                                Container(
                                                  width: 26.0,
                                                  height: 26.0,
                                                  alignment: Alignment.center,
                                                  decoration: const BoxDecoration(
                                                    color: Color(0xFFFF2C55),
                                                    // 50% 圆角: 正圆红底
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: LivePlayingBars(color: Colors.white, height: 12.0),
                                                ),
                                                SizedBox(width: 10.0),
                                                Text('点击看直播', style: TextStyle(color: Colors.white, fontSize: 14.0, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                                              ],
                                            ),
                                          ),
                                          // 按钮下方留空, 让居中布局整体上移约 10, 避免遮挡左下角聊天飘屏
                                          const SizedBox(height: 20.0),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                // 左下角聊天飘屏(首页 getRoomRecentMsg 历史消息循环滚动)
                                if (liveRecentMsg.isNotEmpty)
                                  Positioned(
                                    left: 8.0,
                                    right: 8.0,
                                    bottom: 8.0,
                                    child: LiveChatTicker(
                                        messages: liveRecentMsg,
                                        maxVisible: 3,
                                        itemHeight: 22.0,
                                        nicknameColor: const Color(0xFF8FD0FF),
                                        contentColor: Colors.white,
                                        fontSize: 12.0,
                                      ),
                                  ),
                              ],
                            ),
                          ),
                          // 官方直播条: 头像 + 主播名/福利文案(两行) + 进入
                          Container(
                            height: 54.0,
                            padding: EdgeInsets.symmetric(horizontal: 12.0),
                            // 浅灰底: 与上方画面区区分开,信息区更像一条独立的条
                            color: const Color(0xFFF7F7F7),
                            child: Row(
                              children: [
                                Container(
                                  width: 34.0,
                                  height: 34.0,
                                  clipBehavior: Clip.antiAlias,
                                  decoration: BoxDecoration(
                                    color: Color(0xFFFFE1E5),
                                    shape: BoxShape.circle,
                                  ),
                                  child: liveAnchorImg.isEmpty
                                    ? Image.asset('assets/images/logo.png', fit: BoxFit.contain, isAntiAlias: true)
                                    : CachedNetworkImage(
                                        imageUrl: liveAnchorImg,
                                        memCacheWidth: 160,
                                        fit: BoxFit.cover,
                                        errorWidget: (BuildContext context, String url, Object error) =>
                                            Image.asset('assets/images/logo.png', fit: BoxFit.contain, isAntiAlias: true),
                                      ),
                                ),
                                SizedBox(width: 10.0),
                                // 福利文案在上 + 名称在下(两行对调): 福利更抓眼, 名称作副标题
                                // * 两行都是单行省略: 再长也不会把右侧"进入"挤出去
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // 第一行: 直播标题(福利文案),取直播间 name,取不到才用默认文案
                                      Text(
                                        liveText(const ['name'], '限时福利特惠'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(color: Color(0xFF222222), fontSize: 15.0, fontWeight: FontWeight.w700),
                                      ),
                                      SizedBox(height: 2.0),
                                      // 第二行: 主播名/店铺名
                                      Text(
                                        liveText(const ['anchor_name', 'shop_name', 'nickname'], '惠买官方直播'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(color: Color(0xFFFF2C55), fontSize: 12.0),
                                      ),
                                    ],
                                  ),
                                ),
                                // 原来的心形圆按钮只是装饰(点了没反应), 换成"进入"更明确
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 7.0),
                                  decoration: BoxDecoration(
                                    color: Color(0xFFFF2C55),
                                    borderRadius: BorderRadius.circular(17.0),
                                  ),
                                  child: Text('进入', style: TextStyle(color: Colors.white, fontSize: 14.0, fontWeight: FontWeight.w600)),
                                ),
                              ],
                            ),
                          ),

                        ],
                      ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 直播板块下广告(来自 /api/index/index 的 live_bottom_info; 无直播间时整块隐藏; 不轮播, 多张上下排列)
            if (liveRoom != null && !_liveAutoJumping && (liveBottomInfo?.isNotEmpty ?? false)) SliverToBoxAdapter(
              child: _buildLiveAds(liveBottomInfo ?? const []),
            ),

            // 乐惠自营专区板块(直播板块下方)
            // * 后台 /api/config/init 的 is_self == "0" 时整块不渲染(连接口都不请求)
            // * 未配置该字段时保持显示, 避免后端漏配导致既有板块消失
            // * 显示时接口无数据仍由组件自身隐藏
            if (AppConfig.to.showSelf)
              SliverToBoxAdapter(
                child: SelfSupportSection(key: selfSupportKey),
              ),

            // 热门短剧板块(后台 is_short_movie == "1" 时显示; 叠加 SDK 就绪/有数据条件, 否则整体隐藏)
            if (AppConfig.to.showHotDrama) const SliverToBoxAdapter(child: HotDramaSection()),

            // 限时秒杀板块(无场次/无商品时不展示)
            if (seckillGoods.isNotEmpty) SliverToBoxAdapter(
              child: Container(
                margin: EdgeInsets.fromLTRB(10.0, 0.0, 10.0, 10.0),
                padding: EdgeInsets.fromLTRB(10.0, 12.0, 10.0, 12.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 标题行: 限时秒杀 + 倒计时 + 更多
                    GestureDetector(
                      onTap: () => Get.toNamed('/seckill'),
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        children: [
                          Image.asset('assets/images/ms-ico.png',
                              width: 24.0, height: 24.0, fit: BoxFit.contain, isAntiAlias: true),
                          SizedBox(width: 5.0),
                          Text('限时秒杀', style: TextStyle(color: Colors.black87, fontSize: 18.0, fontWeight: FontWeight.w900)),
                          SizedBox(width: 8.0),
                          ValueListenableBuilder<int>(
                            valueListenable: seckillRemain,
                            builder: (BuildContext context, int remain, Widget? child) {
                              return _buildSeckillCountDown(remain);
                            },
                          ),
                          Spacer(),
                          Text('更多', style: TextStyle(color: Colors.grey, fontSize: 13.0)),
                          Icon(Icons.chevron_right, color: Colors.grey, size: 18.0),
                        ],
                      ),
                    ),
                    SizedBox(height: 10.0),
                    // 秒杀商品(横向滑动)
                    SizedBox(
                      height: 154.0,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: seckillGoods.length,
                        separatorBuilder: (BuildContext context, int index) => SizedBox(width: 10.0),
                        itemBuilder: (BuildContext context, int index) => _buildSeckillItem(seckillGoods[index]),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // tabbar列表(默认不显示, 滑动到吸顶位置时显示)
            SliverLayoutBuilder(
              builder: (BuildContext context, SliverConstraints constraints) {
                // scrollOffset > 0 表示该板块已经滑到顶部(即吸顶)
                final bool sticky = constraints.scrollOffset > 0;
                // 记录吸顶偏移(该板块到达视口顶部的滚动偏移), 供切分类后回滚定位使用
                tabStickyOffset = constraints.precedingScrollExtent;
                // 视觉吸顶起点 = 该 sliver 的前置占位 - 顶部 AppBar(状态栏 + 94) 占位
                tabPinnedStart = (tabStickyOffset - (MediaQuery.paddingOf(context).top + 94.0)).clamp(0.0, double.infinity);
                // SliverLayoutBuilder 滚动中每帧都会回调: 同状态复用缓存的 header,
                // 不再每帧重建 TabBar 子树(之前每帧都在重建,是滑动掉帧的来源之一)
                // 分类接口未返回前 tabList 为空: 不渲染空的分类条(否则是一条 45 高的空白)
                if (tabList.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
                // PDD 高亮药丸依赖当前选中下标; DefaultTabController 变化会触发本 builder 重建
                final int selectedIndex = DefaultTabController.of(context).index;
                return sticky
                  ? (_stickyTabsHeader ??= _buildStickyTabs(true, selectedIndex))
                  : (_normalTabsHeader ??= _buildStickyTabs(false, selectedIndex));
              },
            ),

            // 商品列表(瀑布流 / 横向单列可切换)
            // * 顶部留 10: 与吸顶分类栏之间留出间距,首个商品不会紧贴/被压在分类栏下
            SliverPadding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
              // PDD 模式固定双列瀑布流(券后价卡片), 不受用户布局切换影响
              sliver: isHorizontalList && !AppConfig.to.isPinduoduo
                ? SliverList.separated(
                    itemCount: firstLoad && dataList.isEmpty ? 4 : dataList.length,
                    itemBuilder: (BuildContext context, int index) => firstLoad && dataList.isEmpty
                        ? const SkeletonGoodsCard(horizontal: true)
                        : SizedBox(
                            width: double.infinity,
                            child: CardItem(
                              item: dataList[index],
                              horizontal: true,
                              showPrice: _cfgGoodsShowPrice,
                              showMarketPrice: _cfgGoodsShowMarketPrice,
                              showStock: _cfgGoodsShowStock,
                              showSaleNum: _cfgGoodsShowSaleNum,
                            ),
                          ),
                    separatorBuilder: (BuildContext context, int index) => const SizedBox(height: 10.0),
                  )
                : SliverMasonryGrid.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childCount: firstLoad && dataList.isEmpty ? 4 : dataList.length,
                    itemBuilder: (BuildContext context, int index) => firstLoad && dataList.isEmpty
                        ? const SkeletonGoodsCard()
                        : AppConfig.to.isPinduoduo
                            ? _buildPddCard(dataList[index])
                            : CardItem(
                                item: dataList[index],
                                showPrice: _cfgGoodsShowPrice,
                                showMarketPrice: _cfgGoodsShowMarketPrice,
                                showStock: _cfgGoodsShowStock,
                                showSaleNum: _cfgGoodsShowSaleNum,
                              ),
                  ),
            ),
          SliverToBoxAdapter(
            child: isLoading && !isRefreshing
              ? const Padding(
                  padding: EdgeInsets.only(bottom: 20),
                  child: Loading(title: '加载中...'),
                )
              : Padding(
                  padding: const EdgeInsets.only(bottom: 20, top: 24),
                  child: Center(
                    child: firstLoad && dataList.isEmpty
                        ? const SizedBox.shrink()
                        : dataList.isEmpty
                            ? const CommonEmpty(text: '暂无商品', imageWidth: 80.0)
                        : (hasMore
                            ? const SizedBox.shrink()
                            : const Text('没有更多了', style: TextStyle(color: Colors.grey, fontSize: 12.0))),
                  ),
                ),
            ),
            // 兜底: 分类返回数据很少(甚至为空)时,内容高度可能不足一屏,
            // 列表无法滚动到 tab 吸顶位置,导致 tab 栏(只在吸顶时显示)消失、切不回去。
            // * 之前固定补"一整屏"太浪费: 商品区本身已经有高度,再叠一屏会多出大片空白
            // * 改成只补"到一屏"的缺口(SliverFillRemaining 内容超出一屏时高度自动为 0),
            //   再补 60 余量突破吸顶临界值(滚到刚好临界时 tab 栏不会切换成吸顶态)
            if (!showPageLoading && dataList.length < pageSize)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: SizedBox.shrink(),
              ),
            if (!showPageLoading && dataList.length < pageSize)
              const SliverToBoxAdapter(
                child: SizedBox(height: 60.0),
              ),
            ],
          ],
        ),
        ),
      ),
    ),
        // 左下角 AI 客服入口: 与右下角 Backtop 分列两侧
        // * 暂不开放,改 kShowAiEntry = true 即可重新显示
        if (kShowAiEntry)
          Positioned(
            left: 12.0,
            bottom: 16.0,
            child: _buildAiServiceEntry(),
          ),
        // PDD 模式: 右侧悬浮「拼多多专区」入口
        // * 只在分类栏吸顶(滚过顶部板块)后显示, 回到顶部时隐藏
        if (AppConfig.to.isPinduoduo)
          Positioned(
            right: 0.0,
            bottom: 96.0,
            child: ValueListenableBuilder<double>(
              valueListenable: scrollOffset,
              builder: (BuildContext context, double offset, Widget? child) {
                final bool show = tabPinnedStart > 0 && offset >= tabPinnedStart;
                return IgnorePointer(
                  ignoring: !show,
                  child: AnimatedSlide(
                    offset: show ? Offset.zero : const Offset(1.0, 0.0),
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: AnimatedOpacity(
                      opacity: show ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 220),
                      child: _buildPddZoneEntry(),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    ),
    // 返回顶部
    floatingActionButton: Backtop(controller: scrollController, offset: scrollOffset),
  );
}

  /// 左下角 AI 客服入口开关(暂时隐藏: 改回 true 即可显示)
  static const bool kShowAiEntry = false;

/// 首页左下角 AI 客服入口
/// * ai-ico.gif 自带帧动画,直接当悬浮按钮用(Image.asset 会自动播放 gif)
/// * 固定在左下角: 不随列表滚动,也不占列表高度,不影响瀑布流布局
Widget _buildAiServiceEntry() {
  return GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => Get.toNamed('/chat'),
    child: Image.asset(
      'assets/images/ai-ico.gif',
      width: 56.0,
      height: 56.0,
      fit: BoxFit.contain,
      isAntiAlias: true,
      // 资源缺失时退化成同尺寸空白,避免红屏/报错
      errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
          const SizedBox(width: 56.0, height: 56.0),
    ),
  );
}

/// 首页右侧悬浮「拼多多专区」入口
/// * 仅 is_pinduoduo == 1 时显示, 贴右边缘的胶囊, 不占列表高度、不随滚动
Widget _buildPddZoneEntry() {
  return GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => Get.toNamed('/pdd/zone'),
    child: Container(
      padding: const EdgeInsets.fromLTRB(7.0, 7.0, 11.0, 7.0),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFFF2C55), Color(0xFFFF5A36)],
        ),
        borderRadius: BorderRadius.horizontal(left: Radius.circular(24.0)),
        boxShadow: <BoxShadow>[
          BoxShadow(color: Color(0x4DFF2C55), blurRadius: 14.0, offset: Offset(0.0, 4.0)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // 白底「拼」字徽章: 一眼能认出是拼多多
          Container(
            width: 28.0,
            height: 28.0,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: const Text(
              '拼',
              style: TextStyle(fontSize: 15.0, height: 1.0, fontWeight: FontWeight.w900, color: Color(0xFFFF2C55)),
            ),
          ),
          const SizedBox(width: 7.0),
          const Text(
            '拼多多专区',
            style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.2),
          ),
        ],
      ),
    ),
  );
}

/// 首页内容区全屏 loading(类似京东)
/// * 仅覆盖 SliverAppBar 以下区域, 搜索栏 + 底部 tab 仍可见
/// * 背景与页面底色一致, 中间深灰半透明卡片 + 转圈 + "加载中..."
Widget _buildPageLoading() {
  return SliverFillRemaining(
    hasScrollBody: false,
    fillOverscroll: true,
    child: Container(
      color: const Color(0xFFF5F5F5),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          decoration: BoxDecoration(
            color: const Color(0xFF666666).withAlpha(140),
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                width: 28.0,
                height: 28.0,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white.withAlpha(230),
                ),
              ),
              const SizedBox(height: 12.0),
              Text(
                '加载中...',
                style: TextStyle(
                  fontSize: 13.0,
                  color: Colors.white.withAlpha(230),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
}

// 拼多多商品: 走独立详情页 /pdd/goods, 与自营 /goods 完全隔离
// * goods_sign 保持字符串; preview 用列表已有数据做首帧兜底, 避免详情页白屏
void openPddGoodsDetail(dynamic item) {
  final String goodsSign = '${item['goodsSign'] ?? ''}';
  if (goodsSign.isEmpty) {
    Get.snackbar('提示', '商品信息异常', snackPosition: SnackPosition.BOTTOM);
    return;
  }
  Get.toNamed('/pdd/goods', arguments: <String, dynamic>{
    'goodsSign': goodsSign,
    'searchId': '${item['searchId'] ?? ''}',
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

// 卡片组件
class CardItem extends StatelessWidget {
final dynamic item;
// 是否横向布局(左图右文)
final bool horizontal;
// 商品列表字段开关(来自 /api/config/init 的 goods_list_config, 见 _IndexPageState)
// * 默认全显示, 与配置未到位时的表现一致
final bool showPrice;
final bool showMarketPrice;
final bool showStock;
final bool showSaleNum;
const CardItem({
  super.key,
  required this.item,
  this.horizontal = false,
  this.showPrice = true,
  this.showMarketPrice = true,
  this.showStock = false,
  this.showSaleNum = true,
});

@override
Widget build(BuildContext context) {
  return GestureDetector(
    child: Container(
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.zero,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10.0),
    ),
    child: horizontal ? _buildHorizontal() : _buildVertical(),
    ),
    onTap: () {
      // 拼多多商品走独立详情页, 与自营 /goods 隔离
      if (item['pdd'] == true) {
        openPddGoodsDetail(item);
        return;
      }
      // 携带商品id跳转详情(接口按 query 传 goods_id)
      Get.toNamed('/goods', arguments: {'goodsId': item['id']});
    },
  );
  }

  // 竖向卡片(图片在上)
  Widget _buildVertical() {
    return Column(
      children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(10.0),
      child: CachedNetworkImage(
        imageUrl: '${item['image']}',
        // 限制解码尺寸(瀑布流两列,约 180 逻辑像素)
        memCacheWidth: 540,
        placeholder: (context, url) => Container(
          height: 150.0,
          color: const Color(0xFFEEEEEE),
        ),
        errorWidget: (context, url, error) => Container(
          height: 150.0,
          color: const Color(0xFFEEEEEE),
          alignment: Alignment.center,
          child: const Icon(Icons.broken_image_outlined, color: Colors.grey, size: 30.0),
        ),
      ),
    ),
    _buildInfo(),
      ],
    );
  }

  // 横向大卡片(图片全宽 + 角标 + 底部直播横幅 + 标题/价格/马上抢)
  Widget _buildHorizontal() {
    // 划线价(后端 market_price 为 0 时按现价上浮兜底)
    final num priceNum = (item['price'] as num);
    final num marketPriceNum = (item['marketPrice'] as num?) ?? 0;
    final int originalPrice = marketPriceNum > 0 ? marketPriceNum.round() : (priceNum * 1.3).round();
    final num stockNum = (item['stock'] as num?) ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 大图(占满宽度, 高度按宽度自适应)
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(10.0)),
          child: CachedNetworkImage(
            imageUrl: '${item['image']}',
            // 限制解码尺寸(整屏宽大图)
            memCacheWidth: 1080,
            width: double.infinity,
            height: 220.0,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              width: double.infinity,
              height: 220.0,
              color: const Color(0xFFEEEEEE),
            ),
            errorWidget: (context, url, error) => Container(
              width: double.infinity,
              height: 220.0,
              color: const Color(0xFFEEEEEE),
              alignment: Alignment.center,
              child: const Icon(Icons.broken_image_outlined, color: Colors.grey, size: 36.0),
            ),
          ),
        ),
        // 信息区: 标题 + 价格 + 马上抢
        Container(
          padding: const EdgeInsets.all(10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // 第一排: 商品标题
              Text('${item['title']}', style: const TextStyle(fontSize: 15.0, height: 1.2), maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 8.0),
              // 第二排: 金额(现价 + 划线价) + 马上抢
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        if (showPrice)
                        Text.rich(
                          TextSpan(
                            style: const TextStyle(color: Color(0xFFFF2C55), fontSize: 12.0, height: 1.0, fontWeight: FontWeight.w700, fontFamily: 'Arial'),
                            children: [
                              const TextSpan(text: '¥'),
                              TextSpan(text: '${item['price']}', style: const TextStyle(fontSize: 20.0, height: 1.0)),
                            ],
                          ),
                        ),
                        if (showPrice && showMarketPrice) const SizedBox(width: 8.0),
                        if (showMarketPrice)
                        Text('¥$originalPrice', style: const TextStyle(color: Colors.grey, fontSize: 12.0, height: 1.0, decoration: TextDecoration.lineThrough)),
                        // 库存/已售: 紧跟金额右侧同一行展示, 不单独换行(宽度不够时省略号兜底)
                        if (showStock && stockNum > 0) ...<Widget>[
                          const SizedBox(width: 8.0),
                          Flexible(
                            child: Text(
                              '库存${stockNum.toInt()}件',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.grey, fontSize: 11.0, height: 1.0),
                            ),
                          ),
                        ],
                        if (showSaleNum) ...<Widget>[
                          const SizedBox(width: 8.0),
                          Flexible(
                            child: Text(
                              '已售${item['saleNum']}件',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.grey, fontSize: 11.0, height: 1.0),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  // 马上抢按钮
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF2C55),
                      borderRadius: BorderRadius.circular(20.0),
                    ),
                    child: const Text('马上抢', style: TextStyle(color: Colors.white, fontSize: 14.0, height: 1.0, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // 图文信息(标题/价格/划线价/销量/店铺)
  // * 价格/划线价/库存/已售的显隐跟随 /api/config/init 的 goods_list_config
  // * 双列瀑布流走的也是这里: 划线价原来只有横版大卡有, 竖版卡片一直不展示
  Widget _buildInfo() {
    final num stockNum = (item['stock'] as num?) ?? 0;
    // 划线价(后端 market_price 为 0 时按现价上浮兜底, 与横版大卡一致)
    final num priceNum = (item['price'] as num?) ?? 0;
    final num marketPriceNum = (item['marketPrice'] as num?) ?? 0;
    final int originalPrice = marketPriceNum > 0 ? marketPriceNum.round() : (priceNum * 1.3).round();
    return Container(
      padding: EdgeInsets.all(10.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 5.0,
      children: [
        Text('${item['title']}', style: TextStyle(fontSize: 15.0, height: 1.2), maxLines: 2, overflow: TextOverflow.ellipsis,),
      Row(
        spacing: 5.0,
        children: [
          if (showPrice)
          Text.rich(
            TextSpan(
              style: TextStyle(color: Colors.red, fontSize: 12.0, fontWeight: FontWeight.w700, fontFamily: 'Arial'),
              children: [
                TextSpan(text: '¥'),
                TextSpan(text: '${item['price']}', style: TextStyle(fontSize: 16.0,)),
              ]
            ),
          ),
            // 划线价(双列卡片宽度窄, 用 Flexible + 省略号防止横向溢出)
            if (showMarketPrice)
            Flexible(
              child: Text(
                '¥$originalPrice',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey, fontSize: 10.0, decoration: TextDecoration.lineThrough),
              ),
            ),
            if (showSaleNum)
            Flexible(
              child: Text(
                '已售${item['saleNum']}件',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey, fontSize: 10.0),
              ),
            ),
            if (showStock && stockNum > 0)
            Flexible(
              child: Text(
                '库存${stockNum.toInt()}件',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey, fontSize: 10.0),
              ),
            ),
          ],
        ),
          // 店铺(接口无店铺名时隐藏)
          if ('${item['shop']}'.isNotEmpty)
            Text('${item['shop']}', style: TextStyle(color: Colors.grey, fontSize: 12.0),),
        ],
        ),
        );
  }
}
