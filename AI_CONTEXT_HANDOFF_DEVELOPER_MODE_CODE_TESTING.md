# AI Context Handoff: Developer Mode Code Test Lab

## Project

Godot project: `C:\Users\hansu\Documents\Capstone\djangoquest_capstone_godot_project_revision`

This handoff focuses on the Developer Mode tool for reviewing Story Mode and Endgame coding challenges. The most important ongoing goal is to make that tool a reliable, sequenced test lab so coding answers can be checked without replaying the story.

## Developer Mode entry point

- Main menu script: `Scripts/UI/main_menu.gd`
- Main menu scene: `Scenes/UI/main_menu.tscn`
- Secret unlock: hold **Ctrl + Shift**, then press **D**, **J**, **Q** in sequence.
- The revealed **Developer Mode** button opens the skip/debug overlay.
- **Test All Story & Endgame Code** calls `_open_challenge_test_browser()` and opens `Scenes/UI/challenge_test_browser.tscn`.

The browser is a direct overlay on the main menu. It loads `Scenes/Games/coding_challenge_ui.tscn` for each selected challenge, skips the lesson intro, and marks the challenge as a developer test. Challenge review state is stored separately in `user://challenge_test_status.json`; it does not use the normal story progression checklist.

## Test lab implementation

- Scene: `Scenes/UI/challenge_test_browser.tscn`
- Script: `Scripts/UI/challenge_test_browser.gd`
- Challenge runner and validators: `Scripts/Games/coding_challenge_ui.gd`
- Professor challenge data: `Data/professor_challenges.json`
- Story office ticket resources: `Resources/office_ticket_101.tres`, `office_ticket_151.tres`, `office_ticket_152.tres`, and `office_ticket_153.tres`
- Endgame challenge pools: `Scripts/Ch3/shift_ticket_data.gd` and `Scripts/Ch3/dlc_office_data.gd`

The browser currently builds its list in this order:

1. Chapter 1: three explicitly declared Python challenges.
2. Chapter 2: Professor Markup, Syntax, View, Query, Token, Auth, and REST, in that order, read from `Data/professor_challenges.json`.
3. Story Mode Office: GetHub tickets 101, 151, 152, and 153.
4. Chapter 12: migration terminal task and environment-secret task, explicitly declared in the browser script.
5. Endgame: Easy, Medium, then Hard shift tickets; field incidents; Calm Office module challenges.

There is a category filter, search box, and one card per challenge. In the unfiltered view, category headers preserve the order above. Each card has **Open Test** and a **Checked** checkbox. Finishing a test automatically marks it reviewed and stores `passed` or `failed`; the list shows **All good**, **Needs fixing**, or **Not tested**. The checkbox can also be changed manually. Review/results are keyed by `category::challenge_id` and persist in `user://challenge_test_status.json`.

## Critical coverage caveat

The feature is named “Test All Story & Endgame Code,” but the current collection functions are not yet proven to include every coding challenge authored anywhere in the project. Chapter 1 and Chapter 12 entries are manually duplicated in `challenge_test_browser.gd`, and the office list currently names only the four listed ticket resources. Search all Story Mode controllers, `.tres` resources, and data files for challenge definitions and compare them with `_collect_challenges()` before claiming complete coverage. In particular, inspect later story chapters and any additional challenge resources.

When extending coverage:

- Preserve story order by chapter, then course/professor order, then ticket/NPC order.
- Prefer loading the canonical challenge dictionaries/resources rather than maintaining a second copy of their answers in the browser.
- Give each browser entry a stable category and challenge ID so saved review state remains predictable.
- Keep developer tests isolated from story progress, rewards, and normal save data.
- Include terminal tasks as well as `free_type` coding tasks. `_add_challenge()` currently filters for these two types.

## Answer checking behavior

`coding_challenge_ui.gd` has a server-first AST path only when a challenge uses `validation_mode: "server_ast"`. The browser explicitly sets this mode for `syntax_loops` and `query_model`. Those checks call `ApiManager.check_code`; if the server is unavailable/rejects the answer, the runner falls back to local expected-answer matching. Other browser challenges use local checking unless their source data specifies otherwise. HTML/CSS and terminal challenges should not be described as AST-validated unless their implementation explicitly opts into that mode.

The most recent code fix addressed Python indentation being flattened by whitespace normalization. `_check_expected_python_indentation()` now compares relative indentation changes between matched expected lines, so a method body at the same indentation as its `def` line is rejected while tabs and different valid indentation widths can still work. This was added in `Scripts/Games/coding_challenge_ui.gd` around `_check_indentation_warning()` and `_python_indent_columns()`.

Example: this is invalid because the method body is not nested inside the method:

```python
class Student:
    def __init__(self, name):
    self.name = name
```

This is valid with either four/eight spaces or one/two tabs:

```python
class Student:
    def __init__(self, name):
        self.name = name
```

Python allows tabs, but inconsistent mixtures of tabs and spaces can raise `TabError`.

## Visual and interaction intent

The test browser was revised from a plain list to a dark, low-glare panel with grouped challenge cards, readable titles/status, category filtering, search, and completion indicators. Keep the editor accessible at typical screen sizes and preserve clear focus/close behavior when adjusting its UI.

## Verification status and next actions

The recent indentation edit was inspected but no Godot runtime/headless verification was run for it. Do not claim it is verified until it is opened in Godot or checked with the project's Godot executable.

## Terminal path clarification and latest View setup edits

The absolute Windows project path at the top of this handoff is documentation for the next developer. It is not the in-game terminal's working directory. The terminal widget is a simulator: typed commands are checked against challenge answers and produce authored output; it does not open PowerShell or execute commands on the player's computer.

The Professor View setup challenges teach Windows activation. Their simulated prompt is configured as `C:\\djq-corp\\djq_portal>` with the title `Command Prompt - DJQ Corp Training Workspace`. This is a fictional, stable training workspace. The challenge accepts both `venv\\Scripts\\activate` and `venv\\Scripts\\activate.bat` (including the `.\\`-prefixed forms). The activation success output shows `(venv)` before that same simulated prompt. The lesson slide uses this fictional prompt instead of a path containing the developer's personal Windows profile.

Relevant files for these two challenges are `Data/professor_challenges.json` (used by the Developer Mode test browser), `Scripts/Ch2/ch2_professor_view_controller.gd` (Story Mode copy), and `Scripts/Games/coding_challenge_ui.gd` (terminal display). The `view_activate_venv` test entry includes the `venv` directory in its project tree without showing `(venv)` before activation; the prompt indicates activation only after the success output.

The seven Chapter 2 Professor View `CommandError:` outputs were replaced in both the JSON challenge data and Story Mode controller with brief syntax feedback, so test browser failures no longer reveal those old authored error strings. The terminal strip is hidden for terminal challenges in `_setup_terminal()`; keep only the dedicated terminal shell visible for these challenges.

These latest terminal consistency edits have not yet been checked in Godot. When resuming, test `view_venv` and then `view_activate_venv` in the Developer Mode browser, and separately check the Story Mode copies. Confirm that the visible prompt is `C:\\djq-corp\\djq_portal>`, that both activation command forms pass, no real personal path appears, and `(venv)` appears only in activation success output. Also perform the broader challenge coverage audit above.

## Shared source for currently checked challenges

The local `user://challenge_test_status.json` currently marks 13 challenges reviewed: `spag_print`, `spag_variable`, `spag_print_var`, `markup_web_basics`, `markup_html`, `markup_css`, `markup_flexbox`, `markup_responsive`, `syntax_loops`, `syntax_oop`, `syntax_requests`, `view_venv`, and `view_activate_venv`.

These 13 IDs are listed in `Scripts/Games/shared_checked_challenge_data.gd`. For them, the challenge test browser normalizes its entries through the shared data loader, and `coding_challenge_ui.gd` applies the same canonical payload whenever any caller loads a challenge. Chapter 1's checked challenge definitions live in `Data/ch1_checked_challenges.json`; Chapter 2's checked definitions live in `Data/professor_challenges.json`. This makes the checked definitions used by the test lab the same ones used by Story Mode and Learning Mode. Learning Mode launches the same Professor controller scripts as Story Mode.

Only those 13 IDs are synchronized. Other challenges keep their previous data sources. When a new challenge is reviewed and marked Checked, add its ID to `CHECKED_CHALLENGE_IDS` and ensure its canonical data is present in the appropriate JSON source. Edit that JSON to change the checked challenge's answer, scaffold, mission steps, output, or other shared fields; the older controller arguments for these IDs are fallback inputs and are overridden by the shared payload. The checkbox state is a local QA record and does not dynamically control whether Story Mode uses the shared data.

No Godot parser or gameplay verification has been run for the shared loader refactor. Next, open the test browser and exercise each of the 13 checked challenges there and in its Story/Learning controller. Pay special attention to the previously mismatched Chapter 1 variable challenge, the `syntax_oop` indentation check, and both venv commands. There are currently no Endgame challenges marked Checked in the local status file, so this synchronization does not include Endgame yet.

Recommended next steps:

1. Audit all Story and Endgame challenge definitions against `_collect_challenges()` and close the coverage gaps.
2. Launch the test browser from Developer Mode and verify ordered categories, filtering, search, test launch/close, automatic result marking, manual checkbox changes, and persistence after relaunch.
3. Verify local matching rejects malformed Python indentation such as the `Student` example while accepting valid tab and space indentation.
4. Verify AST-first/fallback behavior for `syntax_loops` and `query_model` with the Django backend on and off, and confirm the Godot output identifies which validator handled each attempt.
5. Run Godot parser/headless checks after the code changes. Parsing success alone does not establish that the browser covers every challenge or that interactions work.

## Working tree note

The repository has other modified and untracked files from ongoing work. Keep future edits scoped to the requested test-lab/validator files, inspect `git status` before editing, and do not revert unrelated user changes.
