import 'package:flutter/material.dart';

class DragOrderList extends StatefulWidget {
  final List<String> items;
  final ValueChanged<List<String>> onSubmitted;

  const DragOrderList(
      {super.key, required this.items, required this.onSubmitted});

  @override
  State<DragOrderList> createState() => _DragOrderListState();
}

class _DragOrderListState extends State<DragOrderList> {
  late List<String> _items;

  @override
  void initState() {
    super.initState();
    _items = List.of(widget.items)..shuffle();
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      final item = _items.removeAt(oldIndex);
      _items.insert(newIndex, item);
    });
  }

  void _moveUp(int index) {
    if (index > 0) {
      setState(() {
        final item = _items.removeAt(index);
        _items.insert(index - 1, item);
      });
    }
  }

  void _moveDown(int index) {
    if (index < _items.length - 1) {
      setState(() {
        final item = _items.removeAt(index);
        _items.insert(index + 1, item);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _items.length,
          onReorder: _onReorder,
          proxyDecorator: (child, index, animation) => Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(12),
            child: child,
          ),
          itemBuilder: (context, index) {
            return Padding(
              key: ValueKey(_items[index]),
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    ReorderableDragStartListener(
                      index: index,
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Icon(Icons.drag_handle,
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('${index + 1}.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.primary,
                        )),
                    const SizedBox(width: 8),
                    Expanded(
                      child:
                          Text(_items[index], style: theme.textTheme.bodyLarge),
                    ),
                    // Tap-based Accessibility alternatives to drag actions: Up/Down buttons
                    Semantics(
                      label: 'Move up ${_items[index]}',
                      child: IconButton(
                        icon: const Icon(Icons.keyboard_arrow_up_rounded),
                        onPressed: index > 0 ? () => _moveUp(index) : null,
                        tooltip: 'Move Up',
                      ),
                    ),
                    Semantics(
                      label: 'Move down ${_items[index]}',
                      child: IconButton(
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        onPressed: index < _items.length - 1
                            ? () => _moveDown(index)
                            : null,
                        tooltip: 'Move Down',
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.tonalIcon(
            onPressed: () => widget.onSubmitted(_items),
            icon: const Icon(Icons.check),
            label: const Text('Check Order'),
          ),
        ),
      ],
    );
  }
}
