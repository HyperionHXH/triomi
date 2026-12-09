import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';

/// A lazy list of book cards; text keeps a readable measure on wide windows.
class NovelBookList extends StatelessWidget {
  const NovelBookList({
    super.key,
    required this.storageKey,
    required this.itemCount,
    required this.itemBuilder,
    this.controller,
    this.header,
    this.footer,
  });

  final Key storageKey;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final ScrollController? controller;
  final Widget? header;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns =
          constraints.maxWidth >= 920 &&
              MediaQuery.textScalerOf(context).scale(14) <= 19
          ? 2
          : 1;
      final rows = (itemCount + columns - 1) ~/ columns;
      final leading = header == null ? 0 : 1;
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: columns == 1 ? 760 : 1200),
          child: ListView.separated(
            key: storageKey,
            controller: controller,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.md),
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemCount: leading + rows + (footer == null ? 0 : 1),
            itemBuilder: (context, index) {
              if (index < leading) return header!;
              final row = index - leading;
              if (row == rows) return footer!;
              if (columns == 1) return itemBuilder(context, row);
              final first = row * columns;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: itemBuilder(context, first)),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: first + 1 < itemCount
                        ? itemBuilder(context, first + 1)
                        : const SizedBox.shrink(),
                  ),
                ],
              );
            },
          ),
        ),
      );
    },
  );
}
