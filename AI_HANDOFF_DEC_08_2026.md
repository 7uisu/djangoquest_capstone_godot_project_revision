# DjangoQuest Handoff — December 8, 2026

## Project and current state

- Godot project: `C:\Users\hansu\Documents\Capstone\djangoquest_capstone_godot_project_revision`
- Git base commit: `0c6672f` (Dec 3, 2026).
- The working tree contains a large set of **uncommitted** changes (52 tracked files plus new files/folders at last inspection). Preserve them. Inspect `git status` before editing and do not reset or revert unrelated work.
- This note summarizes the broad work in progress, not just the latest Professor View fix. Some work predates Dec 8; it is included because it is part of the current handoff state.
- **Verification caveat:** no complete Godot parse/headless or gameplay verification was run for this working tree. A `git diff --check` was run for the latest View challenge edit and passed. Treat features below as implemented/in-progress, not fully verified.

## 1. Developer Mode code test lab

### Purpose and access

- Main menu secret: hold Ctrl+Shift, then press D, J, Q in sequence.
- Developer Mode opens the debug/skip UI. **Test All Story & Endgame Code** opens `Scenes/UI/challenge_test_browser.tscn`.
- Relevant files: `Scripts/UI/main_menu.gd`, `Scenes/UI/main_menu.tscn`, `Scripts/UI/challenge_test_browser.gd`, `Scenes/UI/challenge_test_browser.tscn`, `Scripts/Games/coding_challenge_ui.gd`.

### Browser behavior and sequencing

- Browser groups tests in story order: Chapter 1; Chapter 2 professors (Markup, Syntax, View, Query, Token, Auth, REST); office tickets; Chapter 12 server/deployment tasks; then Endgame shifts/incidents/modules.
- Has category filtering, search, a test launcher, checked indicator, and result labels (`All good`, `Needs fixing`, `Not tested`). Test results and manual review marks persist in `user://challenge_test_status.json`.
- Review state is QA metadata and should remain separate from actual story progression/rewards/saves.
- **Coverage is not yet proven exhaustive.** Chapter 1/12 entries are partly duplicated in the browser, and office ticket entries currently name only a subset. Audit every Story/Endgame challenge against `_collect_challenges()` before claiming “all” coverage.

### One-to-one checked challenge data

- `Scripts/Games/shared_checked_challenge_data.gd` and the `Data/*.json` files are the shared source for currently checked IDs. `coding_challenge_ui.gd` applies those canonical payloads to any caller, so checked test-browser versions are shared with Story Mode; Learning Mode reuses the Story professor controllers.
- The current shared list has 13 IDs: `spag_print`, `spag_variable`, `spag_print_var`, `markup_web_basics`, `markup_html`, `markup_css`, `markup_flexbox`, `markup_responsive`, `syntax_loops`, `syntax_oop`, `syntax_requests`, `view_venv`, `view_activate_venv`.
- Chapter 1 checked definitions: `Data/ch1_checked_challenges.json`. Professor definitions: `Data/professor_challenges.json`.
- Only those 13 IDs are synchronized; no Endgame challenge is currently in the checked list. Checkbox state does not dynamically control runtime synchronization. To update a checked challenge, edit its canonical data source and keep its stable ID in the shared loader.

### Answer checking / syntax work

- AST validation is opt-in via `validation_mode: "server_ast"`; current intended AST-first examples are `syntax_loops` and `query_model`. Godot calls the local Django backend through `ApiManager.check_code`; when offline or rejected it falls back to local answer matching. Other challenges remain local unless explicitly configured.
- Do not claim every challenge uses AST. HTML/CSS and terminal simulations use their own local/structured checks unless explicitly opted in.
- The local checker has guards intended to preserve starter imports and file scaffolds, ignore starter comments, compare answer fragments with normalized whitespace, and check Python indentation. It should accept equivalent spacing and valid indentation widths, while rejecting a function/method body aligned with its `def` line.
- The terminal is a simulator; it does not execute shell commands on the host.
- Professor View virtual environment tasks use a fictional prompt `C:\\djq-corp\\djq_portal>` rather than a real developer profile. Windows activation accepts `venv\\Scripts\\activate` and `venv\\Scripts\\activate.bat` (also `.`-prefixed versions). `(venv)` should appear after successful activation, not after environment creation. The terminal challenge view should not expose the unrelated terminal strip.

## 2. Professor View / Django challenge fixes

Latest edits are in `Scripts/Ch2/ch2_professor_view_controller.gd`; corresponding test-lab payloads may be in `Data/professor_challenges.json`.

- `view_urlpath`: mission step now tells players to add a level-one heading whose visible text is “Welcome!” without directly supplying `<h1>Welcome!</h1>`.
- `view_generic_detail`: replaced the confusing malformed starter with an incomplete `path('book/',` line so the student can complete the route. Correct shape:
  ```python
  urlpatterns = [
      path('book/<int:pk>/', BookDetailView.as_view(), name='book-detail')
  ]
  ```
  A trailing comma after `path(...)` is optional. The user’s earlier pasted form had an extra `]` at the end of the route line plus a second list-closing `]`.
- `view_generic_create`: expected answer fragments were changed to unindented matching text so the custom indentation check does not lose the first line’s indentation when stripping comments/outer whitespace and then report a false `IndentationError`. The actual code still belongs inside `BookCreateView` at a consistent class-body indent:
  ```python
  class BookCreateView(CreateView):
      model = Book
      fields = ['name']
      success_url = reverse_lazy('books')
  ```
- Added `DeleteView` to the challenge starter import because its pre-existing starter also defines `BookDeleteView(DeleteView)`.
- Earlier View work also includes prompt consistency for venv activation, accepting `.bat`, no personal Windows path in the simulated prompt, and simplifying authored terminal error output. Verify Story and Developer Mode copies match.

## 3. Other Story Mode and Chapter 2 work in the current tree

- Chapter 1 interactive challenge improvements and a new `Data/ch1_checked_challenges.json` source are present.
- Chapter 2 professor challenge data/notes, answer validation, and mission steps have changes across Markup, Syntax, View, Query, Token, Auth, and REST controllers/data.
- `college_map_manager.gd`, `ch2_professor_rest_controller.gd`, and related scene files have changes related to Professor REST skip progression and unlocking the second-floor route toward the panelists (including `SidewayRightDoor5` and `SidewayRightDoor6`). Recheck the actual route after a Developer Mode skip; this was a recurring gameplay issue.
- `coding_challenge_ui.gd` has substantial changes (roughly 975 diff lines at last status) affecting challenge loading, shared canonical data, answer matching, terminal display, scaffolds, and indentation. Review it carefully before making broad changes.
- Fake project-tree updates were part of recent user reports: `mysite` is the Django project, `blog` is an app, and `manage.py` should appear inside `mysite` in the teaching tree where that scenario calls for it. Confirm every affected challenge/tree; do not infer the real backend folder layout from the simulated lesson.
- Template/URL challenge issue history: whitespace around Django `{{ ... }}` and commas, multi-file validation (`urls.py`, `views.py`, template), generic ListView route matching, and anti-comment checks. Re-test authored answers against `DjangoQuest Complete Answer Key.md` before changing accepted forms.

## 4. Thesis, Chapter 3, and office changes

- Thesis changes touch `Scripts/Ch2/thesis_challenge_data.gd` and `thesis_panel_controller.gd`; source references/open-link behavior was worked on so each panelist can show their own source, not one shared source.
- Chapter 3 files include `Scripts/Ch3/ch3_office_late_arc_controller.gd` and `story_ending_office_controller.gd`, plus office scenes/templates and GetHub ticket resources. This work includes narrative/failure-path adjustments and office progression polish. Read the current diff before editing so established story sequence/cutscenes are preserved.
- Office ticket resources modified: `Resources/office_ticket_101.tres`, `office_ticket_151.tres`, `office_ticket_152.tres`, `office_ticket_153.tres`; ticket UI scripts also changed.
- General gameplay fixes also touch player dialogue interaction, laptop exit behavior, professor skip state/map door data, map/glossary/quest updates, and office scene NPC connections. Test repeated UI open/close and movement restoration; verify doors after the intended professor skip.

## 5. Junior Web Dev / Calm Office / On-Call Shift systems

Current tree includes a large endgame implementation; key files include:

- `Scripts/Autoload or Global/character_data.gd`, `save_manager.gd`, `quest_manager.gd`
- `Scripts/Ch3/end_game_office_controller.gd`, `shift_office_controller.gd`, `shift_ticket_data.gd`, `dlc_office_data.gd`
- `Scripts/UI/developer_desk_ui.gd`, `shop_ui.gd`, `learning_mode_controller.gd`
- `Scenes/End Game Office/Shift/` and Calm Office floor scenes.

Reported/implemented scope from the current work:

- Isolated Junior Dev save (`user://junior_dev_save.json` and per-account support) separate from Story save; unlock/promotion/module/daily activity/espresso state and `learning_return_scene` persistence.
- Story ending unlocks Junior Dev mode and transitions to Main Menu; a post-story popup/button exposes the mode. Calm Office activities include learning/challenge access, check-in, floor guide, QA warm-up, PR review, career board, promotion exam, shop, and desk.
- Five sequential Django backend learning modules, with mentor NPCs, replay after clear, first-clear credit rewards, and a roadmap/gate state.
- Shift difficulty/task pools, recurring field incidents, GetHub batches, quota/current mission HUD, Slack toast, buffs, payout, abandon/return behavior, espresso speed bonus, and exact desk return position are intended features.
- Do not treat parsing as gameplay proof. Audit save isolation, second Story playthrough/Continue/New Game, per-account storage, all buff effects/costs, credit exploits, shift completion/payout, return scene/position, UI movement locks, and Story regression behavior.

## 6. UI and editorial notes

- Test browser received a low-glare dark grouped design and challenge status indicators.
- `lecture_slide_ui.gd`, `glossary_popup.gd`, and `glossary_data.gd` have notable modifications. Check legibility/format and source presentation in-engine.
- Answer key and Obsidian reference notes are external to this repository. Do not claim they were updated unless separately verified. The user’s active Obsidian answer key is `DjangoQuest Complete Answer Key.md`.

## 7. Suggested next actions

1. Run `git status --short` and preserve the current broad working tree.
2. Inspect `git diff --stat` and relevant diffs before touching existing areas; distinguish older pending changes from this newest View edit.
3. Run the project’s Godot headless parser against the main menu, challenge browser, modified professor/story scenes, office floors, shift scenes, and learning scenes. Record exact command/output; do not call this gameplay verification.
4. Play the Developer Mode test browser: category order, search/filter, open/close, auto status, manual checked status, persistence; test the 13 shared IDs in the browser and Story/Learning entry points.
5. Specifically test: valid/invalid Python indentation; `view_urlpath` all three files; DetailView route and brackets; CreateView indentation; venv creation then both activation forms; Windows prompt `(venv)` timing; `INSTALLED_APPS` list; generic list/detail routes; HTML template whitespace; required imports/scaffold retention.
6. Verify Chapter 2 REST skip unlocks the correct panelist doors and does not break normal professor order/spotlights.
7. Audit `_collect_challenges()` exhaustiveness and add missing Story/Endgame challenges using canonical definitions where possible, not duplicated answers.
8. Audit Junior Dev save/shift systems and run end-to-end manual tests; inspect stuck movement after closing every UI and after NPC dialogue.
9. Recheck all scene/editor layouts at the actual game viewport. The user has previously reported UI content extending beyond screen bounds.

## Notes for the next AI

- The user wants hands-on, direct fixes and is frustrated by repeated questions or narrow summaries. Complete authorized implementation/review work rather than stopping at a partial plan.
- Keep solutions focused and avoid overcomplicating scripts.
- Do not claim a check was run unless it was actually run. No Godot runtime verification is recorded for this full pending change set.
