---
name: wechat-report-design
description: Design and implement the EchoTrace WeChat group annual report frontend and offline HTML integration using the existing M2 statistics and M3 report configuration contract. Use for M4 report prototypes, themes, covers, charts, and export integration.
---

# WeChat report design

Use this skill for the EchoTrace Custom group annual report. The active project is the current M3-or-later checkout, with M3 baseline commit ac2eb13a0234f762d5f7d09ac4e48f5e39f60335. Respect the user's authorized stage. This skill provides design direction and implementation constraints; it does not independently authorize starting development, running functional tests, installing packages, or publishing code.

## Read the existing contract

- `lib/services/group_year.dart`: YearModule, Bucket, GroupYear.result; the sole source of business metrics.
- `lib/services/report_config.dart`: ReportConfig, engine, assemble, ReportPresets; preserve saved presets and schema 1.0.
- `lib/pages/group_year_page.dart`: existing editor, ordered preview, generation flow and document.
- `lib/widgets/annual_report/annual_report_html_renderer.dart`: upstream visual, HTML shell, CSS, word cloud, heatmap and PNG export reference.
- `lib/pages/annual_report_display_page.dart`: existing browser integration.
- Refer to the M4-1/M4-2 design document for proposals. Layout, time-range expansion, chart library, export strategy, and model collaboration need the user's product decisions before implementation if they have not yet been made.

## Visual inheritance and design objective

- Inherit the original warm-white background, WeChat green, restrained gold accent, large headline numbers, generous whitespace, thin dividers, readable chapter rhythm, and subtle motion.
- Design a coherent group-chat annual review with cover, dynamically ordered chapters, navigation, and closing page. Prefer readable chapter narratives, exact labels and compact expandable details over dashboard clutter. A long scrolling report is a proposed default, subject to the user's layout choice.
- Treat data as the visual focus. Avoid fictional memories, decorative values or text implying personal relationships unsupported by statistics. Use accessible text and interactions, clear charts and practical desktop/mobile reading.
- Cover title must support custom text plus default group name and period, subtitle and theme. Avoid overflow; handle long Chinese names and titles.

## Five module visual requirements

| ID | Rendering requirements |
| --- | --- |
| total | Hero message count, daily/monthly averages and active days. Type distribution only if show_types and types are supplied; retain unknown type IDs and accurate quantities. |
| trend | Plot unit and values for month, week, day, or hour. Use appropriate axis labels, tooltips, and scrolling/zoom for long series. Only show supplied grain; week boundaries follow M2. |
| ranking | Preserve returned ordering, counts, shares and Top N. Show other/unknown identities separately, support long names and complete accessible list. Never infer identity or recalculate percentages. |
| calendar | Day view is calendar grid with Monday-first weeks, month/year alignment and leap day. Month/week/weekday views use supplied buckets; zero and out-of-range blanks differ. Legend plus numeric details; no inferred 24×7 data. |
| keywords | Word size conveys supplied weight, exact count visible, full frequency list available even when compact cloud shows fewer terms. Respect limit/exclusions. No original message excerpts. |

Empty, zero, unknown and unavailable data have distinct presentation; do not fabricate any values. Frontend may format, interpolate colors and draw coordinates. Metric computation belongs to the existing Dart engine.

## Theme and cover presets

Use CSS tokens rather than disconnected per-module palettes. These are design defaults derived from the M4 analysis; follow any later user-approved refinements.

| Token | light | dark | ocean |
| --- | --- | --- | --- |
| background | #F9F8F6 | #111827 | #EFF6FA |
| surface | #FFFFFF | #1F2937 | #FFFFFF |
| text | #222222 | #F3F4F6 | #153047 |
| muted | #555555 | #CBD5E1 | #526B7A |
| primary | #078956 | #4ADE80 | #075884 |
| accent | #B7791F | #FBBF24 | #0E7490 |
| zero heat | #E8EDE8 | #303B45 | #E1EDF3 |

- classic: left-aligned headline and divider, echo the original.
- centered: centered title, group name and period, ample space.
- stripe: theme accent stripe at side/top, wide reading column.
- Support all nine combinations. Typography: local/system Chinese sans-serif, tabular numbers, responsive spacing and fluid headlines. Inherit HarmonyOS Sans SC only if distribution permission and file size are acceptable.
- Do not obscure meaningful chart marks with decoration. Motion should be brief, optional via prefers-reduced-motion, disabled for printing/export, and initialized after DOM construction. Provide touch, keyboard and screen-reader-friendly details.

## M3 contract and offline integration

Schema 1.0 config includes title, subtitle, cover, theme, modules (enabled IDs in order), parameters keyed by ID; preset storage remains separate from selected group and statistics. ReportConfig.assemble returns schema_version, group, year, timezone, title, subtitle, cover, theme, sections, notifications, duplicates. Each ordered section contains id, config, data. Use the sections array as the single source for chapter order, numbering, navigation, and export choices. Disabled sections produce no headings, empty placeholders or navigation entries. At least one selected section is required. Preserve unknown-version handling. Do not silently change schema or add an arbitrary date range: current M2 supports natural years only; seek authorized backend scope if the user requests a real arbitrary interval.

Generate a standalone UTF-8 HTML report that works after closing the Flutter app and moving the file, without network access. Use self-contained local CSS, JS, chart resources and embedded, safely serialized report data. No CDN, remote fonts, remote avatars, analytics, server-required fetch, or API calls. If a chart library is approved, use a fixed official distribution plus its licensing notices. Preserve native clipboard/print behavior where supported. Keep long-image/PDF handling consistent with the eventual approved export strategy; do not truncate long sections silently.

Treat names, titles, keywords and other text as untrusted. Use safe serialization for embedded JSON (including script terminators), textContent or safe DOM construction, and context-appropriate escaping. Include only necessary aggregate data; never include credentials, raw chat records, database paths, account identifiers or application logs. For shareable output, honor approved anonymization and explicitly exclude identifying source fields from the embedded data. Preserve existing EchoTrace MIT attribution.

## Prototype and backend responsibilities

Prototyping: use fictional/anonymous fixtures conforming to actual sections schema, design chapter layout, themes, covers, charts, reading/navigation/export interaction. Do not connect to actual databases or invent statistical contracts. If the user authorizes a separate frontend model, hand over this skill, schema, approved visual decisions and synthetic fixtures only.

Backend/Flutter: configure ReportConfig and ReportPresets, read the selected group with existing database services, aggregate in GroupYear, assemble the ordered document, handle rendering adapter (range labels, validation and approved privacy projection), resource packaging, preview and local file save. Reuse the existing renderer patterns and browser-launch path. Preserve M2/M3 and existing individual/dual report flows. Frontend consumes the frozen report; it must not recalculate or query chat data.

When implementation is authorized, use the official frontend-skill for visual craft. Use playwright-interactive only for requested/authorized browser interaction and validation, subject to its runtime prerequisites. User preference: functional acceptance testing is performed by the user; do not independently add or execute feature tests without new authorization.

