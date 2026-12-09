import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../config/index.dart';
import '../controller/auth_store.dart';
import '../layouts/index.dart';

/* 引入路由页面 */
import '../pages/auth/bind_mobile.dart';
import '../pages/auth/login.dart';
import '../pages/auth/register.dart';
import '../pages/auth/forgot_password.dart';
import '../pages/goods/evaluate.dart';
import '../pages/store/bind_store.dart';
import '../pages/store/detail.dart';
// 直播
import '../pages/live/live.dart';
import '../pages/live/link_mic.dart';
// 扫一扫(直播码/直播间入口页, 也用于桌面长按快捷方式)
import '../pages/live/scan.dart' show LiveScanPage;
import '../pages/live/index.dart' show LivePage;
// 赚钱(推广中心): /earn 为推送「任务中心」进入的独立页面(带右下角回到首页); 底部 tab 内嵌实例不走此路由
import '../pages/earn/index.dart' show EarnPage;
// 商品详细
import '../pages/goods/detail.dart';
// 拼多多商品详情 / 专区(独立路由, 与自营 /goods 隔离)
import '../pages/pdd/detail.dart';
import '../pages/pdd/zone.dart';
import '../pages/goods/search.dart';
import '../pages/goods/list.dart';
// 购物车
import '../pages/cart/index.dart';
// 聊天消息
import '../pages/chat/chat.dart';
// 订单
import '../pages/order/index.dart';
import '../pages/order/detail.dart';
import '../pages/order/order_sure.dart';
import '../pages/order/pay_result.dart';
import '../pages/order/logistics.dart';
import '../pages/order/evaluate.dart';
import '../pages/order/refund.dart';
import '../pages/order/refund_list.dart';
import '../pages/order/refund_detail.dart';
// 钱包
import '../pages/my/wallet.dart';
// 积分 / 签到
import '../pages/my/point.dart';
import '../pages/my/point_detail.dart';
import '../pages/my/signin.dart';
import '../pages/my/coupon.dart';
import '../pages/my/coupon_center.dart';
import '../pages/my/recharge.dart';
import '../pages/my/balance_detail.dart';
import '../pages/my/recharge_order.dart';
import '../pages/my/withdraw.dart';
import '../pages/my/withdraw_list.dart';
import '../pages/my/withdraw_detail.dart';
import '../pages/my/withdraw_account.dart';
import '../pages/my/withdraw_account_edit.dart';
// 收货地址
import '../pages/my/address_list.dart';
import '../pages/my/address_edit.dart';
// 看播记录
import '../pages/my/watching_record.dart';
import '../pages/my/watching_record_detail.dart';
// 我的收藏
import '../pages/my/collection.dart';
// 设置/个人资料
import '../pages/setting/personal_info.dart';
// 关于我们
import '../pages/setting/about.dart';
import '../pages/setting/license_info.dart';
import '../pages/setting/qualification.dart';
// 协议详情(隐私协议 / 用户协议)
import '../pages/setting/agreement.dart';
// 首次启动隐私政策概要
import '../pages/setting/privacy_agreement.dart';
// 限时秒杀
import '../pages/seckill/list.dart';
import '../pages/seckill/detail.dart';
// 学习课程 / 素材库
import '../pages/study/index.dart';
import '../pages/study/detail.dart';
import '../pages/study/article.dart';
import '../pages/study/more.dart';
import '../pages/my/payment_qrcode.dart';
import '../pages/my/invite.dart';
// 看播集章
import '../pages/stamp/index.dart';
import '../pages/stamp/detail.dart';
// 公告
import '../pages/notice/list.dart';
import '../pages/notice/detail.dart';
// 积分商城(积分兑换)
import '../pages/point/shop.dart';
import '../pages/point/goods_detail.dart';
import '../pages/point/order_confirm.dart';
import '../pages/point/result.dart';
import '../pages/point/order_list.dart';
import '../pages/point/order_detail.dart';
// 短剧播放页(首页热门短剧板块点卡片进入, 游客可见)
import '../pages/video/drama_player_page.dart';
// 未成年模式(青少年模式)介绍/开关页, 游客可见(审核路径: 我的-设置-未成年模式)
import '../pages/setting/teen_mode.dart';

// 路由地址集合
final Map<String, Widget> routes = {
 '/': const Layout(),
 '/live': const Live(),
 // 直播列表(独立页面: 广告/导航等 link 跳转用; 底部 tab 内嵌实例不走此路由)
 '/live/list': const LivePage(fromHome: true),
 // 赚钱页(独立页面: 推送「任务中心」进入, 带右下角回到首页; 底部 tab 内嵌实例不走此路由)
 '/earn': const EarnPage(fromPush: true),
 '/goods': const Goods(),
  // 拼多多商品详情(游客可见, 数据来自 /pdd/api/goods/detail, 不走自营 /goods)
  '/pdd/goods': const PddGoodsDetailPage(),
  // 拼多多专区(类目 + 搜索, 首页 PDD 模式分类栏右侧入口)
  '/pdd/zone': const PddZonePage(),
  // 商品搜索 / 搜索结果分类列表(游客可见,不进 authRoutes)
  '/search': const SearchPage(),
  '/goods/list': const GoodsListPage(),
 '/cart': const CartPage(),
 '/chat': const Chat(),
'/order': const Order(),
 '/order/detail': const OrderDetail(),
 '/order/ordersure': const OrderSure(),
 '/order/pay_result': const PayResultPage(),
 '/order/logistics': const OrderLogistics(),
 '/order/evaluate': const OrderEvaluate(),
 '/order/refund': const OrderRefund(),
 '/order/refund_detail': const OrderRefundDetail(),
'/order/refund_list': const RefundList(),
 // 资金相关路由: iOS 上架版(Config.walletVisible=false)不注册, 让页面类失去引用,
  // 由 AOT tree-shake 连同其中的「提现/银行卡/收款账户」字符串一起移除。
  if (Config.walletVisible) '/my/wallet': const Wallet(),
  if (Config.walletVisible) '/my/recharge': const Recharge(),
  if (Config.walletVisible) '/my/balance_detail': const BalanceDetailPage(),
  if (Config.walletVisible) '/my/recharge_order': const RechargeOrderPage(),
  if (Config.walletVisible) '/my/withdraw': const WithdrawPage(),
  if (Config.walletVisible) '/my/withdraw_list': const WithdrawListPage(),
  if (Config.walletVisible) '/my/withdraw_detail': const WithdrawDetailPage(),
  if (Config.walletVisible) '/my/withdraw_account': const WithdrawAccountPage(),
  if (Config.walletVisible) '/my/withdraw_account_edit': const WithdrawAccountEditPage(),
'/my/point': const PointPage(),
'/my/point_detail': const PointDetailPage(),
'/my/signin': const SigninPage(),
'/my/coupon': const MyCouponPage(),
'/my/coupon_center': const CouponCenterPage(),
// 看播记录(我的服务入口,个人看播数据,需登录)
'/my/watching_record': const WatchingRecordPage(),
'/my/watching_record/detail': const WatchingRecordDetailPage(),
// 我的收藏(顶部收藏图标,个人收藏数据,需登录)
'/my/collection': const CollectionPage(),
  '/address': const AddressListPage(),
  '/address/edit': const AddressEditPage(),
  '/personal_info': const PersonalInfoPage(),
  // 关于我们(游客可见,不进 authRoutes)
  '/about': const AboutPage(),
  '/license_info': const LicenseInfoPage(),
  // 平台资质(游客可见, 数据来自 /api/config/qualification)
  '/qualification': const QualificationPage(),
  // 首次启动隐私政策概要(游客可见,不进 authRoutes)
  '/privacy_agreement': const PrivacyAgreementPage(),
  // 协议详情: 游客也可查看,不进 authRoutes
  '/agreement': const AgreementPage(),
  '/seckill': const SeckillListPage(),
  '/seckill/detail': const SeckillDetailPage(),
  // 公告: 游客也可查看,不进 authRoutes
  '/notice': const NoticeListPage(),
  '/notice/detail': const NoticeDetailPage(),
  '/point/shop': const PointShopPage(),
  '/point/detail': const PointGoodsDetailPage(),
  '/point/confirm': const PointOrderConfirmPage(),
  '/point/result': const PointResultPage(),
  '/point/order_list': const PointOrderListPage(),
  '/point/order_detail': const PointOrderDetailPage(),
  // 直播连麦(观众/嘉宾端: 输连麦码 -> 等主播同意 -> TRTC 同屏), 从「我的服务」后台入口进
  '/live/link_mic': const LinkMicPage(),
  // 邀请好友(我的服务入口, 需登录)
  '/my/invite': const InvitePage(),
};

// 需要登录后才能访问的路由(其余路由游客可直接浏览)
const Set<String> authRoutes = {
  // 直播间: 进房要连 WebSocket 发弹幕/点赞,必须登录
  '/live',
  // 连麦: 要申请连麦并占用摄像头/麦克风,必须登录
  '/live/link_mic',
  if (Config.walletVisible) '/my/wallet',
  if (Config.walletVisible) '/my/recharge',
  if (Config.walletVisible) '/my/balance_detail',
  if (Config.walletVisible) '/my/recharge_order',
  if (Config.walletVisible) '/my/withdraw',
  if (Config.walletVisible) '/my/withdraw_list',
  if (Config.walletVisible) '/my/withdraw_detail',
  if (Config.walletVisible) '/my/withdraw_account',
  if (Config.walletVisible) '/my/withdraw_account_edit',
  '/my/point',
  '/my/point_detail',
  '/my/signin',
  '/my/coupon',
  '/my/invite',
  '/my/watching_record',
  '/my/watching_record/detail',
  '/my/collection',
  '/address',
  '/address/edit',
  '/personal_info',
  '/point/confirm',
  '/point/result',
  '/point/order_list',
  '/point/order_detail',
  '/order',
  '/order/detail',
  '/order/pay_result',
  '/order/logistics',
  '/order/evaluate',
  '/order/refund',
  '/order/refund_detail',
  '/order/refund_list',
  '/cart',
  '/order/ordersure',
  '/chat',
};

final List<GetPage> routeList = routes.entries.map((e) => GetPage(
 name: e.key, // 路由名称
  page: () => e.value, // 路由页面
 transition: Transition.cupertino, // 跳转路由动画
middlewares: authRoutes.contains(e.key) ? [RouteMiddleware()] : [], // 仅需登录的页面走拦截(注意:不能用 const [],GetX 会 sort)
)).toList();

final List<GetPage> routePages = [
 GetPage(name: '/login', page: () => const Login()),
GetPage(name: '/register', page: () => const Register()),
// 忘记密码(游客可见,不进 authRoutes)
GetPage(name: '/forgot_password', page: () => const ForgotPassword()),
GetPage(name: '/goods/evaluate', page: () => const GoodsEvaluatePage()),
  GetPage(name: '/store/detail', page: () => const StoreDetailPage()),
  // 绑定门店: 未登录直接跳 /login(首页右上角「绑定门店」/「我的」页入口都走这条)
  GetPage(name: '/bind_store', page: () => const BindStorePage(), middlewares: [RouteMiddleware()]),
  GetPage(name: '/bind_mobile', page: () => const BindMobilePage()),
  // 学习课程 / 素材库(游客可见,不进 authRoutes)
  GetPage(name: '/study', page: () => const StudyIndexPage()),
  GetPage(name: '/study/detail', page: () => const StudyDetailPage()),
  GetPage(name: '/study/article', page: () => const StudyArticlePage()),
  GetPage(name: '/study/more', page: () => const StudyMorePage()),
  // 付款码(会员可见, 需登录)
  GetPage(name: '/my/payment_qrcode', page: () => const PaymentQrcodePage(), middlewares: [RouteMiddleware()]),
  // 扫一扫(直播码/直播间入口页, 桌面长按快捷方式进入; 游客可进)
  GetPage(name: '/scan', page: () => const LiveScanPage()),
  // 看播集章(游客可见,不进 authRoutes)
  GetPage(name: '/stamp', page: () => const StampIndexPage()),
  GetPage(name: '/stamp/detail', page: () => const StampDetailPage()),
  // 短剧播放页(游客可见,不进 authRoutes)
  GetPage(name: '/drama/player', page: () => const DramaPlayerPage()),
  // 未成年模式(青少年模式)介绍/开关页(游客可见, 审核需未登录可直达)
  GetPage(name: '/teen_mode', page: () => const TeenModePage()),
  ...routeList,
];

// 路由中间件拦截验证
class RouteMiddleware extends GetMiddleware {
 final authStore = AuthStore.to;
  @override
  RouteSettings? redirect(String? route) {
   return authStore.isLogin ? null : const RouteSettings(name: '/login');
 }
}