Study issue {{ISSUE}} of the public repository anomalyco/opencode, reproduce it with opencode-drive, and report. Do not copy a reproduction script from the issue. Write your own.

In this order:
1. Open the issue in your browser: `blood-browser screenshot https://github.com/anomalyco/opencode/issues/{{ISSUE}} --viewport 1200x1400 -o issue.png`, then show it with desk_open (app "editor"). Read it with `curl -s https://api.github.com/repos/anomalyco/opencode/issues/{{ISSUE}}` and the same address followed by /comments.
2. Load the opencode-drive skill. Write drive.ts, which reproduces the problem with a simulated model and also shows a control case that works. Show drive.ts with desk_open. The installed opencode 2.6.7 is the target; leave the `opencode` option out.
3. Run it with term_run: `opencode-drive run ./drive.ts`. Fix the script until it runs. Copy its screenshots into your folder as PNG files, look at them, and show the most telling one with desk_open.
4. Find the likely cause in the source: read files with `curl -s https://raw.githubusercontent.com/anomalyco/opencode/dev/<path>`. Mark it as unconfirmed unless you proved it.
5. In the report, add the likely cause, then a section "Proposal" with, in English, the exact comment you suggest posting on the issue. It must include drive.ts, short and in English, in a <details> block, with the command to run it.
