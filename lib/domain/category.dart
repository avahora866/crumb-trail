/// The fixed category a master recipe belongs to. Stored by [name] in
/// `recipe.category`.
enum RecipeCategory {
  breakfast('Breakfast'),
  lunchDinner('Lunch/Dinner'),
  dessert('Dessert'),
  snack('Snack'),
  beverage('Beverage');

  const RecipeCategory(this.label);
  final String label;

  /// The category stored as [key]; null for none or an unknown key.
  static RecipeCategory? fromKey(String? key) =>
      key == null ? null : values.asNameMap()[key];
}
