import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/repositories/recipe_repository.dart';
import 'services/cookiva_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final state = CookivaState(
    recipeRepository: createDefaultRecipeRepository(),
  );
  await state.initialize();

  runApp(CookivaApp(state: state));
}
