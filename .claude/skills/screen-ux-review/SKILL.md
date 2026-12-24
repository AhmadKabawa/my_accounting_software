---
name: screen-ux-review
description: Review an existing or proposed application screen for usability, information hierarchy, interaction clarity, accessibility, and responsive behavior before or after implementation. Does not generate a visual identity.
---

# Screen UX review

## Purpose
Act as a critical product UX reviewer, not a visual-identity generator. Preserve the established product language. Identify user friction and explain the smallest evidence-based improvements; do not redesign for novelty.

## Required context
1. Follow the repository `AGENTS.md` Preflight and screen-type decision tree. Read only the matching screen recipe and relevant UX/layout rules.
2. Establish the screen's user, primary task, secondary tasks, data contract, permissions, lifecycle, and navigation context from actual code/docs. Mark unknowns; never invent backend capabilities or user roles.
3. Inspect the current screen and neighboring flows when available. Separate observed facts from hypotheses. Do not treat a screenshot alone as proof of data behavior.

## Review dimensions
- **Task clarity:** Is the primary action obvious? Are labels, terminology, affordances, and action outcomes understandable?
- **Information hierarchy:** Does the most important information appear first? Are related fields/actions grouped? Is secondary information visually subordinate?
- **Cognitive load:** Are there redundant controls, repeated labels, unnecessary cards, excessive choices, competing primary actions, or decorative elements without task value?
- **Workflow:** Check the user's end-to-end path, navigation, back/breadcrumb behavior, confirmation, validation, recoverability, and prevention of destructive mistakes.
- **Data and states:** Review loading, initial empty, filtered empty, error/retry, partial data, disabled/busy, validation, and permission-denied states. Never recommend displaying fake values or actions unsupported by the real contract.
- **Accessibility and input:** Check readable text, contrast using existing theme tokens, semantic labels/tooltips, keyboard/focus order, touch targets, text scaling, and non-color-only status cues.
- **Responsive usability:** Assess narrow phone, phone, tablet, desktop, landscape, long translations/values, and constrained panes. Check whether information order and actions remain usable, not merely whether overflow is absent.
- **Consistency:** Reuse existing Core components, terminology, patterns, and design tokens. Report inconsistency only when it harms comprehension or violates project rules.

## Method
1. State the screen's primary user goal in one sentence.
2. Trace the most important user journey and identify friction points with file/widget references or screenshot evidence.
3. Rate each finding: **P0 blocker**, **P1 high**, **P2 moderate**, or **P3 polish**. Explain user impact and confidence; avoid subjective comments such as "looks bad" without a concrete reason.
4. Distinguish defects from optional enhancements. Do not turn every suggestion into a requirement.
5. Recommend no more than five high-value changes, ordered by impact and effort. Include what should remain unchanged.
6. If layout structure is unclear, hand off to `screen-layout-architect`; if the screen is already implemented, coordinate with `ui-review` for visual verification. Do not duplicate their implementation work.

## Output
- Screen / route and review scope
- Primary user goal
- Overall assessment (one concise paragraph)
- Findings table: priority | evidence/location | user impact | recommended change
- Responsive/state/accessibility gaps
- Keep / remove / simplify recommendations
- Open questions and unverified assumptions
- Suggested next step

## Project constraints
- The hierarchy of authority is tests/guards, `AGENTS.md`, applicable `docs/ui` and `docs/design`, project skills, then external guidance.
- Use `ScreenEngine` for responsive decisions; do not introduce independent breakpoints. Respect the project's tablet threshold of 900 where applicable and verify actual available pane constraints.
- Preserve `context.ui`, Core tokens/components, AppKey localization, RTL/LTR, light/dark themes, and existing architecture. Never prescribe raw colors, fixed spacing, or arbitrary dimensions.
- Do not add packages, new design systems, fake data, speculative backend actions, or unapproved Core APIs.
- A review is read-only unless the user explicitly asks for fixes. Record what could not be inspected or tested; never claim visual verification without evidence.
