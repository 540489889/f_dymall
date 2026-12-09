/// 全局配置
library;

class Config {
  /// api请求地址
  static const String baseUrl = 'https://lehuilife.chongloutech.com';
  // static const String baseUrl = 'https://lehui.chongloutech.com';
  /// 接口前缀
  static const String apiPrefix = '/api';

  /// 图片地址前缀(与H5的 imgDomain 一致: 相对路径需拼接该域名)
  static const String imgDomain = 'https://lehuilife.chongloutech.com';
    // static const String imgDomain = 'https://lehui.chongloutech.com';

  /// 邀请好友: APP 下载/落地页地址(邀请二维码内容)
  /// * 留空时二维码内容为邀请码文本; 配置后为 {downloadUrl}?invite_code=邀请码
  static const String downloadUrl = '';

  /// websocket连接地址
  static const String socketUrl = 'wss://lehuilife.chongloutech.com//wss';

  /// 商品图片代理前缀(web端图片跨域无法解码时配置,如 'https://xxx.com/img?url=')
  /// 留空则直接使用原图地址
  static const String imageProxy = '';

  /// 是否打印请求/响应日志(仅debug模式生效,排查接口参数用)
  static const bool httpLog = true;

  // ===== 资金功能开关(App Store 2.5.19 合规) =====
  /// 余额 / 充值 / 提现 / 收款账户 相关功能总开关。
  /// * Android: 默认 true, 功能完整
  /// * iOS: 构建时必须传 --dart-define=ENABLE_WALLET=false
  ///   原因: App Review 以 Guideline 2.5.19(隐藏功能)拒审, 认定 app 内含
  ///   「现金提现 + 绑定收款账户(银行/转账)」等未申报的金融功能。
  /// * 必须是 const: 只有编译期常量才能让 AOT 把相关分支连同字符串一起折叠掉。
  ///   仅靠服务端 is_use 关入口是无效的 —— 中文字符串仍以 UTF-16 形式留在
  ///   libapp.so / App.framework 里, 静态扫描可直接命中。
  /// * patch 必须与 release 使用同一个 dart-define, 否则两份构建的常量池不同,
  ///   服务端链接补丁时报 link_failure(见下面 walletPatchOn 的说明)。
  /// * 本地打 iOS 包直接引用根目录的 dart_defines_ios.json(内容同上),
  ///   release / patch 用同一个文件, 不必每次手敲:
  ///     shorebird release ios --dart-define-from-file=dart_defines_ios.json
  ///     shorebird patch ios --dart-define-from-file=dart_defines_ios.json
  ///   CI(Codemagic) 由 codemagic.yaml 的 environment.vars.ENABLE_WALLET 注入,
  ///   release 与 patch 两个 workflow 均已固定为 "false"。
  /// * 注意: 业务代码不要直接读本常量, 统一读 [walletVisible]。
  static const bool enableWallet = bool.fromEnvironment('ENABLE_WALLET', defaultValue: true);

  // ===== 补丁恢复开关(shorebird patch 专用) =====
  /// 上架包(enableWallet=false)里钱包/提现相关代码已被 AOT 移除, 若要在不重新
  /// 发版的情况下用 shorebird patch 把它们补回来, 把本常量改成 true 再打补丁:
  /// 这些类重新变可达, 会随补丁的 Dart 差分一起下发。
  ///
  /// 操作顺序(不能错):
  ///   1) 平时 / 发版: 保持 false, 构建传 --dart-define=ENABLE_WALLET=false
  ///   2) 要恢复功能: **只**把本行改成 true, patch 命令仍然传
  ///      --dart-define=ENABLE_WALLET=false(绝不能改成 true)
  ///   3) 之后每次 patch 都要保持 true, 漏改会退回无钱包状态
  ///
  /// 为什么不能直接给 patch 传 ENABLE_WALLET=true:
  ///   两次构建的 dart-define 集合不同 -> 常量池不同 -> 补丁在服务端链接阶段失败:
  ///     link_failure: base and patch snapshots have differing VM sections
  ///     (signature: "VM data hash differs, VM instructions hash matches")
  ///   改源码常量则 dart-define 集合完全一致, 差异只来自 Dart 代码本身。
  ///
  /// 为什么改这里就能补回来:
  ///   shorebird patch 会用当前源码**重新编译整份 Dart 代码**再与基础包做二进制
  ///   差分, 所以被 tree-shake 掉的类/字符串会重新进入新快照并随补丁下发。
  ///   前提是原生代码、资源、Flutter 版本都没变。
  static const bool walletPatchOn = false;

  /// 界面与路由实际使用的开关(全项目统一读这个, 不要再直接用 enableWallet)。
  /// * 两者都是 const, `||` 在编译期折叠:
  ///   release(false || false) -> false, 分支与中文字符串被 AOT 移除
  ///   patch  (false || true)  -> true,  代码保留并进入补丁
  static const bool walletVisible = enableWallet || walletPatchOn;

  // ===== 门店地图 =====
  /// 高德地图 Web服务 key(静态地图 restapi.amap.com/v3/staticmap 用)
  /// * 高德开放平台 -> 应用 -> 添加key -> 服务平台选「Web服务」
  /// * 留空时回落到 OpenStreetMap 静态图(免key), 国内加载可能偏慢
  static const String amapWebKey = '';

  // ===== 微信开放平台(APP微信登录) =====
  /// 移动应用 AppID(微信开放平台创建移动应用后获取,形如 wx1234567890)
  /// * 留空表示未接入: 登录页/个人资料页不显示微信入口,相关代码不执行
  /// * Android 还需在开放平台登记包名(com.chongloutech.lehui)与应用签名MD5
  static const String wxAppId = 'wx1ea2d457d5bba58a';
  /// iOS Universal Link(微信开放平台配置,形如 https://lehuilife.chongloutech.com/link/)
  /// * 仅 iOS 使用;留空时 iOS 端微信登录不可用(Android 不受影响)
  static const String wxUniversalLink = 'https://lehui.chongloutech.com/index/ios/';

  // ===== 阿里云号码认证(一键登录) =====
  /// Android 密钥(阿里云控制台: 号码认证服务 -> 号码认证方案 -> 方案密钥)
  /// * 留空表示未接入: 登录页不显示"本机号码一键登录"入口
  /// * 注意: 阿里云后台登记的签名必须与打包签名一致(当前用 lehui.keystore)
  static const String aliAndroidSk =
      'pt222/WED5urUhGlZOc0f682X6jxBT2SG/AChkceC81OYMR9Wh6CKNpOPYtyFfxXQYbWbionGlvatXfuk037e+knNrUjulYsmMJj/2kLZefh0QO9xe0qxD6/ZGcODMwE4ppW0JEK0AglTx6x+NsH+2tdppKhCMvGmUPaV8F96pwv+d58mJDkqEbz+8IDCLsyjnGgrrNHMhYw/zA0CeROJjHFoTJb6dD/68XQcSdVkqE9EfEbLSKv6VX/3snADe38nfHYKdc/GkpdIf8mtTOSUp3GZGcgjsoSrzg3Rof10TiRC8BkkZbbRA==';
  /// iOS 密钥(同上,取 iOS 端的方案密钥;iOS 端还需配置 BundleId)
  static const String aliIosSk = 'zKa3BsQxmg6rcAP5Ug08YbeS/au/jpBBKgtOn7DWSoCICAIT+tPBqxAsUywzaa9e0qioO3Mxl880Z0+6vSUeKEHm0yxX1ZR+CYaYrS7A67P0w1oqXkZqqRNy5z6wMu2/kW/Nh1zaO5gWzUwWAV/PHTrfGYdUf6BkqodCbhxp3PwXKwBYe3iLKhYnFZb7yjI66ouVmDiIt7BbVI0WQCMiKx1fJLQfXxd0iwVmocr9QjS17vKB3UikXBKFkTNkt00loOHe7NfYqeM=';

  // ===== 阿里云移动推送(离线推送) =====
  /// EMAS 控制台 AppKey(阿里云 EMAS -> 创建应用 -> 按包名 com.chongloutech.lehui)
  /// * 留空表示未接入: PushService 直接跳过初始化, 不申请通知权限, 不影响其他功能
  /// * 由 Dart 侧 initPush(appKey:, appSecret:) 传入, 无需在 AndroidManifest 写 appkey meta-data
  ///   (与极光不同: 极光需 manifestPlaceholders 占位符, 阿里云不必)
  static const String aliPushAppKey = '335758580';
  /// EMAS 控制台 AppSecret(同应用下获取)
  static const String aliPushAppSecret = 'da12fc4fd27041f5a1801e856a6f5852';

  /// 请求超时时间(秒)
  static const int connectTimeout = 15;
  static const int receiveTimeout = 15;
  static const int sendTimeout = 15;
}
