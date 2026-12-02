/// 未成年模式(青少年模式)介绍/开关页
///
/// 界面结构对齐设计稿: 顶部插画圆 -> 标题 -> 三段说明 -> 阅读并同意勾选
/// -> 底部主按钮(未开启: 开启未成年模式 / 已开启: 关闭未成年模式)。
/// * 开启流程: 勾选同意 -> 设置独立四位数字密码 -> 二次确认 -> 生效
/// * 关闭流程: 输入已设置的密码校验通过后关闭
/// * 生效范围(拦截点): 直播/短剧/聊天/充值提现等(见 lib/utils/teen_mode.dart)
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shirne_dialog/shirne_dialog.dart';

import '../../api/member.dart';
import '../../utils/teen_mode.dart';

class TeenModePage extends StatefulWidget {
  const TeenModePage({super.key});

  @override
  State<TeenModePage> createState() => _TeenModePageState();
}

class _TeenModePageState extends State<TeenModePage> {

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        title: const Text('未成年模式',
            style: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w600, color: Colors.black87)),
        centerTitle: true,
      ),
      body: ValueListenableBuilder<bool>(
        valueListenable: TeenMode.to.enabledNotifier,
        builder: (BuildContext context, bool enabled, _) {
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            children: <Widget>[
              const SizedBox(height: 28.0),
              // 顶部插画: 暖色圆底 + 呵护图标(无独立切图资源, 用内置图标组合表达)
              Center(
                child: Container(
                  width: 84.0,
                  height: 84.0,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[Color(0xFFFFF3E4), Color(0xFFFFE7CC)],
                    ),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.local_florist_rounded,
                      size: 36.0, color: Color(0xFFFF8C3A)),
                ),
              ),
              const SizedBox(height: 24.0),
              const _IntroText(
                  '在未成年模式中，我们精选了适合未成年人浏览的内容。但此模式下无法进行领取积分、'
                  '提现、开通会员等操作，也无法观看直播、短剧和使用私信聊天。'),
              const SizedBox(height: 14.0),
              const _IntroText(
                  '开启未成年模式后，如需恢复正常使用，需由监护人输入独立密码手动关闭，'
                  '方可解除上述限制。'),
              const SizedBox(height: 14.0),
              const _IntroText('使用方法：',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4.0),
              const _IntroText(
                  '开启未成年模式，需要先设置独立的四位数字密码，请牢记您的密码，'
                  '关闭此模式时需要输入密码。如果忘记密码，可选择申诉重置（联系在线客服处理）。'),
              const SizedBox(height: 30.0),
              // 已开启时展示状态信息
              if (enabled) ...<Widget>[
                _statusCard(),
                const SizedBox(height: 30.0),
              ],
              const SizedBox(height: 14.0),
              // 主按钮: 未开启=项目红主按钮(强调"开启保护"); 已开启=灰底描边次要样式("关闭"是退出保护动作)
              Padding(
                padding: const EdgeInsets.only(bottom: 30.0),
                child: SizedBox(
                  height: 46.0,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          enabled ? const Color(0xFFFF4D5F) : const Color(0xFFF6F7F9),
                      foregroundColor: enabled ? Colors.white : const Color(0xFF666666),
                      side: enabled
                          ? null
                          : const BorderSide(color: Color(0xFFE5E7EB)),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23.0)),
                    ),
                    onPressed: enabled ? _closeFlow : _openFlow,
                    child: Text(enabled ? '关闭未成年模式' : '开启未成年模式',
                        style: const TextStyle(fontSize: 16.0, fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// 已开启时的状态卡
  Widget _statusCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3F4),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: const Color(0xFFFFD9DD)),
      ),
      child: const Row(children: <Widget>[
        Icon(Icons.shield_rounded, size: 16.0, color: Color(0xFFFF4D5F)),
        SizedBox(width: 6.0),
        Expanded(
          child: Text('未成年模式已开启，如需恢复完整功能请输入密码关闭',
              style: TextStyle(fontSize: 13.0, color: Color(0xFFB23A47))),
        ),
      ]),
    );
  }

  // ============== 开启/关闭流程 ==============

  /// 开启流程: 输入四位密码 -> 调服务端接口(未设密码时本次保存为密码并开启)
  Future<void> _openFlow() async {
    final String? pwd = await _inputPwdDialog(title: '设置独立密码', hint: '请设置四位数字密码');
    if (pwd == null) return;
    try {
      await TeenMode.to.setMode(true, pwd);
      if (!mounted) return;
      MyDialog.toast('未成年模式已开启');
      // 开启成功: 清栈回 APP 首页(未成年模式下从受控首页开始使用)
      // * 延迟 600ms 等 toast 展示出来再跳, 直接跳会被路由重建吃掉 toast
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        Get.offAllNamed('/');
      });
    } catch (e) {
      if (!mounted) return;
      MyDialog.toast(MemberApi.errorMsg(e, '开启失败'));
    }
  }

  /// 关闭流程: 输入四位密码 -> 调服务端接口(密码校验由服务端完成)
  Future<void> _closeFlow() async {
    final String? pwd = await _inputPwdDialog(title: '关闭未成年模式', hint: '请输入独立密码');
    if (pwd == null) return;
    try {
      await TeenMode.to.setMode(false, pwd);
      if (!mounted) return;
      MyDialog.toast('未成年模式已关闭');
      // 关闭成功: 同样清栈回 APP 首页(与开启后的跳转保持一致)
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        Get.offAllNamed('/');
      });
    } catch (e) {
      if (!mounted) return;
      MyDialog.toast(MemberApi.errorMsg(e, '关闭失败'));
    }
  }

  /// 四位数字密码输入弹窗(返回 null 表示取消)
  Future<String?> _inputPwdDialog({required String title, required String hint}) {
    final TextEditingController ctl = TextEditingController();
    return Get.dialog<String>(
      AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
        titlePadding: const EdgeInsets.fromLTRB(24.0, 22.0, 24.0, 0.0),
        contentPadding: const EdgeInsets.fromLTRB(24.0, 8.0, 24.0, 16.0),
        title: Text(title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16.0, fontWeight: FontWeight.w600, color: Colors.black87)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(height: 2.0),
            Text(
              hint,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF999999)),
            ),
            const SizedBox(height: 18.0),
            // 隐藏 TextField 承接输入, 上方画 4 个格子实时回显
            Stack(
              alignment: Alignment.center,
              children: <Widget>[
                // 4 个密码格子
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: ctl,
                  builder: (BuildContext context, TextEditingValue v, _) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List<Widget>.generate(4, (int i) {
                        final bool filled = i < v.text.length;
                        return Container(
                          width: 48.0,
                          height: 54.0,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: filled ? const Color(0xFFFFF3F4) : const Color(0xFFF6F7F9),
                            borderRadius: BorderRadius.circular(10.0),
                            border: Border.all(
                              color: filled ? const Color(0xFFFF4D5F) : const Color(0xFFE5E7EB),
                              width: filled ? 1.5 : 1.0,
                            ),
                          ),
                          child: filled
                              ? Container(
                                  width: 10.0,
                                  height: 10.0,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFFF4D5F),
                                    shape: BoxShape.circle,
                                  ),
                                )
                              : null,
                        );
                      }),
                    );
                  },
                ),
                // 真实输入框: 透明隐藏光标, 只负责拉起键盘接收输入
                Opacity(
                  opacity: 0.0,
                  child: SizedBox(
                    width: 220.0,
                    height: 54.0,
                    child: TextField(
                      controller: ctl,
                      autofocus: true,
                      showCursor: false,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      // 纯数字电话键盘: 避开 iOS 全键盘的"扫描文字"键, 且只允许数字
                      inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(counterText: '', border: InputBorder.none),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20.0),
            // 主按钮: 确认(项目红, 圆角)
            SizedBox(
              width: double.infinity,
              height: 44.0,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF4D5F),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22.0)),
                ),
                onPressed: () {
                  if (ctl.text.length != 4) {
                    MyDialog.toast('请输入 4 位数字密码');
                    return;
                  }
                  Get.back<String>(result: ctl.text);
                },
                child: const Text('确定',
                    style: TextStyle(fontSize: 15.0, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 4.0),
            // 次按钮: 取消(纯文字)
            SizedBox(
              width: double.infinity,
              height: 40.0,
              child: TextButton(
                onPressed: () => Get.back<String>(),
                child: const Text('取消', style: TextStyle(fontSize: 14.0, color: Color(0xFF999999))),
              ),
            ),
          ],
        ),
      ),
      barrierDismissible: false,
    );
  }
}

/// 正文段落(行高与配色对齐设计稿的灰字排版)
class _IntroText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  const _IntroText(this.text, {this.style});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: (style ?? const TextStyle()).copyWith(
        fontSize: 14.5,
        height: 1.65,
        color: const Color(0xFF666666),
      ),
    );
  }
}
