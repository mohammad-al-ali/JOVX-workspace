# JOVX Partners Discovery v0.16.9

Rebuild of the Member app Partners tab on top of v0.16.8.

## Visual direction
- Soft Ivory JOVX canvas.
- Header + location pill + search.
- Fixed JOVX categories: all, food, phones, health, entertainment, shopping, services.
- Category summary banner with partner count and max discount.
- Compact tools for map, sorting, and filters.
- Responsive partner grid (2 columns on normal phones, 1 on narrow screens).
- Partner cards prioritize image + discount + name + open status + distance + favorite.

## Behavior preserved
- Existing catalog/backend source.
- Partner favorites.
- Search.
- Smart ordering and nearby calculation.
- Partner details navigation.
- partners_sponsored advertising placement.
- Pull-to-refresh.

## Added behavior
- Open-now filter.
- Real OpenStreetMap bottom sheet using existing flutter_map dependency when branch coordinates exist.
- Category counts and category max-discount summary.

No backend/schema changes were made in this package.
