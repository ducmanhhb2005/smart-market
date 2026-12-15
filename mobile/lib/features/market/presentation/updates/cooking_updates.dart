import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/market_planning.dart';
import 'package:smart_market/features/market/market_update_service.dart';
import 'package:smart_market/features/market/presentation/market_widgets.dart';
import 'package:smart_market/features/market/presentation/recipe_cover.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_screen.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_widgets.dart';
import 'package:smart_market/ui/ui.dart';

typedef _Proposal = ({String prompt, List<PlannedDish> dishes});
typedef _Selection = ({
  _Proposal proposal,
  String? listId,
  Map<String, num> quantities,
});
typedef _Outcome = ({
  bool mealsRequested,
  bool shoppingRequested,
  bool mealsSaved,
  bool shoppingSaved,
  String? mealsError,
  String? shoppingError,
  String requestId,
  List<IngredientNeed> expected,
  _Selection selection,
});

class CookingUpdates extends ConsumerStatefulWidget {
  const CookingUpdates({
    super.key,
    required this.screen,
    required this.snapshot,
    this.data,
  });

  final MarketUpdateScreen screen;
  final MarketRecord snapshot;
  final Object? data;

  @override
  ConsumerState<CookingUpdates> createState() => _CookingUpdatesState();
}

class _CookingUpdatesState extends ConsumerState<CookingUpdates> {
  static const _samples = [
    'Lên thực đơn 3 ngày cho 4 người, ưu tiên dùng thực phẩm sắp hết hạn.',
    'Lên thực đơn 7 ngày cho 2 người và kiểm tra nguyên liệu còn thiếu.',
  ];
  final _input = TextEditingController();
  final _chat = <({String message, bool user, _Proposal? plan})>[];
  late _Proposal _proposal = switch (widget.data) {
    final _Proposal proposal => proposal,
    final _Selection selection => selection.proposal,
    final _Outcome result => result.selection.proposal,
    _
        when widget.screen == MarketUpdateScreen.s43 ||
            widget.screen == MarketUpdateScreen.s44 =>
      (
        prompt: '',
        dishes: weekMeals(
          widget.snapshot,
          widget.data is DateTime ? widget.data as DateTime : DateTime.now(),
        ),
      ),
    _ => (prompt: _samples.first, dishes: <PlannedDish>[]),
  };
  late String? _listId = switch (widget.data) {
    final _Selection selection => selection.listId,
    final _Outcome result => result.selection.listId,
    _ => widget.snapshot.rows('lists').firstOrNull?.id,
  };
  late bool _saveMeals = widget.screen == MarketUpdateScreen.n71;
  late bool _saveShopping =
      widget.screen == MarketUpdateScreen.s44 ||
      (widget.data is _Selection &&
          (widget.data as _Selection).quantities.isNotEmpty);
  late Map<String, num> _quantities = switch (widget.data) {
    final _Selection selection => {...selection.quantities},
    final _Outcome result => {...result.selection.quantities},
    _ => _defaults(),
  };

  var _variation = 0;
  late var _servings =
      (widget.data is String
              ? recipeById(widget.data as String)
              : recipes.firstOrNull)
          ?.number('servings')
          .clamp(1, 100)
          .toInt() ??
      4;
  var _search = '';
  var _filter = 0;
  var _busy = false;
  String? _error;

  MarketRecord get snapshot => widget.snapshot;
  Iterable<MarketRecord> get recipes => snapshot.rows('recipes');
  List<MarketRecord> get lists => snapshot.rows('lists');
  MarketRecord? recipeById(String id) =>
      recipes.where((recipe) => recipe.id == id).firstOrNull;
  MarketRecord? get _target =>
      lists.where((list) => list.id == _listId).firstOrNull;
  List<MarketRecord> get _ingredients =>
      mealIngredients(_proposal.dishes, snapshot);
  List<IngredientNeed> get _needs =>
      ingredientNeeds(_ingredients, snapshot, list: _target);

  Map<String, num> _defaults() => {
    for (final need in _needs)
      if (need.missing > 0 && !need.unitConflict) need.key: need.missing,
  };

  _Selection get _selection => (
    proposal: _proposal,
    listId: _listId,
    quantities: Map.unmodifiable(_quantities),
  );

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _suggest() async {
    final message = _input.text.trim();
    if (message.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _chat.add((message: message, user: true, plan: null));
      _input.clear();
    });
    try {
      final response = await ref
          .read(marketUpdateServiceProvider)
          .suggest(message);
      final plan = (prompt: message, dishes: response.dishes);
      if (!mounted) return;
      setState(() {
        _proposal = plan;
        _chat.add((
          message: response.message,
          user: false,
          plan: response.dishes.isEmpty ? null : plan,
        ));
      });
    } on Object catch (error) {
      if (!mounted) return;
      _input.text = message;
      setState(() => _error = updateError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _regenerate() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final response = await ref
          .read(marketUpdateServiceProvider)
          .suggest(
            _proposal.prompt,
            previous: _proposal.dishes
                .map((dish) => dish.recipeId)
                .toSet()
                .toList(),
            variation: ++_variation,
          );
      if (!mounted) return;
      if (response.dishes.isEmpty) {
        setState(() => _error = response.message);
      } else {
        setState(
          () => _proposal = (prompt: _proposal.prompt, dishes: response.dishes),
        );
      }
    } on Object catch (error) {
      if (mounted) setState(() => _error = updateError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editDish(int index) async {
    final dish = _proposal.dishes[index];
    var recipeId = dish.recipeId;
    var slot = dish.slot;
    var count = dish.servings;
    final day = ValueNotifier(DateTime.parse(dish.date));
    final dishKey = GlobalKey<FormState>();
    try {
      final changed = await showDialog<PlannedDish>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Sửa bữa · ${shownDate(dish.date)}'),
          content: Form(
            key: dishKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.sm,
                children: [
                  ValueListenableBuilder<DateTime>(
                    valueListenable: day,
                    builder: (context, date, _) => TextButton.icon(
                      icon: const Icon(Icons.calendar_today_outlined, size: 18),
                      label: Text('Ngày áp dụng · ${shownDate(planDay(date))}'),
                      onPressed: () async {
                        final selected = await showDatePicker(
                          context: context,
                          initialDate: date,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (context.mounted && selected != null) {
                          day.value = selected;
                        }
                      },
                    ),
                  ),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: recipeId,
                    decoration: const InputDecoration(labelText: 'Món ăn'),
                    items: [
                      for (final recipe in recipes)
                        DropdownMenuItem(
                          value: recipe.id,
                          child: Text(recipe.name),
                        ),
                    ],
                    onChanged: (value) => recipeId = value ?? dish.recipeId,
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: slot,
                    decoration: const InputDecoration(labelText: 'Bữa ăn'),
                    items: [
                      for (final entry in mealSlots.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                    ],
                    onChanged: (value) => slot = value ?? dish.slot,
                  ),
                  TextFormField(
                    initialValue: '$count',
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Số khẩu phần',
                    ),
                    validator: (value) {
                      final number = int.tryParse(value ?? '');
                      return number == null || number < 1 || number > 100
                          ? 'Nhập từ 1 đến 100.'
                          : null;
                    },
                    onSaved: (value) => count = int.parse(value ?? ''),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () {
                if (dishKey.currentState?.validate() != true) return;
                dishKey.currentState?.save();
                Navigator.pop(context, (
                  date: planDay(day.value),
                  slot: slot,
                  recipeId: recipeId,
                  servings: count,
                ));
              },
              child: const Text('Áp dụng'),
            ),
          ],
        ),
      );
      if (!mounted || changed == null) return;
      final duplicate = _proposal.dishes.indexed.any(
        (entry) =>
            entry.$1 != index &&
            entry.$2.date == changed.date &&
            entry.$2.slot == changed.slot &&
            entry.$2.recipeId == changed.recipeId,
      );
      if (duplicate) {
        showAppToast(context, 'Món này đã có trong bữa ăn.', isError: true);
        return;
      }
      setState(() {
        final dishes = [..._proposal.dishes]..[index] = changed;
        _proposal = (prompt: _proposal.prompt, dishes: dishes);
      });
    } finally {
      day.dispose();
    }
  }

  Future<void> _editAmount(IngredientNeed need) async {
    final amount = TextEditingController(
      text: updateAmount(_quantities[need.key] ?? need.missing),
    );
    try {
      final value = await showDialog<num>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(need.name),
          content: TextField(
            controller: amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Số lượng cần mua (${need.unit})',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            TextButton(
              child: const Text('Áp dụng'),
              onPressed: () {
                final entered = updateNumber(amount.text);
                if (entered != null && entered > 0) {
                  Navigator.pop(context, entered);
                } else {
                  showAppToast(
                    context,
                    'Nhập số lượng lớn hơn 0.',
                    isError: true,
                  );
                }
              },
            ),
          ],
        ),
      );
      if (!mounted || value == null) return;
      setState(() => _quantities[need.key] = value);
    } finally {
      amount.dispose();
    }
  }

  Future<void> _confirm({_Outcome? previous}) async {
    if (_busy) return;
    final selection = previous?.selection ?? _selection;
    final mealsRequested = previous?.mealsRequested ?? _saveMeals;
    final shoppingRequested = previous?.shoppingRequested ?? _saveShopping;
    final expected = previous?.expected ?? _needs;
    final requestId = previous?.requestId ?? marketRequestId();
    var mealsSaved = previous?.mealsSaved ?? false;
    var shoppingSaved = previous?.shoppingSaved ?? false;
    String? mealsError;
    String? shoppingError;
    setState(() => _busy = true);
    final service = ref.read(marketUpdateServiceProvider);
    if (mealsRequested && !mealsSaved) {
      try {
        await service.saveMeals(selection.proposal.dishes);
        mealsSaved = true;
      } on Object catch (error) {
        mealsError = updateError(error);
      }
    }
    if (shoppingRequested && !shoppingSaved && selection.listId != null) {
      try {
        await service.addShortage(
          listId: selection.listId!,
          expected: expected,
          quantities: selection.quantities,
          dishes: selection.proposal.dishes,
          requestId: requestId,
        );
        shoppingSaved = true;
      } on Object catch (error) {
        shoppingError = updateError(error);
      }
    }
    if (!mounted) return;
    ref.invalidate(marketProvider);
    setState(() => _busy = false);
    final _Outcome result = (
      mealsRequested: mealsRequested,
      shoppingRequested: shoppingRequested,
      mealsSaved: mealsSaved,
      shoppingSaved: shoppingSaved,
      mealsError: mealsError,
      shoppingError: shoppingError,
      requestId: requestId,
      expected: expected,
      selection: selection,
    );
    if (widget.screen == MarketUpdateScreen.n72) {
      setState(() => _retryResult = result);
    } else {
      openUpdate(context, MarketUpdateScreen.n72, data: result);
    }
  }

  _Outcome? _retryResult;

  Widget _searchPage() {
    final query = searchFood(_search);
    final matched =
        recipes
            .where(
              (recipe) =>
                  (searchFood(recipe.name).contains(query) ||
                      recipe
                          .rows('ingredients')
                          .any(
                            (row) => searchFood(row.name).contains(query),
                          )) &&
                  (_filter != 1 || recipe.number('minutes') <= 30) &&
                  (_filter != 2 || recipe.flag('saved')),
            )
            .toList()
          ..sort((a, b) => b.number('match').compareTo(a.number('match')));
    return UpdatePage(
      screen: widget.screen,
      detail: 'Tìm theo tên món hoặc nguyên liệu',
      action: UpdateAction(
        'Hỏi trợ lý đi chợ',
        () => openUpdate(context, MarketUpdateScreen.n68),
      ),
      children: [
        TextField(
          onChanged: (value) => setState(() => _search = value),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            labelText: 'Tìm công thức',
          ),
        ),
        MarketPills(
          labels: const ['Phù hợp nhất', '30 phút trở xuống', 'Đã lưu'],
          selected: _filter,
          onSelected: (value) => setState(() => _filter = value),
        ),
        if (matched.isEmpty)
          const UpdateEmpty(
            'Chưa tìm thấy công thức',
            'Thử một tên món hoặc nguyên liệu khác.',
            Icons.search_off,
          ),
        for (final recipe in matched)
          MarketRow(
            title: recipe.name,
            subtitle:
                "${recipe.number('minutes')} phút · ${recipe.number('servings')} khẩu phần",
            icon: Icons.menu_book_outlined,
            lead: _thumbnail(recipe),
            onTap: () =>
                openUpdate(context, MarketUpdateScreen.s39, data: recipe.id),
          ),
        TextButton(
          onPressed: () => openUpdate(context, MarketUpdateScreen.s43),
          child: const Text('Xem nguyên liệu từ thực đơn tuần này'),
        ),
      ],
    );
  }

  Widget _thumbnail(MarketRecord recipe) => ClipRRect(
    borderRadius: AppRadius.controlBorder,
    child: SizedBox.square(
      dimension: AppSizes.minTapTarget,
      child: RecipePhoto(recipe: recipe),
    ),
  );

  Widget _portion() {
    final id = widget.data;
    final recipe = id is String ? recipeById(id) : recipes.firstOrNull;
    if (recipe == null) {
      return UpdatePage(
        screen: widget.screen,
        children: const [
          UpdateEmpty(
            'Chưa có công thức',
            'Tạo công thức trước khi chỉnh khẩu phần.',
            Icons.menu_book_outlined,
          ),
        ],
      );
    }
    final PlannedDish dish = (
      date: planDay(DateTime.now()),
      slot: 'dinner',
      recipeId: recipe.id,
      servings: _servings,
    );
    final needs = ingredientNeeds(mealIngredients([dish], snapshot), snapshot);
    return UpdatePage(
      screen: widget.screen,
      detail: "${recipe.name} · ${recipe.number('minutes')} phút",
      action: UpdateAction(
        'Dùng món này cho bữa tối',
        () => openUpdate(
          context,
          MarketUpdateScreen.s42,
          data: (prompt: recipe.name, dishes: [dish]),
        ),
      ),
      children: [
        ClipRRect(
          borderRadius: AppRadius.heroBorder,
          child: SizedBox(height: 140, child: RecipePhoto(recipe: recipe)),
        ),
        AppCard(
          child: Row(
            children: [
              const Expanded(child: Text('Số khẩu phần')),
              IconButton(
                tooltip: 'Giảm khẩu phần',
                onPressed: _servings <= 1
                    ? null
                    : () => setState(() => _servings--),
                icon: const Icon(Icons.remove),
              ),
              Text('$_servings'),
              IconButton(
                tooltip: 'Tăng khẩu phần',
                onPressed: _servings >= 100
                    ? null
                    : () => setState(() => _servings++),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        const MarketSectionTitle('Định lượng theo khẩu phần'),
        for (final need in needs) _needRow(need),
      ],
    );
  }

  Widget _assistant() => UpdatePage(
    screen: widget.screen,
    detail: 'Lập thực đơn từ công thức và thực phẩm trong tủ',
    action: UpdateAction('Tạo đề xuất thực đơn', _suggest, busy: _busy),
    children: [
      if (_chat.isEmpty) ...[
        const MarketSectionTitle('Gợi ý yêu cầu'),
        for (final sample in _samples)
          AppCard(onTap: () => _input.text = sample, child: Text(sample)),
      ],
      for (final entry in _chat)
        AppCard(
          color: entry.user ? context.colors.primarySoft : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              MarketSectionTitle(entry.user ? 'Bạn' : 'Trợ lý đi chợ'),
              Text(entry.message),
              if (entry.plan case final proposal?)
                TextButton(
                  onPressed: () => openUpdate(
                    context,
                    MarketUpdateScreen.n69,
                    data: proposal,
                  ),
                  child: const Text('Xem thực đơn đề xuất'),
                ),
            ],
          ),
        ),
      if (_busy) const UpdateNote('Đang đối chiếu công thức và tồn kho…'),
      if (_error case final error?) UpdateNote(error, warning: true),
      TextField(
        controller: _input,
        minLines: 2,
        maxLines: 4,
        enabled: !_busy,
        maxLength: 500,
        decoration: const InputDecoration(
          labelText: 'Bạn muốn lên thực đơn ra sao?',
        ),
      ),
      const UpdateNote('Đề xuất chỉ được lưu sau khi bạn xác nhận.'),
    ],
  );

  Widget _plan() {
    final dishes = _proposal.dishes;
    final week = dishes.map((row) => row.date).toSet().toList()..sort();
    return UpdatePage(
      screen: widget.screen,
      detail: dishes.isEmpty
          ? 'Chưa có món cho đề xuất'
          : '${week.length} ngày · ${dishes.length} món theo bữa',
      action: UpdateAction(
        'Tiếp tục: kiểm tra nguyên liệu',
        dishes.isEmpty
            ? null
            : () =>
                  openUpdate(context, MarketUpdateScreen.n70, data: _proposal),
      ),
      children: [
        const UpdateNote(
          'Bạn có thể thay món và chỉnh khẩu phần trước khi xác nhận.',
          title: 'Đề xuất',
        ),
        if (dishes.isEmpty)
          const UpdateEmpty(
            'Chưa có món phù hợp',
            'Thêm công thức rồi tạo lại đề xuất.',
            Icons.menu_book_outlined,
          ),
        for (final day in week) ...[
          MarketSectionTitle(shownDate(day)),
          for (final (index, dish) in dishes.indexed)
            if (dish.date == day && recipeById(dish.recipeId) != null)
              MarketRow(
                title: recipeById(dish.recipeId)!.name,
                subtitle:
                    "${mealSlots[dish.slot]} · ${dish.servings} khẩu phần · ${recipeById(dish.recipeId)!.number('minutes')} phút\n${recipeById(dish.recipeId)!.rows('ingredients').map((item) => item.name).join(', ')}\nĐủ ${recipeById(dish.recipeId)!.number('match')}% nguyên liệu gốc",
                icon: Icons.restaurant_outlined,
                lead: _thumbnail(recipeById(dish.recipeId)!),
                onTap: () => _editDish(index),
                trailing: IconButton(
                  tooltip: 'Sửa món',
                  onPressed: () => _editDish(index),
                  icon: const Icon(Icons.edit_outlined),
                ),
              ),
        ],
        TextButton.icon(
          onPressed: _busy ? null : _regenerate,
          icon: const Icon(Icons.refresh),
          label: const Text('Tạo lại đề xuất'),
        ),
        if (_busy) const UpdateNote('Đang chuẩn bị đề xuất thực đơn…'),
        if (_error case final error?) UpdateNote(error, warning: true),
      ],
    );
  }

  Widget _needRow(IngredientNeed need, {bool editable = false}) {
    final selectable = editable && need.missing > 0 && !need.unitConflict;
    return MarketRow(
      title: need.name,
      icon: Icons.eco_outlined,
      lead: UpdateFoodPhoto(need.name),
      subtitle:
          'Cần ${updateAmount(need.required)} ${need.unit} · Trong tủ ${updateAmount(need.inStock)} ${need.unit}'
          '${need.onList > 0 ? '\nĐã có ${updateAmount(need.onList)} ${need.unit} trong danh sách' : ''}'
          '${need.unitConflict
              ? '\nCó đơn vị chưa thể quy đổi'
              : need.missing > 0
              ? '\nCần mua ${updateAmount(_quantities[need.key] ?? need.missing)} ${need.unit}'
              : '\nĐã đủ'}',
      onTap: selectable ? () => _editAmount(need) : null,
      trailing: selectable
          ? Checkbox(
              value: _quantities.containsKey(need.key),
              semanticLabel: 'Chọn ${need.name}',
              onChanged: (selected) => setState(() {
                if (selected == true) {
                  _quantities[need.key] = need.missing;
                } else {
                  _quantities.remove(need.key);
                }
              }),
            )
          : null,
    );
  }

  void _selectList(String? value) => setState(() {
    final previous = {for (final need in _needs) need.key: need};
    final chosen = _quantities;
    _listId = value;
    _quantities = {
      for (final need in _needs)
        if (need.missing > 0 && !need.unitConflict)
          if (chosen[need.key] case final quantity?)
            need.key:
                (quantity + need.missing - (previous[need.key]?.missing ?? 0))
                    .clamp(.001, 1000000)
          else if ((previous[need.key]?.missing ?? 0) == 0)
            need.key: need.missing,
    };
  });

  Widget _destination() => DropdownButtonFormField<String>(
    key: ValueKey(_listId),
    isExpanded: true,
    initialValue: _target?.id,
    decoration: const InputDecoration(labelText: 'Danh sách đi chợ đích'),
    items: [
      for (final list in lists)
        DropdownMenuItem(value: list.id, child: Text(list.name)),
    ],
    onChanged: _busy ? null : _selectList,
  );

  Widget _needsPage() {
    final weekly = widget.screen == MarketUpdateScreen.s43;
    final needs = _needs;
    return UpdatePage(
      screen: widget.screen,
      detail: weekly
          ? 'Tổng hợp thực đơn tuần này'
          : 'Đối chiếu tổng định lượng với tủ lạnh và danh sách đã chọn',
      action: UpdateAction(
        weekly ? 'Tạo danh sách từ phần thiếu' : 'Kiểm tra trước khi lưu',
        _proposal.dishes.isEmpty
            ? null
            : () => openUpdate(
                context,
                weekly ? MarketUpdateScreen.s44 : MarketUpdateScreen.n71,
                data: _selection,
              ),
      ),
      children: [
        if (lists.isNotEmpty) _destination(),
        UpdateNote(
          'Cần mua thêm ${needs.where((need) => need.missing > 0).length} nguyên liệu.',
          title: 'Theo khẩu phần',
        ),
        if (needs.isEmpty)
          const UpdateEmpty(
            'Chưa có nguyên liệu cần tổng hợp',
            'Chọn món cho thực đơn trước.',
            Icons.eco_outlined,
          ),
        for (final need in needs) _needRow(need, editable: true),
      ],
    );
  }

  Widget _review() {
    final manual = widget.screen == MarketUpdateScreen.s44;
    final days = _proposal.dishes.map((dish) => dish.date).toSet().length;
    final owner = snapshot.child('family')?.flag('isOwner') == true;
    final canSave =
        owner &&
        (_saveMeals || _saveShopping) &&
        (!_saveMeals || _proposal.dishes.isNotEmpty) &&
        (!_saveShopping || (_target != null && _quantities.isNotEmpty));
    return UpdatePage(
      screen: widget.screen,
      detail: 'Chọn dữ liệu cần ghi nhận',
      action: UpdateAction(
        'Xác nhận lưu',
        canSave ? _confirm : null,
        busy: _busy,
      ),
      children: [
        UpdateNote(
          '$days ngày · ${_proposal.dishes.length} món · ${_quantities.length} nguyên liệu được chọn.',
          title: 'Tóm tắt đề xuất',
        ),
        if (!owner)
          const UpdateNote(
            'Cần quyền trưởng nhóm để lưu thực đơn hoặc danh sách.',
            warning: true,
          ),
        if (!manual)
          AppCard(
            padding: EdgeInsets.zero,
            child: CheckboxListTile(
              title: const Text('Lưu thực đơn vào Meal Planner'),
              subtitle: const Text('Lưu món theo ngày và bữa ăn đã chọn.'),
              value: _saveMeals,
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _saveMeals = value == true),
            ),
          ),
        if (!manual)
          AppCard(
            padding: EdgeInsets.zero,
            child: CheckboxListTile(
              title: const Text('Thêm nguyên liệu thiếu vào Shopping List'),
              subtitle: const Text('Kiểm tra mặt hàng trùng trước khi thêm.'),
              value: _saveShopping,
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _saveShopping = value == true),
            ),
          ),
        if (_saveShopping) ...[
          if (lists.isNotEmpty) _destination(),
          if (lists.isEmpty)
            TextButton(
              onPressed: () => openUpdate(context, MarketUpdateScreen.s14),
              child: const Text('Tạo danh sách đi chợ'),
            ),
          if (manual)
            for (final need in _needs.where((value) => value.missing > 0))
              _needRow(need, editable: true)
          else
            for (final need in _needs.where(
              (value) => _quantities.containsKey(value.key),
            ))
              MarketRow(
                title: need.name,
                subtitle:
                    '${updateAmount(_quantities[need.key] ?? 0)} ${need.unit}',
                icon: Icons.shopping_basket_outlined,
              ),
        ],
        const UpdateNote(
          'Xác nhận lưu sẽ gửi phần đã chọn. Tồn kho chỉ thay đổi khi nhập kho, ghi nhận đã dùng hoặc bỏ đi.',
        ),
      ],
    );
  }

  Widget _result() {
    final data = widget.data;
    final result = _retryResult ?? (data is _Outcome ? data : null);
    if (result == null) {
      return UpdatePage(
        screen: widget.screen,
        children: const [
          UpdateEmpty(
            'Chưa có lần lưu nào',
            'Kết quả xuất hiện sau khi xác nhận lưu.',
            Icons.pending_outlined,
          ),
        ],
      );
    }
    final failed = result.mealsError != null || result.shoppingError != null;
    final saved = result.mealsSaved || result.shoppingSaved;
    final title = failed
        ? (saved ? 'Đã lưu một phần' : 'Chưa lưu được')
        : 'Đã lưu thành công';
    return UpdatePage(
      screen: widget.screen,
      title: title,
      action: failed
          ? UpdateAction(
              'Thử lại phần chưa lưu',
              () => _confirm(previous: result),
              busy: _busy,
            )
          : result.mealsSaved
          ? UpdateAction(
              'Xem thực đơn vừa tạo',
              () => context.go(AppRoutes.meals),
            )
          : UpdateAction(
              'Xem danh sách đi chợ',
              () => openUpdate(
                context,
                MarketUpdateScreen.s20,
                data: result.selection.listId,
              ),
            ),
      children: [
        UpdateEmpty(
          'Kết quả ghi nhận',
          'Kết quả của từng nội dung đã chọn.',
          failed ? Icons.info_outline : Icons.check_rounded,
        ),
        if (ref.watch(marketUpdateServiceProvider).demo)
          const UpdateNote('Kết quả từ API giả lập của bản demo.'),
        if (result.mealsRequested)
          UpdateNote(
            result.mealsError ?? 'Các bữa đã được ghi nhận.',
            title: result.mealsSaved
                ? 'Đã lưu thực đơn'
                : 'Chưa xác nhận thực đơn',
            warning: !result.mealsSaved,
          ),
        if (result.shoppingRequested)
          UpdateNote(
            result.shoppingError ?? 'Nguyên liệu đã được thêm vào danh sách.',
            title: result.shoppingSaved
                ? 'Đã cập nhật danh sách'
                : 'Chưa cập nhật danh sách',
            warning: !result.shoppingSaved,
          ),
        if (result.mealsSaved && failed)
          TextButton(
            onPressed: () => context.go(AppRoutes.meals),
            child: const Text('Xem thực đơn vừa tạo'),
          ),
        if (result.shoppingSaved && (result.mealsSaved || failed))
          TextButton(
            onPressed: () => openUpdate(
              context,
              MarketUpdateScreen.s20,
              data: result.selection.listId,
            ),
            child: const Text('Xem danh sách đi chợ vừa cập nhật'),
          ),
        if (result.shoppingError != null)
          TextButton(
            onPressed: () => openUpdate(
              context,
              MarketUpdateScreen.n70,
              data: result.selection.proposal,
            ),
            child: const Text('Kiểm tra lại nguyên liệu'),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => switch (widget.screen) {
    MarketUpdateScreen.s34 => _searchPage(),
    MarketUpdateScreen.s39 => _portion(),
    MarketUpdateScreen.n68 => _assistant(),
    MarketUpdateScreen.s42 || MarketUpdateScreen.n69 => _plan(),
    MarketUpdateScreen.s43 || MarketUpdateScreen.n70 => _needsPage(),
    MarketUpdateScreen.s44 || MarketUpdateScreen.n71 => _review(),
    MarketUpdateScreen.n72 => _result(),
    _ => throw ArgumentError.value(widget.screen),
  };
}
