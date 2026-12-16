---
name: linux-lab-autosubmit
description: Automate Linux lab course work on the configured CodeCode platform when a user provides their username and password. Use this skill to discover the user's course when possible, enumerate course tasks, claim code tasks and report tasks, clone generated repositories, complete the required code from the tutorial and repository templates, generate report DOCX files from the provided template when requested, commit the work, and push submissions back to the platform.
---

# Linux Lab Autosubmit

## Scope

Use this skill when the user wants Linux kernel lab code tasks, report tasks, or both completed end-to-end from platform login through submission.

At the start of a fresh run, tell the user what inputs are required before asking for them. For code-only work, ask only for the platform username and password unless course selection fails. For report work, also ask for the report metadata below.

Initial inputs for code-only work:

- username
- password

If the user requests report tasks, also ask for:

- student name
- student number
- grade, such as `2024`
- major
- instructor
- course name

Defaults and environment discovery:

- platform URL: `http://202.119.201.215`
- workspace root: use the current working directory
- tutorial file: discover under the current working directory; prefer a `.docx` whose name contains `Linux`, `kernel`, `内核`, `实验`, or `教程`
- VSCode/lab environment: discover under the current working directory; prefer a directory named `vscode`
- If the user account has exactly one course, use it automatically.
- If the user account has multiple courses, list them and ask which course to use.
- If the user explicitly provides a course URL or course ID, use that directly.
- If no tutorial file or no `vscode` environment can be found in the current working directory, tell the user the missing path and ask them to place/provide it before continuing.
- Do not persist credentials in files. Use them only for the current run.
- If Git clone/push requires credentials, use them only in the transient command and reset `origin` to a credential-free URL after push.

For fresh workspaces, read [references/environment-discovery.md](references/environment-discovery.md) before cloning or generating reports.

## Workflow

1. Log in and fetch the course page.
2. Enumerate all published missions and classify them before doing work. Follow pagination until there is no `next` page.
3. Skip report-only missions by default unless the user explicitly requests reports.
4. Identify already-claimed missions, unclaimed code missions, and unclaimed report missions.
5. Claim each requested unclaimed mission. Use code-task claiming for code work and report-task claiming for requested reports. Respect the platform cooldown between forks; if the server or page indicates a one-minute throttle, wait at least 61 seconds before the next claim.
6. Clone each claimed repository into the workspace using its generated project path.
7. Discover and read the tutorial from the current workspace, then read each repo `README` and template code before editing.
8. Complete each requested task fully:
   - kernel labs: update syscall tables, syscall counts, headers, source files, user programs, and any required makefiles together
   - application labs: implement the requested algorithm or program, not just comments or placeholders
   - do not mistake template code for completed work; verify actual required behavior
9. Run the strongest practical validation available locally.
10. For requested reports:
   - read [references/report-workflow.md](references/report-workflow.md)
   - use the discovered `vscode` directory/environment for real execution screenshots where practical
   - preserve the supplied `lab-report.docx` template structure
   - fill metadata, generate report prose, add screenshots and flowcharts, and keep report dates in ascending task order
   - submit the final report into each report repo as exactly `lab-report.docx`
11. Commit each repo separately with a task-specific message and push to its origin.
12. Clean any credential-bearing Git remote URLs.
13. Refresh the course page and report any remaining unclaimed requested missions.

## Platform Automation

If the platform matches the CodeCode/GitLab flow used by these labs, use `scripts/platform_tasks.ps1` for deterministic listing and claiming.

Examples:

```powershell
.\scripts\platform_tasks.ps1 -Username user -Password pass -Action list
.\scripts\platform_tasks.ps1 -Username user -Password pass -CourseId 63 -Action claim-code
.\scripts\platform_tasks.ps1 -Username user -Password pass -CourseId 63 -Action claim-report
```

`-BaseUrl` remains an optional override for other deployments. `-CourseId` is optional only when the account has exactly one course.

### Platform Gotchas

- Report missions on this platform can return HTTP 500 when claimed with the default Chinese project name. The script therefore tries an ASCII name/path like `mission1422-report-YYYYMMDDHHMMSS` first.
- `claim-report` continues after a mission-level 500 so later report tasks can still be claimed.
- Report repos usually already contain a placeholder `lab-report.docx`; replace that file only, keep `readme.md` unchanged, commit, and push.
- If cloning with an HTTP URL containing credentials, immediately run `git remote set-url origin <credential-free-url>` after a successful push.

## Coding Rules

- Prefer the tutorial and repository template over memory.
- Treat tasks with the same experiment chapter as related but keep their repos independent.
- For Linux 0.11 syscall additions, keep these in sync:
  - `include/linux/sys.h`
  - `include/unistd.h`
  - `kernel/system_call.s`
  - implementation file
  - user-space sample program when required
- For student-package code missing from the repo, reconstruct only what the tutorial requires and keep the implementation minimal.
- For report repos, do nothing unless the user explicitly asks for reports.

## Verification Checklist

Before claiming the work is complete:

- every requested published mission across every paginated course page is either already claimed or newly claimed
- each edited repo has a commit
- each edited repo has been pushed
- every credential-bearing Git remote URL has been cleaned
- the course page refresh shows no unclaimed requested missions
- any skipped repos are identified as reports or intentionally excluded tasks
- note any validation gaps, especially when Bochs, Word validation, or the target toolchain is unavailable locally
