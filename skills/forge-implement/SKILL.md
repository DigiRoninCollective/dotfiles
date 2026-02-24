---
name: forge-implement
description: Use when implementing features from existing plan files in docs/plans/, when the user says to build or implement a planned feature, or when picking the next thing to work on from the backlog
---

# Forge-Implement

Turn a written plan into working code, one verified change at a time.

**Core principle:** Read the plan. Check the build. Implement one task. Verify. Repeat. Never batch unverified changes.

**Announce at start:** "Using forge-implement to execute [plan name]."

## The Process

```dot
digraph forge {
    "Diagnose project state" [shape=box];
    "Select plan" [shape=box];
    "Read plan completely" [shape=box];
    "Check prerequisites" [shape=diamond];
    "Prerequisites met?" [shape=diamond];
    "Fix prerequisites first" [shape=box];
    "Verify build green" [shape=diamond];
    "Fix build first" [shape=box];
    "Extract next task" [shape=box];
    "Read surrounding code" [shape=box];
    "Implement single task" [shape=box];
    "Verify: compile + tests" [shape=diamond];
    "Fix errors" [shape=box];
    "More tasks?" [shape=diamond];
    "Verify success criteria" [shape=box];
    "Report to user" [shape=doublecircle];

    "Diagnose project state" -> "Select plan";
    "Select plan" -> "Read plan completely";
    "Read plan completely" -> "Check prerequisites";
    "Check prerequisites" -> "Prerequisites met?";
    "Prerequisites met?" -> "Verify build green" [label="yes"];
    "Prerequisites met?" -> "Fix prerequisites first" [label="no"];
    "Fix prerequisites first" -> "Verify build green";
    "Verify build green" -> "Extract next task" [label="green"];
    "Verify build green" -> "Fix build first" [label="errors"];
    "Fix build first" -> "Verify build green";
    "Extract next task" -> "Read surrounding code";
    "Read surrounding code" -> "Implement single task";
    "Implement single task" -> "Verify: compile + tests";
    "Verify: compile + tests" -> "More tasks?" [label="pass"];
    "Verify: compile + tests" -> "Fix errors" [label="fail"];
    "Fix errors" -> "Verify: compile + tests";
    "More tasks?" -> "Extract next task" [label="yes"];
    "More tasks?" -> "Verify success criteria" [label="no"];
    "Verify success criteria" -> "Report to user";
}
```

## Step 1: Diagnose

Before touching code, understand where the project stands.

```bash
# If eagle-eye is available
npm run eagle-eye -- --diagnose

# Otherwise, manual checks
cargo check 2>&1 | tail -5        # Rust
npx tsc --noEmit 2>&1 | tail -5   # TypeScript
git status -u                       # Uncommitted work
```

**If the build is broken, fix it first.** Do not start feature work on a broken build. This is non-negotiable.

## Step 2: Select and Read the Plan

Read the **entire plan file** before writing any code. Extract:

1. **Phases/ordering** — What depends on what?
2. **Prerequisites** — Do earlier phases need to be complete? Check git log.
3. **Files to modify** — What modules does the plan reference?
4. **Verification steps** — How does the plan say to validate?
5. **Success criteria** — What does "done" actually mean?

**Red flag:** If you're tempted to start coding after reading the first section, STOP. Read the full plan.

## Step 3: Check Prerequisites

Before implementing Phase N, verify Phases 1 through N-1 exist:

- Check git log for commits matching earlier phases
- Check if files the plan references actually exist
- Check if types/interfaces the plan depends on are defined

**If prerequisites are missing:** Tell the user. Don't silently skip them.

## Step 4: Implement One Task

For each task in the plan:

1. **Read the target files first.** Understand existing patterns, naming conventions, and architecture. Match them — do not introduce new patterns.
2. **Read related files.** If the plan says "add export to index.ts", read the current index.ts to see the export pattern.
3. **Implement the single task.** One logical change.
4. **Verify immediately:**
   ```bash
   cargo check 2>&1 | tail -3   # If Rust changed
   npx tsc --noEmit 2>&1 | tail -3  # If TS changed
   ```
5. **If verification fails, fix before moving on.** Never accumulate errors.

**One task = one verified change.** Not "implement three things then check."

## Step 5: Verify Success Criteria

After all tasks are complete, check the plan's own success criteria:

- Run the specific verification steps the plan lists
- Check that the plan's "expected output" matches reality
- If the plan specifies test counts, file counts, or coverage targets, verify them

**"Tests green" is necessary but not sufficient.** The plan's success criteria are the real bar.

## Eagle-Eye Integration

If the project has `toolkit/find_playbook.mjs` or `plays/*.json`:

```bash
# Score plans by project state
npm run eagle-eye

# Focus on a domain
npm run eagle-eye -- --focus rust

# Get diagnosis only
npm run eagle-eye -- --diagnose
```

Use eagle-eye output to pick the highest-impact plan when the user doesn't specify one.

## Verification Commands (volt-sage)

| Layer | Command | Must pass |
|-------|---------|-----------|
| Rust lib | `cargo check --lib` | Before any TS work |
| Rust bin | `cargo check --bin volt-sage` | After Rust changes |
| TypeScript | `npx tsc --noEmit` | After any TS change |
| Shared lib | `cd packages/shared && npx tsc --noEmit` | After shared changes |
| Tests | `npm test` | Before calling task "done" |
| Lint | `cargo clippy` / `npx biome check` | Before commit |

## Common Mistakes

| Mistake | Fix |
|---------|-----|
| Start coding without reading full plan | Read entire plan first, extract all 5 elements |
| Follow existing bad patterns | Read plan INTENT, not just existing code patterns |
| Batch multiple changes then verify | Verify after EVERY single task |
| Say "done" when tests pass | Check plan's success criteria, not just green tests |
| Skip prerequisite check | Verify earlier phases via git log before starting |
| Start on broken build | Run diagnose first, fix build before feature work |

## Red Flags — STOP

- You're about to modify a file you haven't read yet
- You're implementing task 3 without verifying task 2 compiled
- You finished the plan but didn't check its success criteria section
- The build was broken when you started and you're adding new code anyway
- You're following a pattern from another file that contradicts the plan
