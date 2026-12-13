---
name: Overkill pass, run from its plan
description: A pass inventorying the mechanisms whose cost may exceed their use (hooks, rules, skills, updaters, CI, prek configs, locked decisions) runs from ~/dotfiles/.agents/plan/PLAN-OVERKILL.md, in any project and whatever the wording; no skill, decided 2026-12-13
metadata:
  type: project
---

When the user asks for a pass over the mechanisms whose cost may exceed their use, whatever the wording ("overkill", "what no longer serves", "inventaire des mécanismes") and whatever the working directory, run it from `~/dotfiles/.agents/plan/PLAN-OVERKILL.md`.
Read its method sections and its section "A next pass runs from this plan, and a skill waits for a second pass" before any inventory.

**Why:** the first pass ran on 2026-12-13 and no skill carries the method, by the user's decision that day. Nothing else surfaces the plan: `inject-project-context.sh` points only at a `PLAN.md`, so this line is the one carrier that reaches a session in another project or under other wording.
**How to apply:** the rulings of the previous pass are the baseline; a ruled mechanism returns only on a new fact, cited.
