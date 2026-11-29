import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/category/domain/category_search_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const drinks = CategoryData(id: '1', name: 'Drinks');
  const snacks = CategoryData(id: '2', name: 'Snacks');
  const unnamed = CategoryData(id: '3');
  const all = [drinks, snacks, unnamed];

  test('blank query keeps every category', () {
    expect(filterCategoriesBySearch(all, ''), same(all));
    expect(filterCategoriesBySearch(all, '  '), same(all));
  });

  test('matches the name case-insensitively as you type', () {
    expect(filterCategoriesBySearch(all, 'dr'), [drinks]);
    expect(filterCategoriesBySearch(all, 'SNA'), [snacks]);
    expect(filterCategoriesBySearch(all, 'ack'), [snacks]);
  });

  test('no match gives an empty list; unnamed categories never match', () {
    expect(filterCategoriesBySearch(all, 'zzz'), isEmpty);
  });
}
