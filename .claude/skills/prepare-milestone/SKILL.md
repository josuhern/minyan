---
name: prepare-milestone
description: Run the preparation pass on one or more milestones of the plan - rewrite each spec against the current code, check its design, and settle the maintainer's product decisions in a grilling interview, so /next-milestone can build it unattended.
argument-hint: "[milestone-ids, e.g. 5.5 5.3 5.4]"
disable-model-invocation: true
---

# Prepare milestone

Run the **preparation pass**. Requested milestones: `$ARGUMENTS` (empty means the first milestone in the build order that is not prepared). Several ids are a batch: read and check each one, then hold one interview for all of them and open one pull request.

The result is a pull request that changes documentation only. The milestones are built later by `/next-milestone`. When that pull request is merged, an unattended run builds every prepared milestone in order with nobody to ask, so a spec is finished only when it leaves nothing to ask.

Everything about this project - where the plan is, the rules, the checks a spec must pass - is in `.claude/project.md`. Read it first.

## 1. Read

1. The vocabulary, the plan's index, and the decisions.
2. The milestone's file, including the decisions listed at its top, what the record of built milestones says about it, and the decision records it touches.
3. The code the milestone will change or build on, its tests, and the latest numbered files (migrations, preview data) for the next numbers.

Done when you can list, for every task in the old spec, whether the code already does it, contradicts it, or lacks it.

## 2. Find what the spec gets wrong

Check the old spec against each item under "Checks on a spec" in the project file and write down every miss.

Done when every task of the old spec has been checked against all of them.

## 3. Check the design

Answer the questions under "Design check" in the project file for this milestone: which existing modules it goes through, and whether it needs a new piece. Where there is a real choice between designs, it is yours to make unless a user would notice the difference; write down what you chose and why. Architecture work the milestone needs becomes a task of the milestone.

Done when the spec can say which modules each task touches.

## 4. Grill the maintainer

Separate what you found into engineering choices and product decisions. A product decision is anything a user would notice that the plan and the decisions do not already settle: who may do it, what it is called, what happens in an edge case, what is left out.

Interview the maintainer about the product decisions with the `grilling` and `domain-modeling` skills of the `mattpocock-skills` plugin: call the Skill tool for `mattpocock-skills:grilling` and for `mattpocock-skills:domain-modeling` and follow both. Here that means:

- The product decisions from steps 2 and 3 are the first round. Ask them together, numbered, each with your recommended answer, worded so that "yes" accepts it.
- An answer that opens a new decision gets a new round. Keep going until no decision is left open; never fill one in yourself.
- Facts are yours to find. Do not ask the maintainer anything the code, the plan, the vocabulary, or a decision record answers. When an answer contradicts the code or a recorded decision, say so and ask which one holds.
- Test each answer against a concrete case from the user's day before accepting it.
- When a term is settled, update the vocabulary at that moment, not at the end. Offer a decision record only for a decision that is hard to reverse, surprising without context, and the result of a real trade-off.
- Make the engineering choices yourself, following the code that exists. Do not put them to the maintainer; list them in the pull request.
- End by listing the decisions as you understood them and wait for the maintainer to confirm before writing the spec.

If the plugin is not installed, say so in one line and run the interview the same way without it.

In an unattended run there is nobody to answer: stop here and report the questions of the first round.

Done when the maintainer has confirmed the list and no task in the new spec depends on an answer you assumed.

## 5. Write

1. Add the answers to the decisions under a section headed with today's date. For every tracker issue an answer resolves, name the issue in the decision and, in the same change, record the decision on the issue the way the project file says (a comment with the decision and a pointer to the section; the waiting-on-decision mark removed).
2. Rewrite the milestone's file in the form of the model named in the project file: its status set to prepared the way the project file says, with the date and the commit of `main` it was checked against; goal; context (decisions, what is reused, the design check, engineering choices, next numbers); tasks with exact routes, roles, errors, and tests; acceptance criteria a reviewer can check; how to try it; risks, including how to slice it if it exceeds the size of one pull request; out of scope.
3. Update the milestone's row in the plan's index if its name, order, or model changed, and the backlog if something left scope.
4. Check that the vocabulary holds every term settled in step 4 and that any decision record agreed there is written.

Done when someone who reads only the milestone's file and the project's rules could build the milestone without asking anything, and someone else could review it against that file alone.

## 6. Pull request

Create the preparation branch. Run the project's lint. Open the pull request against `main` and list in its description the decisions the maintainer made and the engineering and design choices you made, so both can be checked. Leave the merge to the maintainer: merging it starts the build.
