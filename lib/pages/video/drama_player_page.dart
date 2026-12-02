/// 短剧播放页(独立路由, 首页热门短剧板块点卡片进入)
/// * 入参 Get.arguments: {dramaId: int, title?: String, episode?: int}
/// * 播放器组件自带 Flutter 层返回按钮(hideBack 默认 false), 返回由组件自己处理
library;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/content.dart';

class DramaPlayerPage extends StatelessWidget {
  const DramaPlayerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final dynamic args = Get.arguments;
    final Map<String, dynamic> a =
        args is Map ? Map<String, dynamic>.from(args) : <String, dynamic>{};
    final int dramaId = int.tryParse('${a['dramaId'] ?? 0}') ?? 0;
    final int episode = int.tryParse('${a['episode'] ?? 1}') ?? 1;
    return Scaffold(
      backgroundColor: Colors.black,
      body: dramaId <= 0
          ? const Center(child: Text('短剧不存在', style: TextStyle(color: Colors.white70)))
          : DramaPlayerNativeView(
              config: DramaPlayerConfig(dramaId: dramaId, episode: episode),
              listener: DramaPlayerListener(
                onPlayerError: (String error) => debugPrint('[drama-player] error: $error'),
              ),
            ),
    );
  }
}
