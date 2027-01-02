import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/features/common/entities/genre_filter_item_model.dart';
import 'package:denuanime/features/common/presentation/dialog/picker_dialog.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class GenreMultiSelectDialog extends StatefulWidget {
  final List<GenreFilterItemModel> items;
  final String title;

  const GenreMultiSelectDialog({
    super.key,
    required this.items,
    required this.title,
  });

  @override
  State<GenreMultiSelectDialog> createState() => _GenreMultiSelectDialogState();
}

class _GenreMultiSelectDialogState extends State<GenreMultiSelectDialog> {
  List<GenreFilterItemModel> selectedItems = [];
  List<GenreFilterItemModel> filteredItems = [];
  late final Set<int?> initialIds;

  Set<int?> get _selectedIds => selectedItems.map((e) => e.malId).toSet();

  @override
  void initState() {
    super.initState();
    //same list reference
    filteredItems = widget.items;
    //new list with the same object references → shallow copy
    selectedItems = widget.items.where((e) => e.isSelected).toList();
    initialIds = _selectedIds;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PickerDialog(
      title: widget.title,
      hasChanges: !setEquals(initialIds, _selectedIds),
      onApply: () => Navigator.pop(context, selectedItems),
      children: [
        // Search
        TextField(
          onChanged: (value) {
            setState(() {
              if (value.isEmpty) {
                filteredItems = widget.items;
              } else {
                filteredItems = widget.items
                    .where(
                      (e) => (e.name ?? '---').toLowerCase().contains(
                        value.toLowerCase(),
                      ),
                    )
                    .toList();
              }
            });
          },
          enableInlinePrediction: false,
          autocorrect: false,
          decoration: InputDecoration(
            hintText: 'Search ${widget.title.toLowerCase()}...',
            prefixIcon: const Icon(Icons.search),
            isDense: true,
            constraints: const BoxConstraints(minHeight: 46),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),

        const SizedBox(height: 16),

        // Selected count
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            '${selectedItems.length} selected',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        // Chips
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(filteredItems.length, (index) {
            return FilterChip(
              label: Text(filteredItems[index].name ?? '---'),
              selected: filteredItems[index].isSelected,
              selectedColor: Theme.of(context).colorScheme.primary,
              checkmarkColor: background,
              labelStyle: TextStyle(
                color: filteredItems[index].isSelected ? background : white,
              ),
              onSelected: (_) {
                setState(() {
                  final item = filteredItems[index];
                  //mutating the shared object
                  item.isSelected = !item.isSelected;

                  //shallow list copy, containing references to the same objects.
                  selectedItems = widget.items
                      .where((e) => e.isSelected)
                      .toList();
                });
              },
              showCheckmark: true,
            );
          }),
        ),
      ],
    );
  }
}
