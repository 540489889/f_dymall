/// 首页「热门短剧」板块
/// * 数据: 穿山甲内容SDK getRecommendedDramaList(真实推荐数据)
/// * SDK 未就绪 / 拉取失败 / 无数据时整体隐藏, 不影响首页其它板块
/// * 点击卡片 -> /drama/player 单剧播放页
library;

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:get/get.dart';

import '../controller/main_tab.dart';
import '../controller/video_store.dart';
import '../utils/content.dart';

class HotDramaSection extends StatefulWidget {
  const HotDramaSection({super.key});

  @override
  State<HotDramaSection> createState() => _HotDramaSectionState();
}

class _HotDramaSectionState extends State<HotDramaSection> {
  List<DramaInfo> _items = const <DramaInfo>[];
  bool _fetched = false;

  @override
  void initState() {
    super.initState();
    // 内容SDK初始化完成后自动拉取(首页首帧时SDK可能还没就绪)
    Content.readyNotifier.addListener(_onReady);
    if (Content.ready) _fetch();
  }

  @override
  void dispose() {
    Content.readyNotifier.removeListener(_onReady);
    super.dispose();
  }

  void _onReady() {
    if (Content.ready && !_fetched) _fetch();
  }

  Future<void> _fetch() async {
    _fetched = true;
    // 内容SDK只有 Android/iOS 实现
    if (kIsWeb) return;
    try {
      final List<DramaInfo> list = await PangrowthContent.getRecommendedDramaList(count: 10);
      if (!mounted) return;
      setState(() => _items = list);
    } catch (e) {
      // 拉取失败静默隐藏板块, 不打扰首页
      debugPrint('[hot-drama] 推荐短剧拉取失败: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // 未就绪 / 无数据: 整个板块不占位
    if (!Content.ready || _items.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(10.0, 0.0, 10.0, 10.0),
      padding: const EdgeInsets.fromLTRB(12.0, 12.0, 0.0, 12.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // 标题行: 热门短剧 + 更多(全屏短剧模式: 切到视频tab并隐藏底部导航栏)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              VideoStore.to.videoHideTabBar.value = true;
              MainTabController.switchTo('video');
            },
            child: Padding(
              padding: const EdgeInsets.only(right: 12.0),
              child: Row(
                children: <Widget>[
                  Image.asset('assets/images/drama-ico.png',
                      width: 24.0, height: 24.0, fit: BoxFit.contain, isAntiAlias: true),
                  SizedBox(width: 5.0),
                  Text('热门短剧', style: TextStyle(fontSize: 18.0, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A))),
                  Spacer(),
                  Text('更多', style: TextStyle(fontSize: 13.0, color: Colors.black38)),
                  Icon(Icons.chevron_right, size: 18.0, color: Colors.black38),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10.0),
          // 横滑卡片
          SizedBox(
            height: 172.0,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              itemCount: _items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10.0),
              itemBuilder: (BuildContext context, int i) {
                final DramaInfo d = _items[i];
                return _DramaCard(info: d, colorIndex: i);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DramaCard extends StatelessWidget {
  final DramaInfo info;
  final int colorIndex;
  const _DramaCard({required this.info, required this.colorIndex});

  // 角标底色(按卡片轮换, 不同分类不同色带)
  static const List<Color> _tagColors = <Color>[
    Color(0xFFD5482C), // 红
    Color(0xFF2F7E6E), // 青绿
    Color(0xFF5B4A8A), // 紫
    Color(0xFFB0682C), // 棕
    Color(0xFF3E6FA8), // 蓝
  ];

  @override
  Widget build(BuildContext context) {
    final Color tagColor = _tagColors[colorIndex % _tagColors.length];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Get.toNamed('/drama/player', arguments: <String, dynamic>{
        'dramaId': info.id,
        'title': info.title,
      }),
      child: SizedBox(
        width: 118.0,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10.0),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              // 封面
              CachedNetworkImage(
                imageUrl: info.coverImage,
                fit: BoxFit.cover,
                placeholder: (_, __) => const ColoredBox(color: Color(0xFFF2F2F2)),
                errorWidget: (_, __, ___) => const ColoredBox(color: Color(0xFFF2F2F2)),
              ),
              // 底部渐变 + 标题
              Positioned(
                left: 0.0, right: 0.0, bottom: 0.0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(8.0, 22.0, 8.0, 8.0),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[Colors.transparent, Color(0xAA000000)],
                    ),
                  ),
                  child: Text(
                    info.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              // 顶部角标(分类名)
              Positioned(
                left: 0.0, top: 0.0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 3.0),
                  decoration: BoxDecoration(
                    color: tagColor,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(10.0),
                      bottomRight: Radius.circular(10.0),
                    ),
                  ),
                  child: Text(
                    info.type.isEmpty ? '热门' : info.type,
                    style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
