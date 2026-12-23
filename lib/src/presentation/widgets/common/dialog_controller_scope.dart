import 'package:flutter/material.dart';

/// 将 [controllers] 的释放时机绑定到弹窗 widget 的卸载。
///
/// `showDialog` 返回的 Future 在路由开始 pop 时即完成，此时弹窗退出动画
/// 尚未结束，TextField 仍可能 rebuild；若在 `await showDialog` 之后立即
/// dispose controller，会抛 "A TextEditingController was used after being
/// disposed"，并连锁触发 InheritedElement 的 `_dependents.isEmpty` 断言失败。
/// 把 controller 交给弹窗子树持有，可在路由真正销毁时安全释放。
class DialogControllerScope extends StatefulWidget {
  const DialogControllerScope({
    super.key,
    required this.controllers,
    required this.child,
  });

  final List<TextEditingController> controllers;
  final Widget child;

  @override
  State<DialogControllerScope> createState() => _DialogControllerScopeState();
}

class _DialogControllerScopeState extends State<DialogControllerScope> {
  @override
  void dispose() {
    for (final controller in widget.controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
