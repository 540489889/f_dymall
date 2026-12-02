/// 视频页面 - 短剧频道
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import './module/drama.dart';
import '../../components/task_countdown.dart';
import '../../controller/main_tab.dart';
import '../../controller/video_store.dart';
import '../../utils/content.dart';

class VideoPage extends StatefulWidget {
  const VideoPage({super.key});
  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  @override
  Widget build(BuildContext context) {
    // 状态栏图标(时间/电量)颜色跟随内容SDK就绪状态:
    // * 就绪 -> 黑底短剧(含安卓让出的顶部状态栏条也是黑底), 用白色图标(light)
    // * 未就绪 -> 米色兜底页, 用深色图标(dark)
    // 用 ValueListenableBuilder 监听 Content.ready, 隐私同意后延迟初始化完成会自动切换。
    // 放在 VideoPage 这一层: AnnotatedRegion 随 tab 切换自动还原, 不会污染其它页面状态栏。
    return ValueListenableBuilder<bool>(
      valueListenable: Content.readyNotifier,
      builder: (BuildContext context, bool ready, Widget? child) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: ready ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          child: Stack(
            children: <Widget>[
              const Positioned.fill(child: DramaModule()),
              // 赚钱页 type=3「观看短剧」任务: 右上角圆形倒计时,只有从任务入口进来才显示
              // SafeArea 避开状态栏;再下移约一行(48dp)避开短剧顶部频道 Tab
              const Positioned(
                top: 48.0,
                right: 12.0,
                child: SafeArea(
                  bottom: false,
                  child: TaskCountdownCircle(),
                ),
              ),
              // 全屏短剧模式(首页热门短剧「更多」进入, 底部tabBar已隐藏):
              // 左上角关闭按钮, 点击恢复tabBar并回首页(没有它全屏模式下无法离开视频tab)
              Positioned(
                top: MediaQuery.of(context).padding.top + 6.0,
                left: 10.0,
                child: Obx(() {
                  if (!VideoStore.to.videoHideTabBar.value) {
                    return const SizedBox.shrink();
                  }
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      VideoStore.to.videoHideTabBar.value = false;
                      MainTabController.switchTo('home');
                    },
                    child: Container(
                      width: 30.0,
                      height: 30.0,
                      decoration: const BoxDecoration(
                        color: Color(0x66000000),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(Icons.close, size: 18.0, color: Colors.white),
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }
}
