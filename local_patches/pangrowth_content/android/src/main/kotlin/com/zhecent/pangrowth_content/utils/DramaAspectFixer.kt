package com.zhecent.pangrowth_content.utils

import android.graphics.Color
import android.os.Handler
import android.os.Looper
import android.view.SurfaceView
import android.view.TextureView
import android.view.View
import android.view.ViewGroup
import android.view.ViewTreeObserver

/**
 * 短剧横版视频比例矫正
 *
 * 背景: pangrowth-djx-sdk-lite 2.9.0.0+ 在滑滑流/播放页里, 横版(宽>高)视频会被
 * 拉伸到整个播放区(竖版正常)。DJXDramaDetailConfig 没有暴露缩放配置,
 * DJXPlayerView.setScaleType() 在 lite 包里是空实现, 无法用 SDK 开关解决。
 *
 * 真机日志确认的 SDK 内部结构(DJX 3.0.0.2):
 *   * 播放器视图 DJXPlayerView 持有视频真实尺寸(getVideoSize() 公开 API, 如 960x540);
 *   * 渲染视图 DJXTextureRender(TextureView) **不在** DJXPlayerView 子树内,
 *     而是挂在 DJXDrawControllerLayout2 等控制器容器下 —— 所以必须全树找渲染视图;
 *   * 渲染视图创建晚于首次布局回调(首帧前才 available), 必须有轮询兜底。
 *
 * 方案: 全树遍历收集所有 DJXPlayerView 的横版视频尺寸 -> 全树查找 DJX 的
 * TextureView/SurfaceView -> 按其最近祖先 player 的尺寸(找不到则用任意横版尺寸)
 * 收窄高度并居中(letterbox, 上下黑边), 竖版视频不干预。
 *
 * 矫正幂等(尺寸一致跳过), 不会布局死循环; OnGlobalLayout + 500ms 轮询双时机兜底。
 */
internal object DramaAspectFixer {

    private const val PLAYER_CLASS = "com.bytedance.sdk.djx.core.vod.DJXPlayerView"
    private const val SDK_PKG_PREFIX = "com.bytedance.sdk.djx"

    private val mainHandler = Handler(Looper.getMainLooper())

    /** 宿主容器 -> 布局监听, dispose 时成对移除防泄漏 */
    private val listeners = java.util.concurrent.ConcurrentHashMap<View, ViewTreeObserver.OnGlobalLayoutListener>()

    /** 宿主容器 -> 轮询任务, detach 时移除 */
    private val pollers = java.util.concurrent.ConcurrentHashMap<View, Runnable>()

    /** 在宿主容器上挂全局布局监听 + 短轮询兜底 */
    fun attach(root: View) {
        if (listeners.containsKey(root)) return
        val listener = ViewTreeObserver.OnGlobalLayoutListener { fixTree(root) }
        listeners[root] = listener
        root.viewTreeObserver.addOnGlobalLayoutListener(listener)
        // 轮询兜底: 渲染视图(首帧前才 available)创建/换剧时可能不触发布局回调。
        // 每 500ms 一次共 30 次(15s), 矫正是幂等的, 多跑无副作用。
        val poll = object : Runnable {
            private var round = 0
            override fun run() {
                if (!listeners.containsKey(root)) return // 已 detach, 停轮询
                round++
                try {
                    fixTree(root)
                } catch (e: Exception) {
                    ContentLogger.getInstance().debug("DramaAspectFixer 轮询异常: ${e.message}")
                }
                if (round < 30) mainHandler.postDelayed(this, 500)
            }
        }
        mainHandler.postDelayed(poll, 500)
        pollers[root] = poll
    }

    /** 解除监听(dispose 时调用) */
    fun detach(root: View) {
        val listener = listeners.remove(root) ?: return
        root.viewTreeObserver.removeOnGlobalLayoutListener(listener)
        pollers.remove(root)?.let { mainHandler.removeCallbacks(it) }
    }

    /** 入口: 全树两遍扫描 —— 先按可见播放器定视频尺寸, 再矫正/还原所有 DJX 渲染视图 */
    private fun fixTree(root: View) {
        try {
            // 第一遍: 收集所有 DJXPlayerView 的视频尺寸(滑滑流有多个预加载播放器)
            val sizes = LinkedHashMap<View, IntArray>()
            collectPlayers(root, sizes)

            // 只认「当前可见」的播放器: isShown() 同时校验自身可见性与父链可见性,
            // 预加载的不可见页会被排除。取第一个可见的(滑滑流同一时刻只有一个可见页)。
            var activeSize: IntArray? = null
            for ((p, s) in sizes) {
                if (p.isShown) {
                    activeSize = s
                    break
                }
            }
            // 没有可见播放器(如后台预加载阶段): 不动任何渲染视图
            val horizontal = activeSize?.let { it[0] > it[1] } == true
            if (!horizontal && constrained.isEmpty()) return

            // 第二遍: 全树找渲染视图 —— 可见剧为横版则矫正, 否则还原
            fixRenders(root, activeSize, horizontal)
        } catch (e: Exception) {
            ContentLogger.getInstance().debug("DramaAspectFixer 遍历异常: ${e.message}")
        }
    }

    /** 递归收集 DJXPlayerView 及其视频尺寸(横竖都收, 由可见性决定用谁) */
    private fun collectPlayers(view: View, out: LinkedHashMap<View, IntArray>) {
        if (view.javaClass.name == PLAYER_CLASS) {
            videoSizeOf(view)?.let { out[view] = it }
        }
        if (view is ViewGroup) {
            for (i in 0 until view.childCount) {
                collectPlayers(view.getChildAt(i), out)
            }
        }
    }

    /** DJXPlayerView.getVideoSize(): int[]{width, height}; 未就绪返回 null */
    private fun videoSizeOf(playerView: View): IntArray? {
        return try {
            val r = playerView.javaClass.getMethod("getVideoSize").invoke(playerView) as? IntArray
            if (r != null && r.size >= 2 && r[0] > 0 && r[1] > 0) r else null
        } catch (e: Exception) {
            null
        }
    }

    /** 全树查找 DJX 渲染视图: 横版按 [size] 矫正; 竖版还原被矫正过的 */
    private fun fixRenders(view: View, size: IntArray?, horizontal: Boolean) {
        val isRender = (view is TextureView || view is SurfaceView) &&
            view.javaClass.name.startsWith(SDK_PKG_PREFIX)
        if (isRender) {
            if (horizontal && size != null) {
                constrainRender(view, size[0], size[1])
            } else {
                restoreRender(view)
            }
            return // 渲染视图内部不再下钻
        }
        if (view is ViewGroup) {
            for (i in 0 until view.childCount) {
                fixRenders(view.getChildAt(i), size, horizontal)
            }
        }
    }

    /** 被矫正过的渲染视图(弱引用, 还原时用) */
    private val constrained = java.util.WeakHashMap<View, Boolean>()

    /**
     * 对齐详情页的呈现方式(布局级约束, 等价 object-fit: contain):
     * 把渲染视图的布局高度收窄为 宽×vh/vw 并居中, 黑底补边 —— 即详情页
     * 「视频容器按视频比例测量 + 黑底」的做法。
     * 注: 不用 View.scaleX/scaleY —— 真机实测 SDK 对 render 自管 transform,
     * scale 会被绕过/重置(日志: AspectFixer 0 条但画面仍变形), 布局级约束才有效。
     */
    private fun constrainRender(render: View, vw: Int, vh: Int) {
        val parent = render.parent as? ViewGroup ?: return
        val parentW = parent.width
        val parentH = parent.height
        if (parentW <= 0 || parentH <= 0) return

        // 贴宽度: 高度 = 宽 × vh/vw(上下黑边); 极扁视频按父高兜底
        val targetH = Math.round(parentW.toFloat() * vh / vw).toInt()
        val finalH = minOf(targetH, parentH)
        if (finalH <= 0) return

        val lp = render.layoutParams ?: return
        // 幂等: 尺寸已一致跳过, 避免布局抖动/死循环
        if (lp.width == parentW && lp.height == finalH) return

        lp.width = parentW
        lp.height = finalH
        if (lp is android.widget.FrameLayout.LayoutParams) {
            lp.gravity = android.view.Gravity.CENTER
        } else {
            // 非 FrameLayout(如 ConstraintLayout): 用 translationY 垂直居中,
            // 不引用具体布局类(避免编译期缺少 support constraint 依赖)
            render.translationY = (parentH - finalH) / 2f
        }
        render.layoutParams = lp
        render.setBackgroundColor(Color.BLACK)
        constrained[render] = true
        ContentLogger.getInstance().debug(
            "DramaAspectFixer 已矫正(详情页式): parent=${parentW}x$parentH -> render=${parentW}x$finalH (视频 ${vw}x$vh)"
        )
    }

    /** 还原渲染视图为全尺寸(可见剧是竖版/未知时, 撤销矫正) */
    private fun restoreRender(render: View) {
        if (constrained.remove(render) != true) return // 没矫正过, 跳过
        val lp = render.layoutParams ?: return
        val alreadyFull = lp.width == ViewGroup.LayoutParams.MATCH_PARENT &&
            lp.height == ViewGroup.LayoutParams.MATCH_PARENT
        if (alreadyFull && render.translationY == 0f) return
        lp.width = ViewGroup.LayoutParams.MATCH_PARENT
        lp.height = ViewGroup.LayoutParams.MATCH_PARENT
        render.translationY = 0f
        render.layoutParams = lp
        render.background = null
        ContentLogger.getInstance().debug("DramaAspectFixer 可见剧为竖版, 已还原渲染视图为全尺寸")
    }
}
