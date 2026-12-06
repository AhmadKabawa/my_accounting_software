# CAT-02 shared lookup picker state

- `LookupPickerCubit` is created per picker through `registerPickersDi()`; it owns debounce, request-version protection, page loading, retry, refresh, and the selected ID set.
- Search debounce is 300 ms. A newer query or filter invalidates in-flight older responses immediately.
- When called from Core `SearchableDropdown`, use `searchImmediately` because that widget already debounces by 300 ms. Plain text fields use `search`.
- Brands and categories use server pagination. Brands sort by name; categories sort by `sort_order NULLS LAST, name, id`. Categories remain a flat result set; the optional parent filter is sent only when selected.
- Small reference lists are loaded locally and filtered in memory. Active rows are the default; callers can explicitly request inactive rows through `setActiveOnly(false)`.
- Selection is independent from the current result page and is not cleared by search, filter changes, pagination, or refresh. Pass selected item models to the category picker so selections from previous pages remain visible.
- No shared lookup cache is introduced; call `refresh()` after QuickCreate or a route returns.
# Cubit للمنتقيات

الفلاتر والترتيب من الخادم مدعومان في Core عبر `onQueryChanged` ويُفعَّلان حسب قدرات نوع الكتالوج.
