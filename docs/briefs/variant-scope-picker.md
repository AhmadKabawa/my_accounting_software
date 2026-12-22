# Screen Design Brief — VariantScope / ScopePicker
Purpose: choose the precise target of one product task, without a wall of shortcut buttons.
Hierarchy: scope type (whole, colors, sizes, intersection, variants), then applicable searchable fields, then N/M impact with an expandable selection list. No implicit selection change on opening. Labels identify color/sizes even without a swatch. Legacy draft row keys remain local and cannot be sent as server IDs.
Spacing: use token gaps, existing entity picker field density, and AppText roles; compact impact and details control on separate lines when constrained.
States: empty selection is explicit and cannot execute; empty intersection is not all; read-only fields disabled; context loading/error handled by parent. Partial exclusion reflects actual actionable target count, not selected rows. No network request.
360: one column, Core picker sheet. 600: stacked fields, Core picker adaptive placement. 900/1200: same hierarchy inside dock, Core picker popover where available. Selection list collapses to count, expansion scrolls inside parent. RTL uses direction-aware Core controls; dark/light use theme. 
Verification: resolver tests for zero, all, color, size, intersection, explicit and stale IDs; widget 40 variants/8 black. Test matrix with 360/600/900/1200, RTL/LTR and themes. No manual visual confirmation until Flutter runs.
