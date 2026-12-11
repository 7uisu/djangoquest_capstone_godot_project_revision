# AI Handoff: Developer Mode Story and Learning Test Coverage — December 11, 2026

## Project

- Godot project: `C:\Users\hansu\Documents\Capstone\djangoquest_capstone_godot_project_revision`
- The working tree contains extensive pre-existing uncommitted work. Preserve it. Do not reset/revert unrelated files.
- This handoff supplements `AI_HANDOFF_DEC_08_2026.md`; it does not replace that broader project history.

## User's required QA rule

When the user reports a broken teaching, challenge, dialogue, or module through Developer Mode, investigate and verify **both Story Mode and Learning Mode**. Do not frame this as “Story Mode or Learning Mode.” Trace each real route, identify shared and mode-specific sources, and fix/align both where they differ. Then verify the actual route in each mode, not just the test browser or a data file.

The Developer Mode Coding Sequence is a useful shortcut, but it is not proof of one-to-one behavior on its own.

## Latest Developer Mode browser changes

Changed `Scripts/UI/challenge_test_browser.gd` (scene: `Scenes/UI/challenge_test_browser.tscn`).

- Collected coding challenges are grouped by their character/NPC and kept in collection order.
- Each group has a **Coding Sequence** button that opens the real `coding_challenge_ui.tscn` once per challenge. Results/check status are recorded per challenge in `user://challenge_test_status.json`. Failed challenges are recorded and the sequence continues.
- Professor groups with supported actual controllers also have **Actual Lesson**. It instantiates the same professor controller scripts used by Learning Mode, sets `is_learning_mode = true`, and starts the real lesson flow. This includes the controller's dialogue, teaching modules/slides, and coding UI.
- **Open Actual** buttons route into real game scenes for Chapter 1 school, Chapter 1 internet cafe, Chapter 2 college, and the Endgame Calm Office. These are the actual scenes, not browser-created simulations.
- UI copy now distinguishes the challenge-only shortcut from the real lesson/scene routes.

### Actual lesson controller map

- Markup: `Scripts/Ch2/ch2_professor_markup_controller.gd`
- Syntax: `Scripts/Ch2/ch2_professor_syntax_controller.gd`
- View: `Scripts/Ch2/ch2_professor_view_controller.gd`
- Query: `Scripts/Ch2/ch2_professor_query_controller.gd`
- Token: `Scripts/Ch2/ch2_professor_token_controller.gd`
- Auth: `Scripts/Ch2/ch2_professor_auth_controller.gd`
- REST: `Scripts/Ch2/ch2_professor_rest_controller.gd`
- Spaghetti Guy: `Scripts/Ch1/ch1_internet_cafe_controller.gd`
- SHS Teacher: `Scripts/Ch1/ch1_school_controller.gd`

These routes call the actual controllers. The story scene buttons load:

- `Scenes/Ch1/school_map.tscn`
- `Scenes/Ch1/internet_cafe_map.tscn`
- `Scenes/Ch2/College Indoor/college_map.tscn`
- `Scenes/End Game Office/office_floor_ground.tscn`

## Important distinction: one-to-one sources

The browser has two kinds of routes:

1. **Actual Lesson / Open Actual** runs the actual controller or scene. A bug found there must be investigated in that real route and checked in both Story Mode and Learning Mode.
2. **Coding Sequence** uses the collected challenge payloads as a quick QA list. Its payloads come from sources such as `Data/professor_challenges.json`, `Scripts/Ch2/student_challenge_data.gd`, `Scripts/Ch2/thesis_challenge_data.gd`, ticket resources, and endgame data. The coding UI applies `SHARED_CHECKED_CHALLENGE_DATA.merge_into()` in `coding_challenge_ui.gd`, but not every lesson challenge/dialogue/module is guaranteed to be represented by the same canonical definition.

Do not tell the user that editing a JSON challenge automatically fixes all Story/Learning content. First confirm the real controller calls `load_challenge()` with the same stable ID and that the shared canonical data covers that ID. Dialogue and lesson slides are commonly authored directly in controller scripts and require their own actual-route review.

## Workflow for future reports

For each reported test issue:

1. Identify the character, lesson/module, challenge title/ID, and which Developer Mode route displayed it.
2. Trace the real Story Mode path and the real Learning Mode path separately, including their dialogue and module sequencing.
3. Compare challenge ID, starter code/files, expected answers/validation mode, mission steps, and the order of lessons. Identify whether both paths use the same payload or diverge.
4. Fix the shared canonical source when appropriate. If Story and Learning create separate payloads, align both at the narrowest suitable shared layer without changing unrelated progression, dialogue, or spotlight behavior.
5. Verify the actual Story Mode flow **and** actual Learning Mode flow. Also check Coding Sequence if it includes that challenge. Report exactly which paths were verified and any runtime playthrough not performed.

Never treat headless parsing as proof that dialogue order, module progression, save state, movement locks, or gameplay is correct.

## Verification performed for the latest browser change

- Godot 4.7.2 headless editor scan completed with no parse/script errors.
- `git diff --check -- Scripts/UI/challenge_test_browser.gd` passed.
- Project scan still reported pre-existing duplicate scene UID and invalid resource UID warnings.
- No in-game playthrough of the new actual lesson buttons or map routes was performed. Test them manually before claiming runtime correctness.

## Files to inspect first

- `Scripts/UI/challenge_test_browser.gd`
- `Scripts/Games/coding_challenge_ui.gd`
- `Scripts/Games/shared_checked_challenge_data.gd`
- `Scripts/UI/learning_mode_controller.gd`
- `Scripts/Ch2/ch2_professor_*_controller.gd`
- `Scripts/Ch2/student_quiz_controller.gd`
- `Scripts/Ch2/thesis_panel_controller.gd`
- Relevant Story Mode scene/controller for the reported NPC or module
- `AI_HANDOFF_DEC_08_2026.md` for prior changes and outstanding risks
