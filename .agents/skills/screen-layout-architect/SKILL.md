---
name: screen-layout-architect
description: Plan the structure, sizing, grouping, and responsive composition of Flutter application screens before implementation or substantial layout changes.
---

# Screen layout architect

## Purpose
Design the screen's information architecture and widget composition. Decide what belongs together, how much space each region deserves, and how the layout adapts to available space. This is a planning skill, not a visual-identity generator and not permission to implement.

## Preflight
1. Follow `AGENTS.md` Preflight and classify the route and independently usable sub-screens using `docs/ui/screen_type_decision.md`.
2. Read the selected recipe plus applicable `docs/ui/layout_rules.md`, `screen_study_rules.md`, and `docs/design/SCREEN_BUILD_PLAYBOOK.md` only when their triggers apply.
3. Inspect the actual Core components and screen patterns that fit the task. Do not design around an API that has not been verified.
4. Establish primary task, data density, permissions, actions, states, and navigation. Flag missing contracts rather than inventing controls.

For a design request that names the external advisor, consult [UI UX Pro Max](../ui-ux-pro-max/SKILL.md) after the matching project recipe. Record the options in the Brief and keep the project tokens and component contracts.

## Architecture decisions
- **Page frame:** Define the page header, breadcrumb/context, main content region, and persistent or contextual actions. Keep page-level composition thin.
- **Grouping:** Group controls by user intent and workflow, not by arbitrary visual symmetry. Separate independent tasks; keep tightly related fields/actions together. Avoid nesting cards or repeating headings and padding.
- **Content priority:** Order sections by task frequency and importance. Distinguish primary content, supporting context, and optional detail. Do not add summary cards, tabs, side panels, or alternate views unless they serve a real task and have data/contracts.
- **Width:** Specify whether content should be full-width, constrained, split-pane, or content-sized. Base the decision on actual data density and readability. Tables may use desktop width; forms and reading content should not stretch fields unnecessarily. Never invent pixel widths; use existing Core sizing APIs and constraints.
- **Composition:** Reuse existing Core templates/engines. Split feature widgets by cohesive responsibility and independent behavior, not by arbitrary line count. Keep pages orchestration-focused; keep business logic out of widgets. Avoid both monolithic widgets and needless one-widget-per-row fragmentation.
- **Actions:** Place primary, secondary, row-level, and destructive actions according to frequency, context, and risk. Avoid duplicate primary actions and controls that do not map to supported behavior.
- **States:** Reserve space and define composition for loading, empty, filtered-empty, error/retry, validation, busy/disabled, and permission states. Ensure scrolling content does not trap or hide important actions.

## Responsive plan
Use `ScreenEngine` and the actual available constraints as the source of responsive behavior. Do not add MediaQuery-based or hardcoded breakpoint systems beside it.
- **Phone:** Prioritize one clear reading/action flow; stack or reflow groups, keep primary actions reachable, and replace dense tables with an appropriate existing mobile presentation when supported.
- **Tablet:** Re-evaluate pane width and orientation; use the established 900 tablet threshold where applicable, but do not assume the whole window equals the content pane.
- **Desktop:** Use available width for meaningful parallel work (e.g. table plus contextual detail) only when it improves the task. Avoid stretched forms, excessive whitespace, and tiny text.
- For every target size, specify what moves, wraps, collapses, scrolls, or changes presentation. Check RTL/LTR, long Arabic/English labels, text scaling, landscape, and nested panes.

## Required deliverable before code
Provide a compact layout plan:
1. Screen purpose and primary journey.
2. A text/ASCII wireframe for desktop and phone (tablet if materially different).
3. Section map: order | purpose | content | existing Core component/engine | optional/required.
4. Width and responsive behavior for each major region.
5. Widget/component tree with ownership boundaries and rationale.
6. State, scrolling, and action placement plan.
7. Risks, missing contracts, and decisions requiring owner approval.
8. Verification matrix: phone/tablet/desktop, RTL/LTR, light/dark, loading/empty/error, long content.

Do not start Dart implementation until the Screen Design Brief and required owner decisions are satisfied. For reversible choices, recommend a default and explain why; do not block on cosmetic preferences.

## Project constraints
- Authority order: tests/guards, `AGENTS.md`, applicable project docs, project skills, then external guidance.
- Respect Feature-first boundaries, GetIt/Cubit/Dio conventions, `context.ui`, Core design tokens and components, AppKey localization, and the existing design language.
- Use `ScreenEngine`; preserve the project's 900 tablet threshold where applicable. Never introduce magic dimensions, spacing, colors, or motion values.
- CRUD lists must use the existing CRUD engine and the selected screen recipe. Do not create parallel list/form engines or bypass registered screen capabilities.
- Do not add dependencies, new design systems, speculative Core abstractions, fake content, or unsupported backend actions.
- Do not change data contracts, permissions, or business rules as a layout decision. Flag gaps and route them through the project's existing decision process.
- Keep the plan concise and proportional to the screen. A simple screen does not need an elaborate architecture document.
