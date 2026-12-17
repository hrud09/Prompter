# Prompter: UI/UX Redesign Plan

Scope: the Flutter app in `lib/` (Home, Prompt Details, Prompt Editor, Image Viewer, Settings, plus the shared widgets).
Goal: make it feel **professional**, **easy to use**, **predictable** (it behaves the way iOS and Android users expect), and **juicy** (lively motion and feedback that never slows anyone down).

---

## 1. What the app looks like today

**What works well**
- There's a real design-token start: `AppRadius`, `AppSpacing`, `AppColors` in `app/theme/app_theme.dart`.
- Material 3 with a custom `ColorScheme`, plus light, dark and system modes.
- Thoughtful details are already there: a press-scale bounce (`BouncingWrapper`), a discard-changes guard in the editor, debounced search, empty and error states, and haptics on copy.
- The structure is feature-first and easy to work in.

**Main problems**, grouped by theme. Each one names the file it comes from.

### 1.1 Visual consistency
| # | Problem | Where |
|---|---|---|
| V1 | **Three accent colors fight each other.** Blue is the brand and the nav bar, amber is used for Save, Create, Edit and active nav, and indigo for Copy and group chips. No single color means "primary action". | `app_bottom_nav_bar.dart`, `prompt_editor_screen.dart`, `prompt_details_screen.dart` |
| V2 | **Hard-coded styling everywhere.** Colors like `Color(0xFF1E1400)` and `Color(0xFF0F172A)`, font sizes 26 / 17 / 11.5 / 9.5, and radii 10 / 12 / 14 are repeated inline instead of coming from the theme. | almost every widget |
| V3 | **Card, chip and pill styling is copy-pasted** (container + border + shadow) about 10 times, with small differences in alpha and width. | `prompt_card.dart`, `prompt_details_screen.dart`, `settings_screen.dart` |
| V4 | **Typography has no personality.** It uses the default Roboto/SF type scale with heavy w800 weight everywhere, so nothing stands out. | `_textTheme` |
| V5 | **The solid-blue bottom bar with an amber "Create" pill** looks dated and heavy, and doesn't match the light surfaces in light mode. | `app_bottom_nav_bar.dart` |
| V6 | **Dark mode is an afterthought.** Shadows tinted blue at 35% black, the hard-coded indigo chip in details (`alpha 0.12`, no dark variant), and the nav color `0xFF0F172A` sitting outside the scheme. | several |
| V7 | **The splash screen is white in both themes**, so dark-mode users get a flash of white. | `pubspec.yaml` `flutter_native_splash` |

### 1.2 Usability and expected behavior
| # | Problem | Where |
|---|---|---|
| U1 | **Long-press on a card opens Edit.** On mobile, users expect long-press to show a context menu or start multi-select, so this triggers an edit by surprise. | `prompt_card.dart` (`onLongPress: onEdit`) |
| U2 | **Delete can't be undone.** A confirmation dialog for every delete adds friction. The usual pattern is to delete right away and show an "Undo" snackbar. | `home_screen.dart`, `prompt_details_screen.dart` |
| U3 | **Groups can't be managed.** You can create a group, but there's no UI to rename or delete one (`GroupsController.delete` exists but nothing calls it). | `group_filter_bar.dart` |
| U4 | **Tapping a group chip on Details pops the screen and filters Home.** This hidden navigation is surprising. | `prompt_details_screen.dart` |
| U5 | **There's no sort or view option** (recent, A–Z, most used) and no favorites or pinning. Libraries need both once they hold more than about 30 items. | Home |
| U6 | **The Details screen has three competing actions.** Copy sits right-aligned under the text, a full-width amber "Edit" is at the bottom, and Edit and Delete also live in the overflow menu. Copy is the main job but isn't the main button. | `prompt_details_screen.dart` |
| U7 | **The editor is one long scroll** with no sense of progress. Saving fails with a generic snackbar and doesn't scroll to the invalid field. | `prompt_editor_screen.dart` |
| U8 | **Duplicate Save controls.** `BouncingWrapper` wraps a `FilledButton` with the same `onTap`, so a tap can register twice, and the screen pops with no visible success state. | editor, details |
| U9 | **There's no pull-to-refresh, no scroll-to-top on re-tapping the Prompts tab, and no keyboard shortcuts** for search on tablet or desktop. | Home, shell |
| U10 | **Touch targets are too small.** The card's copy and more buttons are 32×32 (the minimum is 44–48). | `prompt_card.dart` |
| U11 | **Accessibility gaps.** `GestureDetector` bounce cards expose no button semantics, light gray `onSurfaceVariant` at 85% on 11.5px dates is low contrast, and text scaling isn't tested. | cards, chips |
| U12 | **No "Use prompt" flow.** Variables and inputs are stored, but you can't fill them in and copy a finished prompt. This is a missed core value. | Details |

### 1.3 Motion and "juice"
| # | Problem |
|---|---|
| J1 | All navigation uses the default `MaterialPageRoute`, with no shared-element transition from card to details. |
| J2 | The list has no insert, remove or reorder animation. Cards just appear or disappear, and filters swap content instantly. |
| J3 | Loading is a bare spinner. There are no skeleton or shimmer placeholders. |
| J4 | Copy, Save and Export give only a snackbar. There are no success micro-animations and haptics are inconsistent (only on Home copy). |
| J5 | The empty states use a static icon with no illustration or motion. |

---

## 2. Design direction

**Personality:** *"A calm creative studio."* Clean neutral surfaces, one confident brand color, lively accents only where something happens.

### 2.1 Color: one primary color, semantic accents
- **Primary (brand and every primary action):** Electric Blue `#0D76FE` (dark mode: `#4C95FF`).
- **Accent (highlights only):** Amber, used for favorites/stars, "new" badges and celebration moments. **Never on buttons.**
- **Indigo:** removed as an action color. Group chips get a **per-group color** picked from a small palette of 8 hues, so groups are easy to tell apart at a glance.
- **Neutrals:** a slate ramp for surfaces, borders and text. All of it lives in a `ThemeExtension<AppPalette>` so no widget uses a raw hex value.
- Check contrast: body text at ≥ 4.5:1 and secondary text at ≥ 4.5:1 in both themes.

### 2.2 Typography
- Display and titles in **Inter** or **Plus Jakarta Sans** (w600–700, tight tracking). Body in Inter w400/500. Prompt text in **JetBrains Mono** or a readable serif-free mono (optional toggle) so it reads as "content".
- Use one type scale (`display / title / body / label`) and **ban inline `fontSize`**.

### 2.3 Shape, depth, spacing
- Radii: `sm 8 · md 12 · lg 16 · xl 24 · pill`. Cards use 16 (24 currently feels bubbly).
- Elevation: replace the colored drop shadows with **1px border + very soft neutral shadow** in light mode, and **surface-tone layering (no shadows)** in dark mode.
- Spacing: a 4-pt grid. Screen gutter 20, card padding 16.

### 2.4 Motion language
| Token | Duration | Curve | Use |
|---|---|---|---|
| `fast` | 120 ms | easeOut | press, toggle, chip select |
| `base` | 220 ms | easeOutCubic | sheets, fades, list items |
| `slow` | 360 ms | emphasized (`Curves.easeInOutCubicEmphasized`) | page and hero transitions |
| `spring` | — | `SpringDescription(mass:1, stiffness:400, damping:28)` | bounce, success pops |

Respect `MediaQuery.disableAnimations` and switch to fades or no motion when it's on.

---

## 3. Screen-by-screen redesign

### 3.1 App shell and navigation
- Replace the custom blue bar with a **Material 3 `NavigationBar`** on phones (surface-colored, blur on iOS) and a **`NavigationRail`** at ≥ 600 dp. Tabs: **Library · Favorites · Settings**.
- **Create** becomes a **`FloatingActionButton.extended`** ("New prompt") on Library. It shrinks to an icon when you scroll down and grows back when you scroll up.
- Re-tapping the active tab scrolls to the top and then focuses search (an iOS and Android convention).

### 3.2 Library (Home)
- **Large collapsing header** (`SliverAppBar.large`) titled "Library", with the prompt count as a subtitle.
- **Pinned search bar** (`SearchBar` / `SearchAnchor`) with recent searches and a `⌘K` / `Ctrl+K` shortcut on desktop.
- **Filter row:** group chips with color dots, a "+ Group" chip at the end, and **long-press a chip → Rename / Change color / Delete**, which fixes U3. Also a trailing **sort button** (Recent · A–Z · Oldest) and a **list/grid toggle**. Both settings are saved.
- **Card redesign:**
  - Title (2 lines), then 2–3 lines of prompt preview.
  - Images: one **16:9 mosaic** (up to 3 output thumbs, with a "Reference" tag only when references exist) instead of the two fixed 136px boxes that show "no image" placeholders.
  - Footer: group dots, a version badge, the relative date, and a **favorite star** (amber).
  - A single trailing **Copy** icon button (48 dp target) with an animated check when tapped.
  - **Long-press → context menu** (Copy, Edit, Duplicate, Favorite, Move to group, Delete), using `CupertinoContextMenu`-style preview on iOS. This fixes U1.
  - **Swipe actions:** swipe right to favorite, swipe left to delete, with **Undo snackbar**. This fixes U2.
- **Grid view** (2–4 columns by width) for image-heavy libraries.
- **Pull-to-refresh** and **skeleton cards** while loading.
- **Empty states:** a light illustration or Lottie with a clear CTA. "No matches" offers **Clear filters**.

### 3.3 Prompt Details
- **Hero transition** from the card (title and first image).
- Header: title, description, group chips. Chips open a filtered Library *via push* instead of popping the screen, which fixes U4.
- **Version switcher:** a segmented control that stays pinned under the app bar while scrolling.
- Prompt text block: monospace, a **line-wrap toggle**, a character and token count, and a **floating "Copy prompt" primary button** in a sticky bottom action bar. Secondary actions sit beside it: **Use with inputs ▸**, **Share**.
- **"Use prompt" sheet (U12):** detects `{{variable}}` placeholders and custom inputs, shows fields, previews the result live, and has **Copy result**. This is the feature that sets the app apart.
- Images: full-width carousel with page dots. Tap opens the viewer, which supports pinch-zoom, swipe-down to dismiss, and a hero.
- Edit moves into the app bar (pencil icon). Delete goes in overflow, with undo.

### 3.4 Prompt Editor
- App bar: **Cancel** / **Save** text buttons, iOS style, or a close X plus a Save button on Android. Save is disabled until the form is valid and changed, and changes to a spinner and then a check before popping. This fixes U8: remove the double handler.
- Group the form into **cards with clear headers**: *Details* (title, description, groups) → *Prompt* (versions and text) → *Media* → *Inputs*.
- Prompt field: monospace, auto-growing, a **`{{ }}` insert-variable button**, and a character count.
- Versions: horizontal chips with "+", a long-press menu, and an **animated active indicator**.
- Images: a drag-to-reorder grid, an upload progress overlay, and remove with undo.
- Validation: inline errors, plus **auto-scroll and focus on the first invalid field** with a gentle shake. This fixes U7.
- **Autosave draft** to local storage so a crash or accidental back never loses work (the discard dialog stays as a fallback).
- Keyboard: `Ctrl/⌘+S` saves, and Next/Done flows between fields.

### 3.5 Settings
- Standard grouped list (`ListTile`s in section cards): **Appearance** (theme, accent color, prompt font), **Library** (default sort, default view), **Data** (Export DOCX, **Import / Backup (JSON/zip)**), **About** (version, licenses, feedback).
- Theme picker: three preview tiles (mini light, dark and system mockups) instead of a plain segmented control.
- Export shows a determinate progress dialog and ends with a "Share file" action.

---

## 4. The juice: micro-interactions checklist
- Press feedback: scale 0.97 with a spring release on every tappable surface. Build it into a single `Pressable` widget that **also provides `InkWell` ripple, semantics, focus ring and hover**, replacing `BouncingWrapper` around buttons that already have feedback.
- Copy: the icon morphs copy → check (`AnimatedSwitcher`), plus `HapticFeedback.selectionClick` and a small toast.
- Favorite: the star bursts (scale 1→1.3→1 with particles), with a medium haptic.
- Save success: the check draws itself on the Save button, then the screen pops and the new card **slides in and briefly highlights** in the list.
- Delete: the card collapses (`SizeTransition`) and the Undo snackbar shows a countdown bar.
- Filter or sort change: `AnimatedSwitcher` / implicitly animated list (`AnimatedList` or the `implicitly_animated_reorderable_list` package).
- List entry: staggered fade+slide (40 ms stagger, first ~8 items only).
- FAB: extends and collapses on scroll direction.
- Skeleton shimmer while loading. Image fade-in on decode.
- Haptics map: selection = `selectionClick`, success = `lightImpact`, destructive = `mediumImpact`, error = `heavyImpact`.

---

## 5. Implementation roadmap

Each phase ships on its own and leaves the app consistent.

### Phase 0: Foundation (1–2 days)
- [ ] Add `google_fonts` (or bundled fonts) and define the type scale.
- [ ] `ThemeExtension`s: `AppPalette`, `AppMotion`, `AppElevation`, and group colors.
- [ ] Clean up `AppRadius` and `AppSpacing`. Lint for raw `Color(0x…)` outside the theme (a custom lint or a code-review rule).
- [ ] Shared components: `AppCard`, `AppChip` / `GroupChip`, `Pressable`, `AppIconButton` (48 dp), `SkeletonBox`, `SectionHeader`, and `showAppSnackBar` with an `action` (Undo).
- [ ] Fix the splash screen for dark mode (`color_dark`, `image_dark`).

### Phase 1: Shell and Library (2–3 days)
- [ ] `NavigationBar` / `NavigationRail`, FAB, scroll-to-top on re-tap.
- [ ] Sliver header, `SearchBar`, sort and view toggle (saved in `shared_preferences`).
- [ ] New `PromptCard` and grid card, context menu, swipe actions, undo delete.
- [ ] Group management (rename, recolor, delete).
- [ ] Skeletons, pull-to-refresh, animated list.
- [ ] Favorites: needs a DB migration that adds an `is_favorite` column, plus a `favorites` tab or filter.

### Phase 2: Details and the "Use prompt" flow (2 days)
- [ ] Hero transitions, sticky version switcher, sticky bottom action bar.
- [ ] Variable detection and the "Use prompt" sheet.
- [ ] Image carousel, and an image viewer with dismiss-drag and hero.

### Phase 3: Editor (2–3 days)
- [ ] Sectioned form, Save state machine (idle → saving → success), single handler.
- [ ] Scroll to and shake the first invalid field, plus a variable insert button.
- [ ] Reorderable image grid and autosave draft.
- [ ] Keyboard shortcuts.

### Phase 4: Settings, polish, accessibility (1–2 days)
- [ ] Grouped settings, theme preview tiles, import/backup.
- [ ] Haptics map and success micro-animations everywhere.
- [ ] Accessibility pass: semantics on all custom tappables, contrast audit, text scale up to 200%, reduce-motion support, focus traversal for keyboard and desktop.
- [ ] Golden tests for cards and empty states in light and dark mode.

---

## 6. Definition of done and how to check it
- No raw hex colors or inline `fontSize` outside `lib/app/theme/`.
- Every tappable is ≥ 48×48 dp and announces itself to a screen reader.
- WCAG AA contrast in both themes.
- Every destructive action can be undone, or is confirmed when it can't be.
- Lists animate insert and remove. Page transitions stay at 60 fps on a mid-range Android device (check in profile mode with the DevTools performance overlay).
- A usability check with 3–5 users on the 5 core tasks: *find a prompt, copy it, create one with an image, add a version, organize into a group.* Target is under 10 s and no mis-taps for find and copy.

---

## 7. Implementation status (2026-12-17)

**Done**
- **Phase 0:** new theme tokens (`AppRadius`, `AppSpacing`, `AppMotion`, `AppPalette` theme extension, 8 group colors), one type scale, a single blue primary color (amber only for favorites), and shared widgets (`Pressable`, `AppCard`, `GroupTag`/`MetaTag`, `Shimmer`/`SkeletonBox`, `CopyIconButton`, `FavoriteButton`, `showAppSheet`/`showActionSheet`, snackbar with an Undo action). Haptics are centralized and fire-and-forget. The splash screen has dark colors.
- **Data:** schema v3 adds `prompts.is_favorite` and `prompt_groups.color_index`. The repository supports sorting and a favorites filter.
- **Phase 1:**
  - Material 3 `NavigationBar` on phones, `NavigationRail` at ≥720 dp.
  - A "New prompt" FAB that shrinks on scroll; re-tapping the tab scrolls to the top, then focuses search.
  - Library: pinned header, sort menu, list/grid toggle (both saved), and filter chips (All / Favorites / groups). Long-press a group chip to rename, recolor or delete it.
  - Redesigned cards with cover image and Hero, plus swipe right to favorite and swipe left to delete with Undo.
  - Long-press menu, skeleton loading, pull-to-refresh, staggered entrance animation, separate "no matches" and "no favorites" empty states, and ⌘/Ctrl+K and ⌘/Ctrl+N shortcuts.
- **Phase 2:**
  - Details: cover Hero, favorite/edit in the app bar, version chips, monospace prompt box with line-wrap toggle and character/token count.
  - Sticky Copy button (animates to "Copied") and a **Fill variables** sheet for `{{name}}` placeholders.
  - Group tags open a group screen instead of popping the page.
  - Image viewer: double-tap zoom, drag down to dismiss, page dots.
- **Phase 3:**
  - Editor in section cards (Details / Prompt / Images / Other inputs).
  - Save button goes Save → spinner → check, then pops; one handler, no double tap.
  - Failed save scrolls to, focuses and shakes the first invalid field.
  - ⌘/Ctrl+S saves; "Insert variable" button and counts under the prompt field.
  - Hold to reorder images; removing an image or input offers Undo.
  - Text-only draft autosave for new prompts, with a restore banner.
- **Phase 4:** Settings rebuilt as grouped lists: theme preview tiles, default sort and layout, Manage groups screen, export row with progress, licenses page.

**Not done / deferred**
- Custom bundled fonts (Inter / JetBrains Mono). It still uses the platform font, and prompt text uses the platform monospace fallback.
- Import / backup (JSON/zip), a Share action, and Duplicate prompt. Duplicating needs copying image files, because deleting a prompt deletes its images.
- Golden tests in the repo.
- Draft autosave covers text only, not images.
- Not yet run on a real device or simulator: this Mac has no full Xcode. The UI was checked through test-rendered screenshots instead.
