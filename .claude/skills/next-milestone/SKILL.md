---
name: next-milestone
description: Deliver the next prepared milestone of the plan as a pull request - built by one agent, reviewed and attacked by others, fixed by a third. Use when asked to advance the project, continue the plan, or work on the next milestone.
argument-hint: "[milestone-id, e.g. 5.3]"
disable-model-invocation: true
---

# Next milestone

Deliver one milestone of the plan as a reviewable pull request. Requested milestone: `$ARGUMENTS` (empty means "the next one").

You coordinate; you do not build, review, or fix. Three kinds of agent do that, and none of them is ever the same agent as another: a mistake is found most reliably by someone who did not make it and was not told why it is fine.

Everything about this project - where the plan is, the rules, the commands, the bug tracker - is in `.claude/project.md`. Read it first, and the rules it points to.

Work through the steps in order. Stop and report whenever a step says to stop.

Pull request and issue operations are written with the `gh` CLI. Where `gh` does not work, use the GitHub tools of the session.

## 1. Preconditions

1. `git status` must be clean. If it is not, stop and report what is uncommitted.
2. `git fetch origin`, switch to `main`, and fast-forward it.
3. List the open pull requests. If one already delivers a milestone or a bug fix, stop and name it: milestones build on each other, and stacking unreviewed work makes review harder.

## 2. Choose the work

1. Read the vocabulary, the plan's index, and the latest dated section of the decisions.
2. **Bugs come first.** List the open bugs, leaving out those the project file marks as waiting on a decision: they are neither fixed nor counted. If any is a `blocker`, the work of this run is fixing the blockers of one milestone, not building a new one. If there are no blockers and three or more `minor` bugs, the work is fixing those. Create and publish the bug-fix branch as step 3.1 says, then skip to step 4 with the bugs as the findings; the "spec" is the spec of the milestone they belong to, read from git if its file is gone, and its decisions that name the bug win over the bug's text. A bug whose fix turns out to need a product decision that no plan records is not fixed: mark it the way the project file says, with the question and the options, and report it.
3. Otherwise, if an id was given, use it; if not, take the first milestone in the build order that is still pending. A milestone in progress is a delivered first slice: build what its status says remains.
4. Read that milestone's file in full and compare it with the code that exists.
5. Stop if the milestone has not had its preparation pass. Report that `/prepare-milestone <id>` is needed and what the maintainer will have to decide. Do not skip ahead to a later milestone.
6. Stop and ask the maintainer if the milestone depends on an undecided product question, or if its spec contradicts the code in a way the plan does not resolve. Never guess a product decision.
7. If the milestone is larger than the project's size for one pull request, choose a coherent slice and note which tasks remain.

## 3. Build

1. Create the branch and publish it at once: one commit that adds a line to the plan's Log (date, the work chosen, "run started"), pushed to the remote before any agent starts. A run that starts in parallel sees that branch and stops instead of doing the same work.
2. Start one `builder` agent, on the model the plan names for the milestone. Give it the milestone id, the slice if there is one, and the branch. Wait for it.
3. If it stopped on an open decision, stop and report it. If its verification did not pass, send it back once with the output; if it still fails, go to step 7 and open the pull request as a draft.

## 4. Review

Start these together, each with a clean context. Give them the spec and the diff range (`main...HEAD`). Do not give them the builder's report, your own opinion of the work, or each other's findings.

- One `reviewer` agent, always.
- One `breaker` agent, when the project file says this kind of milestone gets one. Start the stack from the branch first and confirm it is up.

Collect their findings into one list, keeping each finding's id, severity, and reproduction.

## 5. Fix

If there are findings:

1. Start one `fixer` agent - a new agent, never the builder - with the spec, the branch, and the list.
2. Start a new `reviewer` with the list of findings and the diff of the fix only (`<commit before the fix>...HEAD`). Its question: is each finding resolved, with a test, and did the fix break anything else. If the breaker ran, restart the stack from the branch and start a new `breaker` on the findings it had raised.
3. If that second review has findings, repeat 1 and 2 once more. Two rounds at most.

A finding the fixer disputed is yours to settle: read the code and decide; if you cannot tell, it stays open.

What is still open after the second round is not fixed in this pull request. Register each as a bug in the project's tracker with where it was found, how to reproduce it, and the milestone. A finding whose fix needs a product decision is registered the way the project file says for one waiting on a decision, with the question and the options, each with a recommendation. If any is a `blocker`, the pull request is opened as a draft and titled "Blocked:".

## 6. Verify

Run every verification command of the project file yourself, on the final commit, and read the output. If the web application changed, load the affected pages and confirm they render. Do not rely on an agent's claim that a command passed.

## 7. Update the plan

1. If the milestone is finished: mark it done the way the project file says, remove its row from the build order, and add it to the record of built milestones with the date and one line on what it delivered.
2. If a slice remains: tick the completed tasks in its file and mark it in progress the way the project file says, naming what remains.
3. Update the documents that describe what exists (data model, flows, screens, README) if they changed, and the vocabulary if the milestone introduced or changed a term.

## 8. Pull request

1. Commit with a message that says what changed and why. Push the branch.
2. Open the pull request against `main`, assigned to the milestone in the tracker. Its description follows `.github/pull_request_template.md`: what was delivered and what was left out; the review (who reviewed, each finding and what happened to it, bugs registered); the verification commands with their real results; which models did the work; and **how to try it** - three to five actions in the running application that show the milestone working.
3. If the project runs checks on pull requests, wait for them and read the result. If they fail, fix the cause and push again; if they cannot be made to pass, convert the pull request to a draft and state what fails, with the output.
4. Never merge it and never push to `main`.

## 9. Report

End with a short summary for the maintainer: the pull request link, what the milestone now lets a user do, the findings that stayed open, what remains, and any decision that needs their answer, with the issue that waits on it.
