import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/presentation/market_widgets.dart';
import 'package:smart_market/features/market/presentation/recipe_cover.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_screen.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_widgets.dart';
import 'package:smart_market/ui/ui.dart';

const _slots = [
  MarketChoice('breakfast', 'Bữa sáng'),
  MarketChoice('lunch', 'Bữa trưa'),
  MarketChoice('dinner', 'Bữa tối'),
];
const _hours = ['08:00', '12:00', '19:00'];
const _days = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

class MealsScreen extends StatefulWidget {
  const MealsScreen({super.key});

  @override
  State<MealsScreen> createState() => _MealsScreenState();
}

class _MealsScreenState extends State<MealsScreen> {
  late DateTime _day = DateTime.now();

  @override
  Widget build(BuildContext context) => MarketDataView(
    builder: (context, ref, data) {
      final monday = _day.subtract(Duration(days: _day.weekday - 1));
      final date = marketDate(_day);
      final family = data.child('family');
      final owner = family?.flag('isOwner') ?? false;
      final recipes = data.rows('recipes');
      final recipesById = {for (final recipe in recipes) recipe.id: recipe};
      final meals = data
          .rows('meals')
          .where((meal) => meal.text('date') == date);
      return MarketPage(
        title: 'Kế hoạch bữa ăn theo tuần',
        subtitle: 'Sắp xếp bữa sáng, bữa trưa và bữa tối cho gia đình',
        onRefresh: () => marketRefresh(ref),
        footer: owner
            ? AppButton(
                label: 'Thêm món vào bữa ăn',
                icon: Icons.add,
                onPressed: () => pushMarket(context, _RecipePicker(day: date)),
              )
            : null,
        children: [
          if (family != null)
            MarketRow(
              title: 'Trợ lý đi chợ AI',
              subtitle: 'Lên thực đơn và tính nguyên liệu cần mua',
              icon: Icons.auto_awesome_outlined,
              onTap: () => openUpdate(context, MarketUpdateScreen.n68),
            ),
          Row(
            children: [
              IconButton(
                tooltip: 'Tuần trước',
                onPressed: () => setState(
                  () => _day = _day.subtract(const Duration(days: 7)),
                ),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '${shownDate(marketDate(monday))} — ${shownDate(marketDate(monday.add(const Duration(days: 6))))}',
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                tooltip: 'Tuần sau',
                onPressed: () =>
                    setState(() => _day = _day.add(const Duration(days: 7))),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Row(
            spacing: AppSpacing.xxs,
            children: [
              for (final (index, weekday) in _days.indexed)
                Expanded(
                  child: _WeekDay(
                    label: weekday,
                    date: monday.add(Duration(days: index)),
                    selected: index == _day.weekday - 1,
                    onTap: () => setState(
                      () => _day = monday.add(Duration(days: index)),
                    ),
                  ),
                ),
            ],
          ),
          MarketSectionTitle('Thực đơn · ${shownDate(date)}'),
          for (final (index, slot) in _slots.indexed)
            _MealSection(
              slot: slot,
              hour: _hours[index],
              meals: meals.where((meal) => meal.text('slot') == slot.value),
              recipes: recipesById,
              add: owner
                  ? () => pushMarket(
                      context,
                      _RecipePicker(day: date, slot: slot),
                    )
                  : null,
              edit: owner
                  ? (meal) => pushMarket(
                      context,
                      _RecipePicker(day: date, slot: slot, meal: meal),
                    )
                  : null,
              remove: (meal) =>
                  marketAction(context, ref, 'meal.delete', {'id': meal.id}),
            ),
          if (family == null)
            AppButton(
              label: 'Đến nhóm gia đình',
              onPressed: () => context.go(AppRoutes.family),
            )
          else ...[
            MarketRow(
              title: 'Nguyên liệu cho tuần này',
              icon: Icons.checklist_rtl_outlined,
              onTap: () =>
                  openUpdate(context, MarketUpdateScreen.s43, data: _day),
            ),
            MarketRow(
              title: 'Tìm công thức',
              icon: Icons.search,
              onTap: () => openUpdate(context, MarketUpdateScreen.s34),
            ),
            MarketRow(
              title: 'Gợi ý món từ nguyên liệu sẵn có',
              subtitle: '${recipes.length} công thức của gia đình',
              icon: Icons.auto_awesome_outlined,
              onTap: () => pushMarket(context, const _RecipesScreen()),
            ),
            MarketRow(
              title: 'Công thức đã lưu',
              icon: Icons.bookmark_border,
              onTap: () =>
                  pushMarket(context, const _RecipesScreen(savedOnly: true)),
            ),
          ],
        ],
      );
    },
  );
}

class _WeekDay extends StatelessWidget {
  const _WeekDay({
    required this.label,
    required this.date,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = selected ? colors.onPrimary : colors.textPrimary;
    return Semantics(
      selected: selected,
      child: AppCard(
        color: selected ? colors.primary : null,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Column(
          children: [
            Text(label, style: TextStyle(color: foreground, fontSize: 11)),
            Text(
              '${date.day}',
              style: TextStyle(color: foreground, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _MealSection extends StatelessWidget {
  const _MealSection({
    required this.slot,
    required this.hour,
    required this.meals,
    required this.recipes,
    required this.add,
    required this.edit,
    required this.remove,
  });
  final MarketChoice slot;
  final String hour;
  final Iterable<MarketRecord> meals;
  final Map<String, MarketRecord> recipes;
  final VoidCallback? add;
  final ValueChanged<MarketRecord>? edit;
  final Future<bool> Function(MarketRecord) remove;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slot.label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(hour, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          if (add != null)
            Tooltip(
              message: 'Thêm món vào ${slot.label.toLowerCase()}',
              child: TextButton.icon(
                onPressed: add,
                icon: const Icon(Icons.add),
                label: const Text('Thêm món'),
              ),
            ),
        ],
      ),
      if (meals.isEmpty)
        const AppCard(child: Text('Chưa có món'))
      else
        for (final meal in meals)
          if (recipes[meal.text('recipeId')] case final recipe?)
            MarketRow(
              title: recipe.name,
              subtitle: _recipeNote(recipe),
              icon: Icons.restaurant_menu_outlined,
              lead: _RecipeThumbnail(recipe: recipe),
              onTap: () =>
                  pushMarket(context, RecipeDetailScreen(id: recipe.id)),
              trailing: edit == null
                  ? null
                  : PopupMenuButton<String>(
                      tooltip: 'Quản lý ${recipe.name}',
                      onSelected: (action) async {
                        if (action == 'edit') {
                          edit!(meal);
                        } else if (await confirmMarket(
                              context,
                              'Bỏ món khỏi bữa ăn?',
                            ) &&
                            context.mounted) {
                          await remove(meal);
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text('Chọn món khác'),
                        ),
                        PopupMenuItem(value: 'remove', child: Text('Bỏ món')),
                      ],
                    ),
            ),
    ],
  );
}

class _RecipePicker extends StatefulWidget {
  const _RecipePicker({required this.day, this.slot, this.meal});
  final String day;
  final MarketChoice? slot;
  final MarketRecord? meal;

  @override
  State<_RecipePicker> createState() => _RecipePickerState();
}

class _RecipePickerState extends State<_RecipePicker> {
  late MarketChoice _slot = widget.slot ?? _slots.last;
  late bool _all = widget.meal != null;
  final _selected = <String>{};
  bool _saving = false;

  void _select(String id) {
    if (_saving) return;
    setState(() {
      if (widget.meal != null) {
        _selected
          ..clear()
          ..add(id);
      } else if (!_selected.add(id)) {
        _selected.remove(id);
      }
    });
  }

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    List<String> ids,
  ) async {
    setState(() => _saving = true);
    final meal = widget.meal;
    final ok = await marketAction(
      context,
      ref,
      meal == null ? 'meal.add' : 'meal.save',
      {
        'date': widget.day,
        'slot': _slot.value,
        if (meal == null)
          'recipeIds': ids
        else ...{
          'id': meal.id,
          'recipeId': ids.single,
        },
      },
    );
    if (!context.mounted || !mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => MarketDataView(
    builder: (context, ref, data) {
      final editing = widget.meal != null;
      final planned = {
        for (final dish in data.rows('meals'))
          if (dish.text('date') == widget.day &&
              dish.text('slot') == _slot.value)
            dish.text('recipeId'),
      };
      final available = data
          .rows('recipes')
          .where((row) => !planned.contains(row.id))
          .toList();
      final choices = available.where((row) => _all || row.flag('saved'));
      final selection = available
          .where((recipe) => _selected.contains(recipe.id))
          .map((recipe) => recipe.id)
          .toList();
      return MarketPage(
        title: editing ? 'Chọn món thay thế' : 'Chọn món cho bữa ăn',
        subtitle: '${shownDate(widget.day)} · ${_slot.label}',
        back: true,
        footer: AppButton(
          label: editing ? 'Lưu thay đổi' : 'Lưu món đã chọn',
          isLoading: _saving,
          onPressed: selection.isEmpty
              ? null
              : () => _save(context, ref, selection),
        ),
        children: [
          if (widget.slot == null)
            MarketPills(
              labels: _slots.map((slot) => slot.label).toList(),
              selected: _slots.indexOf(_slot),
              onSelected: (index) {
                if (_saving || _slot == _slots[index]) return;
                setState(() {
                  _slot = _slots[index];
                  _selected.clear();
                });
              },
            ),
          MarketPills(
            labels: const ['Từ công thức đã lưu', 'Tất cả'],
            selected: _all ? 1 : 0,
            onSelected: (index) => setState(() => _all = index == 1),
          ),
          if (choices.isEmpty)
            MarketRow(
              title: 'Tạo công thức nấu ăn',
              subtitle: available.isEmpty
                  ? 'Thêm công thức để có món khác cho bữa này.'
                  : 'Xem tab Tất cả để chọn thêm công thức.',
              icon: Icons.add,
              onTap: () => _editRecipe(context, ref, data),
            ),
          for (final recipe in choices)
            MarketRow(
              title: recipe.name,
              subtitle: _recipeNote(recipe),
              icon: Icons.restaurant_outlined,
              lead: _RecipeThumbnail(recipe: recipe),
              trailing: editing
                  ? RadioGroup<String>(
                      groupValue: _selected.firstOrNull,
                      onChanged: (_) => _select(recipe.id),
                      child: Radio(value: recipe.id),
                    )
                  : Checkbox(
                      value: _selected.contains(recipe.id),
                      semanticLabel: recipe.name,
                      onChanged: _saving ? null : (_) => _select(recipe.id),
                    ),
              onTap: _saving ? null : () => _select(recipe.id),
            ),
          if (selection.isNotEmpty)
            AppCard(
              color: context.colors.primarySoft,
              child: Text('Đã chọn ${selection.length} món'),
            ),
        ],
      );
    },
  );
}

String _recipeNote(MarketRecord row) =>
    "${row.number('minutes')} phút · ${row.number('match')}% nguyên liệu";

class _RecipeThumbnail extends StatelessWidget {
  const _RecipeThumbnail({required this.recipe});

  final MarketRecord recipe;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: AppRadius.controlBorder,
    child: SizedBox.square(
      dimension: AppSizes.minTapTarget,
      child: RecipePhoto(recipe: recipe),
    ),
  );
}

class _RecipesScreen extends StatefulWidget {
  const _RecipesScreen({this.savedOnly = false});
  final bool savedOnly;

  @override
  State<_RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<_RecipesScreen> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) => MarketDataView(
    builder: (context, ref, data) {
      final rows =
          data
              .rows('recipes')
              .where(
                (row) =>
                    (!widget.savedOnly || row.flag('saved')) &&
                    (_filter == 0 || row.number('minutes') <= 30),
              )
              .toList()
            ..sort((a, b) => b.number('match').compareTo(a.number('match')));
      return MarketPage(
        title: widget.savedOnly ? 'Công thức đã lưu' : 'Gợi ý món từ tủ lạnh',
        subtitle: widget.savedOnly
            ? 'Món yêu thích của gia đình'
            : 'Dựa trên nguyên liệu sẵn có',
        back: true,
        onRefresh: () => marketRefresh(ref),
        footer: AppButton(
          label: 'Tạo công thức mới',
          icon: Icons.add,
          onPressed: () => _editRecipe(context, ref, data),
        ),
        children: [
          if (rows.firstOrNull case final recipe?)
            RecipeCover(
              recipe: recipe,
              onTap: () =>
                  pushMarket(context, RecipeDetailScreen(id: recipe.id)),
            ),
          if (!widget.savedOnly) ...[
            MarketPills(
              labels: const ['Phù hợp nhất', 'Dưới 30 phút'],
              selected: _filter,
              onSelected: (index) => setState(() => _filter = index),
            ),
          ],
          if (rows.isNotEmpty)
            MarketSectionTitle(
              widget.savedOnly ? 'Món đã lưu' : 'Gợi ý từ tủ lạnh',
            ),
          if (rows.isEmpty)
            const MarketEmpty(
              title: 'Chưa có công thức phù hợp',
              detail: 'Tạo công thức mới hoặc đổi bộ lọc.',
              icon: Icons.restaurant_outlined,
            ),
          for (final recipe in rows)
            MarketRow(
              title: recipe.name,
              icon: Icons.restaurant_menu_outlined,
              subtitle: _recipeNote(recipe),
              lead: _RecipeThumbnail(recipe: recipe),
              onTap: () =>
                  pushMarket(context, RecipeDetailScreen(id: recipe.id)),
            ),
        ],
      );
    },
  );
}

class RecipeDetailScreen extends StatelessWidget {
  const RecipeDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) => MarketDataView(
    builder: (context, ref, data) {
      final recipe = data
          .rows('recipes')
          .where((row) => row.id == id)
          .firstOrNull;
      if (recipe == null) {
        return const MarketPage(
          title: 'Chi tiết công thức',
          back: true,
          children: [
            MarketEmpty(
              title: 'Công thức không còn khả dụng',
              detail: 'Quay lại để chọn món khác.',
            ),
          ],
        );
      }
      final canEdit =
          data.child('family')?.flag('isOwner') == true ||
          recipe.text('creatorId') == data.text('userId');
      final ingredients = recipe.rows('ingredients');
      final available = ingredients
          .where((row) => row.flag('available'))
          .length;
      return MarketPage(
        title: recipe.name,
        subtitle:
            "${recipe.number('minutes')} phút · ${recipe.number('servings')} người",
        back: true,
        footer: AppButton(
          label: recipe.flag('saved') ? 'Bỏ lưu công thức' : 'Lưu công thức',
          icon: recipe.flag('saved') ? Icons.bookmark : Icons.bookmark_border,
          onPressed: () => marketAction(context, ref, 'recipe.favorite', {
            'id': recipe.id,
            'saved': !recipe.flag('saved'),
          }),
        ),
        children: [
          ClipRRect(
            borderRadius: AppRadius.heroBorder,
            child: SizedBox(height: 190, child: RecipePhoto(recipe: recipe)),
          ),
          if (ingredients.isNotEmpty)
            AppCard(
              color: context.colors.primarySoft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.xs,
                children: [
                  Text(
                    "Đủ ${recipe.number('match')}% nguyên liệu",
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    '$available/${ingredients.length} nguyên liệu đang có trong tủ',
                  ),
                  LinearProgressIndicator(
                    value: available / ingredients.length,
                  ),
                ],
              ),
            ),
          const MarketSectionTitle('Nguyên liệu'),
          for (final ingredient in ingredients)
            MarketRow(
              title: ingredient.name,
              subtitle:
                  "${ingredient.number('quantity')} ${ingredient.text('unit')}",
              icon: Icons.eco_outlined,
              trailing: ingredient.flag('available')
                  ? Icon(
                      Icons.check_rounded,
                      color: context.colors.primaryStrong,
                      semanticLabel: 'Đã đủ',
                    )
                  : Text(
                      'Cần mua',
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: context.colors.warningStrong),
                    ),
            ),
          const MarketSectionTitle('Các bước chế biến'),
          AppCard(child: Text(recipe.text('instructions'))),
          AppButton(
            label: 'Chỉnh khẩu phần',
            variant: AppButtonVariant.secondary,
            onPressed: () =>
                openUpdate(context, MarketUpdateScreen.s39, data: recipe.id),
          ),
          if (canEdit)
            AppButton(
              label: 'Chỉnh sửa công thức',
              variant: AppButtonVariant.secondary,
              onPressed: () => _editRecipe(context, ref, data, recipe),
            ),
        ],
      );
    },
  );
}

void _editRecipe(
  BuildContext context,
  WidgetRef ref,
  MarketRecord data, [
  MarketRecord? recipe,
]) {
  pushMarket(
    context,
    _RecipeEditor(data: data, recipe: recipe, ref: ref, caller: context),
  );
}

class _RecipeEditor extends StatefulWidget {
  const _RecipeEditor({
    required this.data,
    required this.recipe,
    required this.ref,
    required this.caller,
  });
  final MarketRecord data;
  final MarketRecord? recipe;
  final WidgetRef ref;
  final BuildContext caller;

  @override
  State<_RecipeEditor> createState() => _RecipeEditorState();
}

class _RecipeEditorState extends State<_RecipeEditor> {
  Uint8List? _photo;
  bool _removeImage = false;
  bool _picking = false;

  Future<void> _pickImage() async {
    setState(() => _picking = true);
    try {
      final selected = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (selected == null || !mounted) return;
      if (await selected.length() > 2 * 1024 * 1024) {
        if (mounted) showAppToast(context, 'Ảnh tối đa 2 MB.', isError: true);
        return;
      }
      final bytes = await selected.readAsBytes();
      if (mounted) {
        setState(() {
          _photo = bytes;
          _removeImage = false;
        });
      }
    } on Object {
      if (mounted) {
        showAppToast(context, 'Không mở được ảnh đã chọn.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  late final List<MarketJson> _ingredients = [
    for (final row in widget.recipe?.rows('ingredients') ?? <MarketRecord>[])
      {
        'name': row.name,
        'quantity': row.number('quantity'),
        'unit': row.text('unit'),
      },
  ];

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    return MarketEditor(
      title: recipe == null ? 'Tạo công thức nấu ăn' : 'Chỉnh sửa công thức',
      button: 'Lưu công thức',
      banner: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          if (_photo case final bytes?)
            ClipRRect(
              borderRadius: AppRadius.cardBorder,
              child: Image.memory(
                bytes,
                height: 135,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox(
                  height: 50,
                  child: Center(child: Text('Ảnh không hợp lệ.')),
                ),
              ),
            ),
          AppButton(
            label: _photo == null ? 'Chọn ảnh món ăn' : 'Đổi ảnh món ăn',
            icon: Icons.add_photo_alternate_outlined,
            variant: AppButtonVariant.secondary,
            isLoading: _picking,
            onPressed: _pickImage,
          ),
          if (_photo != null ||
              (!_removeImage && (recipe?.text('imageId').isNotEmpty ?? false)))
            TextButton(
              onPressed: () => setState(() {
                _photo = null;
                _removeImage = true;
              }),
              child: const Text('Bỏ ảnh đã chọn'),
            ),
          for (final (index, ingredient) in _ingredients.indexed)
            MarketRow(
              title: ingredient['name'] as String,
              subtitle: "${ingredient['quantity']} ${ingredient['unit']}",
              icon: Icons.eco_outlined,
              trailing: IconButton(
                tooltip: 'Bỏ nguyên liệu',
                onPressed: () => setState(() => _ingredients.removeAt(index)),
                icon: const Icon(Icons.close),
              ),
            ),
          AppButton(
            label: 'Thêm nguyên liệu',
            icon: Icons.add,
            variant: AppButtonVariant.secondary,
            onPressed: () {
              pushMarket(
                context,
                MarketEditor(
                  title: 'Thêm nguyên liệu',
                  button: 'Thêm',
                  fields: [
                    const MarketField('name', 'Tên nguyên liệu'),
                    const MarketField(
                      'quantity',
                      'Định lượng',
                      kind: MarketFieldKind.number,
                    ),
                    MarketField(
                      'unit',
                      'Đơn vị',
                      kind: MarketFieldKind.select,
                      options: catalogChoices(widget.data, 'unit'),
                    ),
                  ],
                  save: (values) async {
                    if (!mounted) return false;
                    setState(() => _ingredients.add(values));
                    return true;
                  },
                ),
              );
            },
          ),
        ],
      ),
      fields: [
        MarketField(
          'name',
          'Tên món ăn',
          initial: recipe?.name ?? '',
          placeholder: 'Canh rau thịt băm',
        ),
        MarketField(
          'minutes',
          'Thời gian chế biến (phút)',
          kind: MarketFieldKind.number,
          initial: recipe?.number('minutes').toString() ?? '30',
        ),
        MarketField(
          'servings',
          'Số khẩu phần',
          kind: MarketFieldKind.number,
          initial: recipe?.number('servings').toString() ?? '2',
        ),
        MarketField(
          'instructions',
          'Các bước chế biến',
          multiline: true,
          initial: recipe?.text('instructions') ?? '',
        ),
      ],
      save: (values) async {
        if (_ingredients.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Hãy thêm ít nhất một nguyên liệu.')),
          );
          return false;
        }
        if (_picking) return false;
        return marketAction(widget.caller, widget.ref, 'recipe.save', {
          ...values,
          'id': recipe?.id,
          'ingredients': _ingredients,
          'removeImage': _removeImage,
          'imageUrl': recipe?.text('imageUrl') ?? '',
        }, photo: _photo);
      },
      remove: recipe == null
          ? null
          : () => marketAction(widget.caller, widget.ref, 'recipe.delete', {
              'id': recipe.id,
            }),
    );
  }
}
