import 'awakening_test.dart' as awakening;
import 'duel_test.dart' as duel;
import 'home_test.dart' as home;
import 'routines_test.dart' as routines;

// Exercise all entry points in one native build.
void main() {
  home.main();
  duel.main();
  awakening.main();
  routines.main();
}
