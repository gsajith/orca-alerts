# orca-alerts

A Mac app that shows a Bubble on screen for each Agent in Orca that is Waiting for the user, and switches Orca to that Agent when a Bubble is clicked.

## Language

**Agent**:
One AI coding agent session running in an Orca terminal. A Worktree can hold several Agents.
_Avoid_: Worker, session

**Worktree**:
The Orca worktree an Agent runs in.
_Avoid_: Workspace, branch

**Waiting**:
The state of an Agent that cannot continue until the user acts: it asked a question, it hit a permission prompt, or its turn ended and the user has not Seen it since.
_Avoid_: Idle, blocked, needs attention

**Seen**:
An Agent whose turn has ended is Seen once the user views it in Orca. A Seen Agent is no longer Waiting.
_Avoid_: Read, acknowledged, dismissed

**Bubble**:
The on-screen indicator for one Waiting Agent, showing the Character, the Worktree name (the repo name for a repo's main Worktree) and a snippet of the Agent's last message, or its conversation name when there is none.
_Avoid_: Alert, notification, badge

**Character**:
The illustration drawn in every Bubble. All Bubbles share one Character.
_Avoid_: Avatar, mascot, pet

**Overlay**:
The floating, always-on-top area of the screen where Bubbles appear.
_Avoid_: Window, widget, dock
