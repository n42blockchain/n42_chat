import 'package:flutter/material.dart';

/// Story 进度条组件
///
/// 显示在 Story 查看器顶部，用于指示当前 Story 的播放进度：
/// - 分段显示多个 Story 的进度
/// - 当前正在播放的 Story 显示动态进度
/// - 已播放的 Story 显示完整进度
/// - 未播放的 Story 显示空白进度
///
/// 使用示例：
/// ```dart
/// StoryProgressBar(
///   storyCount: 5,
///   currentIndex: 2,
///   progress: controller,
///   onTap: (index) => jumpToStory(index),
/// )
/// ```
class StoryProgressBar extends StatelessWidget {
  /// Story 总数
  final int storyCount;

  /// 当前播放的 Story 索引（从 0 开始）
  final int currentIndex;

  /// 当前 Story 的播放进度（0.0 - 1.0）；只有当前分段监听它
  final Animation<double> progress;

  /// 点击进度条跳转回调
  final void Function(int index)? onTap;

  /// 进度条高度
  final double height;

  /// 分段间距
  final double segmentGap;

  /// 进度条颜色（填充部分）
  final Color? activeColor;

  /// 进度条背景颜色（未填充部分）
  final Color? inactiveColor;

  const StoryProgressBar({
    super.key,
    required this.storyCount,
    required this.currentIndex,
    required this.progress,
    this.onTap,
    this.height = 2.5,
    this.segmentGap = 4,
    this.activeColor,
    this.inactiveColor,
  });

  @override
  Widget build(BuildContext context) {
    if (storyCount <= 0) {
      return const SizedBox.shrink();
    }

    return Row(
      children: [
        for (var index = 0; index < storyCount; index++) ...[
          if (index > 0) SizedBox(width: segmentGap),
          Expanded(
            child: GestureDetector(
              onTap: () => onTap?.call(index),
              behavior: HitTestBehavior.opaque,
              // Taller hit area than the 2.5pt bar itself.
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: _buildSegment(index),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSegment(int index) {
    if (index == currentIndex) {
      return RepaintBoundary(
        child: AnimatedBuilder(
          animation: progress,
          builder: (context, _) => _segment(progress.value.clamp(0.0, 1.0)),
        ),
      );
    }
    return _segment(index < currentIndex ? 1 : 0);
  }

  // The bar always sits on story media: use a fixed overlay color.
  Widget _segment(double value) => LinearProgressIndicator(
    value: value,
    minHeight: height,
    borderRadius: BorderRadius.circular(height / 2),
    backgroundColor: inactiveColor ?? Colors.white.withValues(alpha: 0.3),
    valueColor: AlwaysStoppedAnimation(activeColor ?? Colors.white),
  );
}

/// 带动画的 Story 进度条
///
/// 自动播放进度动画，适用于自动轮播场景
class AnimatedStoryProgressBar extends StatefulWidget {
  /// Story 总数
  final int storyCount;

  /// 当前播放的 Story 索引
  final int currentIndex;

  /// 每个 Story 的播放时长
  final Duration storyDuration;

  /// 是否暂停播放
  final bool isPaused;

  /// 当前 Story 播放完成回调
  final VoidCallback? onStoryComplete;

  /// 点击进度条跳转回调
  final void Function(int index)? onTap;

  /// 进度条高度
  final double height;

  /// 分段间距
  final double segmentGap;

  const AnimatedStoryProgressBar({
    super.key,
    required this.storyCount,
    required this.currentIndex,
    this.storyDuration = const Duration(seconds: 5),
    this.isPaused = false,
    this.onStoryComplete,
    this.onTap,
    this.height = 2.5,
    this.segmentGap = 4,
  });

  @override
  State<AnimatedStoryProgressBar> createState() =>
      _AnimatedStoryProgressBarState();
}

class _AnimatedStoryProgressBarState extends State<AnimatedStoryProgressBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.storyDuration,
    );

    _controller.addStatusListener(_onAnimationStatus);

    if (!widget.isPaused) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedStoryProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);

    // 处理暂停/恢复
    if (widget.isPaused != oldWidget.isPaused) {
      if (widget.isPaused) {
        _controller.stop();
      } else {
        _controller.forward();
      }
    }

    // 处理索引变化（切换到新的 Story）
    if (widget.currentIndex != oldWidget.currentIndex) {
      _controller.reset();
      if (!widget.isPaused) {
        _controller.forward();
      }
    }

    // 处理时长变化
    if (widget.storyDuration != oldWidget.storyDuration) {
      _controller.duration = widget.storyDuration;
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onAnimationStatus);
    _controller.dispose();
    super.dispose();
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      widget.onStoryComplete?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StoryProgressBar(
      storyCount: widget.storyCount,
      currentIndex: widget.currentIndex,
      progress: _controller.view,
      onTap: widget.onTap,
      height: widget.height,
      segmentGap: widget.segmentGap,
    );
  }
}
