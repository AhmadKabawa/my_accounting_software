# Sidebar navigation UX audit

## Scope

Stabilize the shared desktop/tablet rail and phone drawer header, and make selecting the already active module non-destructive. This change is presentation/navigation-only.

## Findings

- The desktop/tablet rail rendered its fold button conditionally. Modules without child pages therefore lost the header row and shifted every module icon vertically.
- The shell treated reselecting the active module differently at the branch root and on a nested page. On a nested page, the same rail tap called `goBranch(..., initialLocation: true)`, unexpectedly returning the user to the module root.
- The phone sidebar also conditionally omitted its toggle header, which could shift its list if a toggle callback is supplied only in some layouts.

## Changes

- Reserve a fixed-height header slot in both `AppDoubleSidebar` and `AppSidebar`; only the button visibility changes.
- Treat a tap on the currently active module as a panel-only action. When the panel is collapsible and the module has children, it toggles the panel; otherwise it is a no-op. It never resets the current route.
- Keep navigation to another module unchanged. Choosing a child page remains the explicit way to navigate within the current module.
- Keep the existing Overview row as the explicit route to the module landing page.

## Regression coverage

- Shell test: reselecting the active module from a nested detail route preserves the exact route.
- Shell test: rail icon vertical position is unchanged when switching between modules with and without a child panel.
- Existing AppSidebar tests continue to cover parent expansion/collapse without navigation, explicit Overview navigation, child selection, and collapsed mode.

## Verification

- Source and tests updated on `ahmad/sidebar-navigation-ux`, based on the latest `vscode` head at the start of this task (`ea26c7107a4dc11f7fd5da1c66db4ee2b14c587b`).
- CI status: pending draft pull-request workflow.
- No database, migrations, generated data, route registry, or feature modules changed.
- No merge performed.
