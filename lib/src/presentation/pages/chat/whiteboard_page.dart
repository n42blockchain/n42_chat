import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get_it/get_it.dart';
import 'package:matrix/matrix.dart' as matrix;

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/utils/debug_log.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../widgets/chat/whiteboard/whiteboard_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../widgets/common/common_widgets.dart';

/// 白板 / 涂鸦页（仿微信「涂鸦」、对标 iMessage Digital Touch / Apple Freeform）。
///
/// 单人绘制 → 栅格化为 PNG → `Navigator.pop` 返回字节，由聊天页走既有图片
/// 发送链路上传发送。
///
/// **实时共绘**：传入 [roomId] 即启用——本端每完成一笔（抬笔）以
/// `n42.whiteboard.stroke` 自定义 Matrix 事件广播（0-1 归一化坐标，跨设备
/// 尺寸无关）；同时监听房间内其他成员的笔画/清空事件实时上板。双方在同一
/// 会话打开白板即共绘（v1 不回放进入前的历史笔画）。
///
/// ⚠️ E2EE 房已知限制:每笔画=一条加密房间事件,会触发对端未读+1 与推送
/// (服务端只见密文 m.room.encrypted,无法按自定义类型过滤推送——同实时字幕
/// 的架构缺口)。当前缓解=收到远端笔画即回已读压未读;推送风暴的治本需改用
/// to-device/EDU 传输,列入后续。建议 E2EE 群暂按小范围/测试使用。
class WhiteboardPage extends StatefulWidget {
  /// 启用实时共绘的房间；null = 纯单人涂鸦。
  final String? roomId;

  const WhiteboardPage({super.key, this.roomId});

  @override
  State<WhiteboardPage> createState() => _WhiteboardPageState();
}

class _WhiteboardPageState extends State<WhiteboardPage> {
  static const String strokeEventType = 'n42.whiteboard.stroke';
  static const String clearEventType = 'n42.whiteboard.clear';

  // The board is dark, so the controller's default dark pen would be invisible.
  final WhiteboardController _controller = WhiteboardController(
    color: _palette.last,
  );

  /// What the toolbar shows. The controller also notifies for every sampled
  /// point, which must repaint the board only.
  late final ValueNotifier<({Color color, bool hasInk})> _tools = ValueNotifier(
    (color: _controller.color, hasInk: false),
  );
  final GlobalKey _canvasKey = GlobalKey();
  bool _exporting = false;

  matrix.Room? _room;
  StreamSubscription<matrix.Event>? _remoteSub;
  int _peerStrokeCount = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncTools);
    _initCollaboration();
  }

  void _syncTools() =>
      _tools.value = (color: _controller.color, hasInk: _controller.isNotEmpty);

  /// 共绘模式：解析房间 + 订阅远端笔画/清空事件。
  void _initCollaboration() {
    final roomId = widget.roomId;
    if (roomId == null) return;
    try {
      final client = GetIt.instance<MatrixClientManager>().client;
      _room = client?.getRoomById(roomId);
      if (client == null || _room == null) return;
      _remoteSub = client.onTimelineEvent.stream
          .where(
            (e) =>
                e.room.id == roomId &&
                e.senderId != client.userID &&
                (e.type == strokeEventType || e.type == clearEventType),
          )
          .listen(_onRemoteEvent);
    } catch (e) {
      debugLog('WhiteboardPage: collaboration init failed: $e');
    }
  }

  void _onRemoteEvent(matrix.Event event) {
    if (!mounted) return;
    if (event.type == clearEventType) {
      _controller.clear();
      return;
    }
    final size = _canvasSize();
    if (size == null) return;
    final stroke = WhiteboardStroke.fromJson(
      Map<String, dynamic>.from(event.content),
      size,
    );
    if (stroke == null) return;
    _controller.addRemoteStroke(stroke);
    setState(() => _peerStrokeCount++);
    // E2EE 房里自定义笔画事件会计未读+推送(架构限制:服务端只见密文
    // m.room.encrypted,无法按类型过滤;治本需 to-device/EDU 重构)。
    // 缓解:双方都在白板页时,收到一笔即回已读压掉未读徽章。
    unawaited(
      _room
          ?.setReadMarker(event.eventId, mRead: event.eventId)
          .catchError((Object _) {}),
    );
  }

  Size? _canvasSize() {
    final box = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    final size = box?.size;
    if (size == null || size.isEmpty) return null;
    return size;
  }

  /// 抬笔：把刚完成的一笔广播给共绘者（fire-and-forget，失败不影响本地）。
  void _broadcastLastStroke() {
    final room = _room;
    if (room == null) return;
    final strokes = _controller.strokes;
    if (strokes.isEmpty || strokes.last.isEmpty) return;
    final size = _canvasSize();
    if (size == null) return;
    final payload = strokes.last.toJson(size);
    unawaited(
      room.sendEvent(payload, type: strokeEventType).catchError((Object e) {
        debugLog('WhiteboardPage: stroke broadcast failed: $e');
        return null;
      }),
    );
  }

  /// Clearing is irreversible and is broadcast to every peer, so it is
  /// confirmed first (HIG feedback: destructive actions).
  Future<void> _confirmClearBoard() async {
    if (_controller.isEmpty) {
      _clearBoard();
      return;
    }
    final s = S.of(context);
    final confirmed = await context.showConfirmDialog(
      title: s?.ui3ClearWhiteboardTitle ?? 'Clear whiteboard?',
      content:
          s?.ui3ClearWhiteboardMessage ??
          'All strokes will be removed for everyone. This cannot be undone.',
      confirmText: s?.commonClear ?? 'Clear',
      isDanger: true,
    );
    if (confirmed && mounted) _clearBoard();
  }

  void _clearBoard() {
    _controller.clear();
    final room = _room;
    if (room == null) return;
    unawaited(
      room.sendEvent(<String, dynamic>{}, type: clearEventType).catchError((
        Object e,
      ) {
        debugLog('WhiteboardPage: clear broadcast failed: $e');
        return null;
      }),
    );
  }

  static const List<Color> _palette = [
    Color(0xFF181818),
    Color(0xFFE64340),
    Color(0xFFFF8C00),
    Color(0xFFFDD835),
    Color(0xFF43A047),
    Color(0xFF1E88E5),
    Color(0xFF8E24AA),
    Color(0xFFF7F7F7),
  ];

  @override
  void dispose() {
    _remoteSub?.cancel();
    _controller.dispose();
    _tools.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    if (_controller.isEmpty || _exporting) return;
    setState(() => _exporting = true);
    try {
      final boundary =
          _canvasKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        setState(() => _exporting = false);
        return;
      }
      final dpr = MediaQuery.of(context).devicePixelRatio;
      final image = await boundary.toImage(pixelRatio: dpr);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (!mounted) return;
      final bytes = byteData?.buffer.asUint8List();
      Navigator.of(context).pop<Uint8List>(bytes);
    } catch (e) {
      debugLog('WhiteboardPage export failed: $e');
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final sendLabel = s?.chatSendButton ?? 'Send';
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: _room != null
            ? '${s?.ui3WhiteboardLive ?? 'Whiteboard · Live'}${_peerStrokeCount > 0 ? ' ✏️' : ''}'
            : (s?.chatAttachmentWhiteboard ?? 'Whiteboard'),
        showBackButton: true,
        onBackPressed: () => Navigator.of(context).pop(),
        actions: [
          ValueListenableBuilder(
            valueListenable: _tools,
            builder: (context, tools, _) {
              final enabled = tools.hasInk && !_exporting;
              return Semantics(
                button: true,
                label: sendLabel,
                child: TextButton(
                  onPressed: enabled ? _export : null,
                  child: Text(
                    sendLabel,
                    style: AppTextStyles.headlineSmall.copyWith(
                      color: enabled
                          ? AppColors.primaryOf(context)
                          : context.textSecondary,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spacing,
              ),
              // Clipped outside the boundary: the sent picture keeps its
              // square corners.
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
                child: RepaintBoundary(
                  key: _canvasKey,
                  child: ColoredBox(
                    color: _palette.first,
                    child: GestureDetector(
                      onPanStart: (d) =>
                          _controller.startStroke(d.localPosition),
                      onPanUpdate: (d) => _controller.addPoint(d.localPosition),
                      onPanEnd: (_) {
                        _broadcastLastStroke();
                        _controller.endLocalStroke();
                      },
                      child: CustomPaint(
                        painter: _WhiteboardPainter(_controller),
                        size: Size.infinite,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          _buildToolbar(s),
        ],
      ),
    );
  }

  Widget _buildToolbar(S? s) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacing,
          vertical: AppDimensions.spacingS,
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: s?.mediaEditorUndo ?? 'Undo',
              icon: Icon(Icons.undo, color: context.textPrimary),
              onPressed: _controller.undo,
            ),
            IconButton(
              tooltip: s?.commonClear ?? 'Clear',
              icon: Icon(Icons.delete_outline, color: context.textPrimary),
              onPressed: _confirmClearBoard,
            ),
            const SizedBox(width: AppDimensions.spacingXS),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: _tools,
                // 44pt swatches no longer fit one row on a phone: scroll
                // horizontally, right-aligned while they fit.
                builder: (context, tools, _) => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final color in _palette)
                        _buildColorDot(
                          color,
                          s,
                          selected: tools.color == color,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColorDot(Color color, S? s, {required bool selected}) {
    return Semantics(
      button: true,
      selected: selected,
      label: s?.a11yPenColor ?? 'Pen color',
      // 26pt swatch inside a 44x44pt hit area (HIG accessibility).
      child: N42TapArea(
        onTap: () => _controller.color = color,
        customBorder: const CircleBorder(),
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected
                  ? AppColors.primaryOf(context)
                  : context.dividerColor,
              width: selected ? 2.5 : 1,
            ),
          ),
          child: selected
              ? Icon(
                  Icons.check,
                  size: AppDimensions.spacing,
                  color: color.computeLuminance() > 0.4
                      ? _palette.first
                      : _palette.last,
                )
              : null,
        ),
      ),
    );
  }
}

class _WhiteboardPainter extends CustomPainter {
  final WhiteboardController controller;

  _WhiteboardPainter(this.controller) : super(repaint: controller);

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in controller.strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (stroke.points.length == 1) {
        // 单点：画一个圆点
        canvas.drawCircle(
          stroke.points.first,
          stroke.width / 2,
          paint..style = PaintingStyle.fill,
        );
        continue;
      }
      final path = Path()
        ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
      for (var i = 1; i < stroke.points.length; i++) {
        path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WhiteboardPainter oldDelegate) =>
      oldDelegate.controller != controller;
}
