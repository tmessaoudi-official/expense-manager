import 'package:material_ui/material_ui.dart';

/// The pictures a category or an account can have. The ledger keeps the name.
enum LookIcon {
  home(Icons.home_outlined),
  building(Icons.apartment),
  energy(Icons.bolt),
  water(Icons.water_drop_outlined),
  sofa(Icons.chair_outlined),
  shield(Icons.shield_outlined),
  food(Icons.restaurant),
  basket(Icons.shopping_basket_outlined),
  bakery(Icons.bakery_dining_outlined),
  coffee(Icons.local_cafe_outlined),
  transport(Icons.directions_bus_outlined),
  car(Icons.directions_car_outlined),
  taxi(Icons.local_taxi_outlined),
  parking(Icons.local_parking),
  fuel(Icons.local_gas_station_outlined),
  health(Icons.medical_services_outlined),
  pharmacy(Icons.medication_outlined),
  phone(Icons.phone_iphone),
  internet(Icons.wifi),
  screen(Icons.live_tv),
  family(Icons.family_restroom),
  child(Icons.child_care),
  school(Icons.school_outlined),
  gift(Icons.card_giftcard),
  person(Icons.person_outline),
  clothes(Icons.checkroom),
  pets(Icons.pets),
  leisure(Icons.theater_comedy_outlined),
  sport(Icons.sports_soccer),
  books(Icons.menu_book_outlined),
  travel(Icons.flight_outlined),
  bank(Icons.account_balance_outlined),
  savings(Icons.savings_outlined),
  cash(Icons.payments_outlined),
  card(Icons.credit_card),
  wallet(Icons.account_balance_wallet_outlined),
  loan(Icons.request_quote_outlined),
  tools(Icons.build_outlined),
  income(Icons.south_west),
  transfer(Icons.swap_horiz),
  other(Icons.category_outlined);

  new(this.icon);

  final IconData icon;

  static LookIcon of(String? name) => values.asNameMap()[name] ?? other;
}

/// The colours a category or an account can have, each for a light and a dark
/// screen. The words beside them carry the meaning (`SET-004`).
enum LookColour {
  blue(Color(0xFF1B5A94), Color(0xFF9CC9F5)),
  teal(Color(0xFF00696B), Color(0xFF7FD4D4)),
  green(Color(0xFF3A6A1E), Color(0xFFA6D589)),
  orange(Color(0xFFA84C06), Color(0xFFFFB68A)),
  red(Color(0xFFB02A37), Color(0xFFFFB3B1)),
  pink(Color(0xFF99386B), Color(0xFFFFAFD2)),
  purple(Color(0xFF6B4BA3), Color(0xFFD3BCFF)),
  indigo(Color(0xFF4A56A8), Color(0xFFBDC2FF)),
  brown(Color(0xFF7B5733), Color(0xFFEDBE92)),
  grey(Color(0xFF55606B), Color(0xFFBBC7D3));

  new(this._light, this._dark);

  final Color _light;
  final Color _dark;

  Color on(Brightness brightness) =>
      brightness == Brightness.light ? _light : _dark;

  static LookColour of(String? name) => values.asNameMap()[name] ?? grey;
}

/// A picture on a soft round of its colour.
class LookBadge extends StatelessWidget {
  const new({
    required this.icon,
    required this.colour,
    this.size = 40,
    super.key,
  });

  final LookIcon icon;
  final LookColour colour;
  final double size;

  @override
  Widget build(BuildContext context) =>
      IconBadge(icon: icon.icon, colour: colour, size: size);
}

/// The same, with a picture that no category has.
class IconBadge extends StatelessWidget {
  const new({
    required this.icon,
    required this.colour,
    this.size = 40,
    super.key,
  });

  final IconData icon;
  final LookColour colour;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = colour.on(Theme.of(context).brightness);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: Icon(icon, size: size * 0.55, color: color),
      ),
    );
  }
}
