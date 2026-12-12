import 'package:flutter/material.dart';

import '../models/media_type.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// 历史与下载共用的类型切换 + 搜索控件。
///
/// 控件自己保存三个类型各自的搜索词。切换类型时回调顺序固定：
/// 先 [onTypeChanged]（新类型），再 [onQueryChanged]（该类型上次的搜索词），
/// 页面照抄回调值即可，不需要再维护查询映射。[showTabs] 为 false 时
/// 只保留搜索框（类型由路由锁定）。
class MediaRecordControls extends StatefulWidget {
  const MediaRecordControls({
    super.key,
    required this.type,
    required this.onTypeChanged,
    required this.onQueryChanged,
    required this.searchHint,
    this.showTabs = true,
  });

  /// 当前类型，由页面持有。
  final MediaType type;

  /// 切换类型（先于搜索词回调）。
  final ValueChanged<MediaType> onTypeChanged;

  /// 当前类型下生效的搜索词（输入、清空、切换后都会回调）。
  final ValueChanged<String> onQueryChanged;

  /// 搜索框提示，例如「搜索历史作品」。
  final String searchHint;

  /// 是否显示三个类型标签；类型锁定的路由传 false。
  final bool showTabs;

  @override
  State<MediaRecordControls> createState() => _MediaRecordControlsState();
}

class _MediaRecordControlsState extends State<MediaRecordControls> {
  final Map<MediaType, String> _queries = <MediaType, String>{};
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _change(String value) {
    _queries[widget.type] = value;
    widget.onQueryChanged(value);
  }

  void _clear() {
    _controller.clear();
    _change('');
  }

  void _select(MediaType next) {
    if (widget.type == next) return;
    widget.onTypeChanged(next);
    _restore(_queries[next] ?? '');
    widget.onQueryChanged(_controller.text);
  }

  void _restore(String query) {
    if (_controller.text == query) return;
    _controller.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
  }

  @override
  void didUpdateWidget(covariant MediaRecordControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.type == widget.type) return;
    final pending = _queries[widget.type] ?? '';
    if (pending == _controller.text) return;
    // 类型被页面从外部改掉：旧类型的搜索词已随输入保存，这里只回填新类型。
    _restore(pending);
    final type = widget.type;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.type != type) return;
      widget.onQueryChanged(pending);
    });
  }

  static String _tabLabel(MediaType type) => switch (type) {
    MediaType.anime => '追番',
    MediaType.manga => '漫画',
    MediaType.novel => '小说',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final search = ValueListenableBuilder<TextEditingValue>(
      valueListenable: _controller,
      builder: (context, value, _) => TextField(
        controller: _controller,
        focusNode: _focus,
        textInputAction: TextInputAction.search,
        style: theme.textTheme.bodyMedium,
        decoration: InputDecoration(
          isDense: true,
          hintText: widget.searchHint,
          prefixIcon: const Icon(Icons.search, size: 20),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 40,
            minHeight: 40,
          ),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: '清空搜索',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: _clear,
                ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          border: _border(palette.divider),
          enabledBorder: _border(palette.divider),
          focusedBorder: _border(theme.colorScheme.primary),
        ),
        onChanged: _change,
      ),
    );
    if (!widget.showTabs) {
      return _frame(context, child: search);
    }
    final tabs = SegmentedButton<MediaType>(
      showSelectedIcon: false,
      style: ButtonStyle(
        visualDensity: VisualDensity.compact,
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? theme.colorScheme.primaryContainer
              : null,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? theme.colorScheme.onPrimaryContainer
              : null,
        ),
        textStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.bold
                : FontWeight.normal,
          ),
        ),
      ),
      segments: <ButtonSegment<MediaType>>[
        for (final type in MediaType.values)
          ButtonSegment<MediaType>(
            value: type,
            label: Text(_tabLabel(type), maxLines: 1, softWrap: false),
          ),
      ],
      selected: <MediaType>{widget.type},
      onSelectionChanged: (selection) => _select(selection.single),
    );
    return _frame(
      context,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 560) {
            return Row(
              children: <Widget>[
                Expanded(child: search),
                const SizedBox(width: AppSpacing.sm),
                tabs,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              search,
              const SizedBox(height: AppSpacing.xs),
              Align(alignment: AlignmentDirectional.centerStart, child: tabs),
            ],
          );
        },
      ),
    );
  }

  Widget _frame(BuildContext context, {required Widget child}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.palette.card,
          border: Border.all(color: context.palette.divider),
          borderRadius: AppRadius.cardRadius,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: child,
        ),
      ),
    );
  }

  static OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: AppRadius.controlRadius,
    borderSide: BorderSide(color: color),
  );
}
