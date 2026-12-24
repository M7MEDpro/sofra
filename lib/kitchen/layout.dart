import 'dart:ui';

/// Where things live. The table and the stove are one tall room; a vessel's
/// place is a centre and a size in whichever half it's in.
class Spot {
  const Spot(this.at, this.size);

  final Offset at;
  final double size;
}

/// Plates on the table, by how many there are. Fractions of the table's width
/// and height; sizes are fractions of width. Uneven on purpose: a table where
/// every plate matches looks like a menu.
const _table = <int, List<(double, double, double)>>{
  1: [(.50, .50, .84)],
  2: [(.34, .32, .66), (.68, .74, .62)],
  3: [(.32, .30, .62), (.78, .47, .48), (.38, .80, .52)],
  4: [(.31, .27, .60), (.80, .22, .46), (.71, .70, .58), (.20, .76, .46)],
  5: [
    (.29, .23, .54),
    (.77, .20, .46),
    (.70, .62, .54),
    (.19, .63, .42),
    (.40, .90, .36),
  ],
};

Spot plateSpot(int i, int count, Rect table) {
  final (x, y, s) = _table[count.clamp(1, 5)]![i];
  return Spot(
    Offset(table.left + x * table.width, table.top + y * table.height),
    // A crowded table is a shorter one; the plates shrink before they collide
    // with what's written above and below them.
    s * table.width * (table.height / 385).clamp(0.6, 1.0),
  );
}

Spot burnerSpot(int i, int count, Rect hob) {
  if (count == 1) return Spot(hob.center, hob.width * .66);
  if (count == 2) {
    return Spot(
      Offset(
        hob.left + hob.width * (i == 0 ? .30 : .70),
        hob.top + hob.height * (i == 0 ? .27 : .73),
      ),
      hob.width * .52,
    );
  }
  final col = i % 2, row = i ~/ 2;
  final alone = count == 3 && i == 2;
  return Spot(
    Offset(
      hob.left + hob.width * (alone ? .5 : (col == 0 ? .255 : .745)),
      hob.top + hob.height * (row == 0 ? .235 : .735),
    ),
    hob.width * .43,
  );
}
