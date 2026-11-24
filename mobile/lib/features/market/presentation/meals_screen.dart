import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/presentation/market_widgets.dart';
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
      final meals = data
          .rows('meals')
          .where((meal) => meal.text('date') == date);
      return MarketPage(
        title: 'Thực đơn tuần',
        subtitle: 'Lên kế hoạch ăn ngon, bớt lãng phí',
        onRefresh: () => marketRefresh(ref),
        children: [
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
          MarketPills(
            labels: _days,
            selected: _day.weekday - 1,
            onSelected: (index) =>
                setState(() => _day = monday.add(Duration(days: index))),
          ),
          Text(
            'Thực đơn · ${shownDate(date)}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          for (var index = 0; index < _slots.length; index++)
            _MealCard(
              slot: _slots[index],
              hour: _hours[index],
              meal: meals
                  .where((meal) => meal.text('slot') == _slots[index].value)
                  .firstOrNull,
              recipes: recipes,
              edit: owner
                  ? () => pushMarket(
                      context,
                      _RecipePicker(day: date, slot: _slots[index]),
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
            if (owner)
              AppButton(
                label: 'Thêm món vào bữa ăn',
                icon: Icons.add,
                onPressed: () => pushMarket(context, _RecipePicker(day: date)),
              ),
          ],
        ],
      );
    },
  );
}

class _MealCard extends StatelessWidget {
  const _MealCard({
    required this.slot,
    required this.hour,
    required this.meal,
    required this.recipes,
    required this.edit,
    required this.remove,
  });
  final MarketChoice slot;
  final String hour;
  final MarketRecord? meal;
  final List<MarketRecord> recipes;
  final VoidCallback? edit;
  final Future<bool> Function(MarketRecord) remove;

  @override
  Widget build(BuildContext context) {
    final recipe = recipes
        .where((recipe) => recipe.id == meal?.text('recipeId'))
        .firstOrNull;
    return MarketRow(
      title: recipe?.name ?? slot.label,
      subtitle: recipe == null
          ? 'Chưa có món · $hour'
          : '${slot.label} · $hour · Xem công thức',
      icon: Icons.restaurant_menu_outlined,
      onTap: recipe == null
          ? edit
          : () => pushMarket(context, _RecipeDetail(id: recipe.id)),
      trailing: edit == null || meal == null
          ? null
          : PopupMenuButton<String>(
              tooltip: 'Sửa kế hoạch ${slot.label}',
              onSelected: (action) async {
                if (action == 'edit') {
                  edit!();
                } else if (await confirmMarket(
                      context,
                      'Bỏ món khỏi bữa ăn?',
                    ) &&
                    context.mounted) {
                  await remove(meal!);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Chọn món khác')),
                PopupMenuItem(value: 'remove', child: Text('Bỏ món')),
              ],
            ),
    );
  }
}

class _RecipePicker extends StatefulWidget {
  const _RecipePicker({required this.day, this.slot});
  final String day;
  final MarketChoice? slot;

  @override
  State<_RecipePicker> createState() => _RecipePickerState();
}

class _RecipePickerState extends State<_RecipePicker> {
  late MarketChoice _slot = widget.slot ?? _slots.last;
  MarketRecord? _recipe;
  bool _all = false;
  bool _saving = false;

  @override
  Widget build(BuildContext context) => MarketDataView(
    builder: (context, ref, data) {
      final choices = data
          .rows('recipes')
          .where((row) => _all || row.flag('saved'))
          .toList();
      return MarketPage(
        title: 'Chọn món cho bữa ăn',
        subtitle: '${shownDate(widget.day)} · ${_slot.label}',
        back: true,
        children: [
          if (widget.slot == null)
            MarketPills(
              labels: _slots.map((slot) => slot.label).toList(),
              selected: _slots.indexOf(_slot),
              onSelected: (index) => setState(() => _slot = _slots[index]),
            ),
          MarketPills(
            labels: const ['Từ công thức đã lưu', 'Tất cả'],
            selected: _all ? 1 : 0,
            onSelected: (index) => setState(() => _all = index == 1),
          ),
          if (choices.isEmpty)
            MarketRow(
              title: 'Tạo công thức nấu ăn',
              subtitle: 'Sau đó chọn món cho bữa ăn này.',
              icon: Icons.add,
              onTap: () => _editRecipe(context, ref, data),
            ),
          for (final recipe in choices)
            MarketRow(
              title: recipe.name,
              subtitle: _recipeNote(recipe),
              icon: Icons.restaurant_outlined,
              trailing: RadioGroup<String>(
                groupValue: _recipe?.id,
                onChanged: (_) => setState(() => _recipe = recipe),
                child: Radio(value: recipe.id),
              ),
              onTap: () => setState(() => _recipe = recipe),
            ),
          if (_recipe case final recipe?)
            AppCard(
              color: context.colors.primarySoft,
              child: Text('Đã chọn: ${recipe.name}'),
            ),
          AppButton(
            label: 'Lưu kế hoạch bữa ăn',
            isLoading: _saving,
            onPressed: _recipe == null
                ? null
                : () async {
                    setState(() => _saving = true);
                    final ok = await marketAction(context, ref, 'meal.save', {
                      'recipeId': _recipe!.id,
                      'slot': _slot.value,
                      'date': widget.day,
                    });
                    if (!context.mounted || !mounted) return;
                    if (ok) {
                      Navigator.pop(context);
                    } else {
                      setState(() => _saving = false);
                    }
                  },
          ),
        ],
      );
    },
  );
}

String _recipeNote(MarketRecord row) =>
    "${row.number('minutes')} phút · ${row.number('match')}% nguyên liệu";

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
        title: widget.savedOnly ? 'Công thức đã lưu' : 'Gợi ý món ăn',
        subtitle: widget.savedOnly
            ? 'Món yêu thích của gia đình'
            : 'Dựa trên nguyên liệu sẵn có',
        back: true,
        onRefresh: () => marketRefresh(ref),
        children: [
          if (!widget.savedOnly) ...[
            HeroCard(
              title: 'Ăn ngon, ít lãng phí',
              caption: "${data.rows('fridge').length} nguyên liệu trong tủ",
            ),
            MarketPills(
              labels: const ['Phù hợp nhất', 'Dưới 30 phút'],
              selected: _filter,
              onSelected: (index) => setState(() => _filter = index),
            ),
          ],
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
              onTap: () => pushMarket(context, _RecipeDetail(id: recipe.id)),
            ),
          AppButton(
            label: 'Tạo công thức mới',
            icon: Icons.add,
            onPressed: () => _editRecipe(context, ref, data),
          ),
        ],
      );
    },
  );
}

class _RecipeDetail extends StatelessWidget {
  const _RecipeDetail({required this.id});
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
      final placeholder = Center(
        child: Icon(
          Icons.restaurant_menu_outlined,
          size: 62,
          color: context.colors.primaryStrong,
        ),
      );
      final imageId = recipe.text('imageId');
      final imageUrl = recipe.text('imageUrl');
      final photo = imageId.isEmpty
          ? null
          : ref.watch(marketImageProvider(imageId));
      return MarketPage(
        title: 'Chi tiết công thức',
        back: true,
        children: [
          AppCard(
            color: context.colors.primarySoft,
            child: SizedBox(
              width: double.infinity,
              height: 146,
              child:
                  photo?.when(
                    data: (bytes) => Image.memory(
                      bytes,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => placeholder,
                    ),
                    error: (_, _) => placeholder,
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                  ) ??
                  (imageUrl.isEmpty
                      ? placeholder
                      : Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => placeholder,
                        )),
            ),
          ),
          Text(recipe.name, style: Theme.of(context).textTheme.headlineSmall),
          Text("${_recipeNote(recipe)} · ${recipe.number('servings')} người"),
          Text('Nguyên liệu', style: Theme.of(context).textTheme.titleLarge),
          for (final ingredient in recipe.rows('ingredients'))
            MarketRow(
              title: ingredient.name,
              subtitle:
                  "${ingredient.number('quantity')} ${ingredient.text('unit')}",
              icon: ingredient.flag('available')
                  ? Icons.check_circle_outline
                  : Icons.eco_outlined,
            ),
          Text(
            'Các bước chế biến',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          AppCard(child: Text(recipe.text('instructions'))),
          AppButton(
            label: recipe.flag('saved') ? 'Bỏ lưu công thức' : 'Lưu công thức',
            icon: Icons.bookmark_border,
            onPressed: () => marketAction(context, ref, 'recipe.favorite', {
              'id': recipe.id,
              'saved': !recipe.flag('saved'),
            }),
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
