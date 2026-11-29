---
name: project_security_audit_skill_evaluation
description: "cloudflare/security-audit-skill, rejected 2026-11-29 for a static-site use case and for user-scope install: the verdict, what reopens it, the concepts kept; walkthrough-reviewer trial pending"
metadata:
  type: project
---

`cloudflare/security-audit-skill` was evaluated with site-alisp as the use case on 2026-11-29 and rejected: neither run on the site nor installed. Reading only, nothing run, so what it would find there is unmeasured. Grounds, token cost excluded since the user does not count it: a few hundred lines whose decisive controls are hosted settings; no `confirmed` verdict without an OS sandbox nobody configured here; the only published comparison found (upstream #20, a competitor's, n = 3, one web service) shows the same median recall as a single agent, lower precision, longer wall time, and 8 of 15 seeds covered over three rounds against 11; upstream has merged nothing since 2026-09-10. Its lighter guidance mode is unmeasured and overlaps reviewers already installed. Full record in `~/dotfiles/_meta/notes/security-audit-skill-reco.md`.

One form was then accepted for a one-off trial the same day: the skill as the reviewer of `audit:walkthrough` on site-alisp, from a clone, no install; the note records its outcome, pending until it does.

Revisit trigger: code of the user's own, run on a server, starts accepting input from lower-trust users (a third-party CMS proxy does not count), and either upstream `main` resumes merging with a source-only confirmation path (#160), or a published comparison shows recall above a single-agent control.

**Why:** the reading cost a session and the answer does not move until the trigger fires.
**How to apply:** for a security question, review directly and keep the method's discipline: name the lower-trust principal, the boundary crossed and the observed result, otherwise it is a hardening note; mark an unobservable deployment fact as needing validation; say what was not examined; take dependency advisories from a live advisory source, which source reading does not cover.
