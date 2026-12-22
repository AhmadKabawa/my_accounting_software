# WorkPanel

Use for contextual tasks, read-only views and history. The feature owns permission and scope resolution; Core owns the panel geometry, close flow and sizing. Open only through an explicit user action.

- Do not use overlay portals for a persistent task panel. Dock within the content row if the actual width leaves the minimum table width; tablet uses a 40% dock when it fits. Use the Core sheet otherwise.
- Width presets, minimum table width, height cap and resize handle are `AppComponentSize` tokens. Height follows content within available parent constraints, not window height.
- `WorkPanelController<T>` accepts opaque typed scope, persists width by user/module when settings are provided, and does not replace dirty requests. A close request on a dirty form exposes keep/discard controls.
- `WorkPanelShell` keeps identity and scope above the scrollable module, with impact and execution controls. Immediate vs draft semantics must be visible. The caller must enforce capability, permission, and mutation semantics.
- A draft row editor does not post; use Close while preserving its parent draft. Do not equate closing with saving the product.
- Mobile sheets must use `WorkPanelHost.showSheet` and provide an explicit dismissal path; prevent barrier/gesture dismissal for an unsaved editor.
- A task is not considered visually verified until the four widths, both directions, and both themes are checked.

See the [design brief](../briefs/product-work-panel.md).

- B9 product-list measurement loading is separately capability-gated by `AppConfig.productRollups` (`PRODUCT_ROLLUPS`, default false). A successful aggregate response does not imply the task-panel rollout is enabled. No variant fetch is required for closed list rows.

Context launches use the composition-root `ProductTaskLauncher.open` port (module ID, product ID, nullable explicit variant ID set). A null set is the whole product; an empty set never broadens scope. Module availability and view permission are rechecked on open. The sheet can be dismissed when clean; drag is disabled to keep pending edits protected by the task's route pop guard.

A non-mutating module uses `WorkPanelSaveMode.readOnly` and omits the execute callback. Register it with an explicit read-only module contract; never label a read-only panel as an immediate or draft save.
