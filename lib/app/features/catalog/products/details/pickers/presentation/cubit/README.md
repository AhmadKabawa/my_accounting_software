# CAT-02 shared lookup picker state

- `LookupPickerCubit` is created per picker through `registerPickersDi()`; it owns debounce, request-version protection, page loading, retry, and the selected ID set.
- Search debounce is 300 ms. A newer query invalidates in-flight older responses immediately.
- Brands and categories use server pagination. Categories remain a flat result set; the optional parent filter is sent only when selected.
- Small reference lists are loaded locally and filtered in memory. Active rows are the default; callers can explicitly request inactive rows through `LookupQuery.activeOnly=false`.
- Selection is independent from the current result page and is not cleared by search, pagination, or refresh.
