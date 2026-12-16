# Environment Discovery

Use this reference when starting a fresh Linux lab run in a new workspace.

## Required Local Files

- Tutorial document: search the current working directory recursively for `.docx` files.
- Preferred tutorial name hints: `Linux`, `kernel`, `内核`, `实验`, `教程`.
- VSCode/lab environment: search the current working directory recursively for a directory named `vscode`.

## Search Pattern

PowerShell examples:

```powershell
Get-ChildItem -Path . -Recurse -File -Filter *.docx
Get-ChildItem -Path . -Recurse -Directory -Filter vscode
```

If multiple tutorial candidates exist, prefer the one most clearly matching the current course tutorial. If still ambiguous, show the candidates and ask the user to choose.

If the `vscode` directory is missing, continue code editing tasks when possible but do not claim that real VSCode/Bochs screenshots were captured.

## User Prompt At Start

For code-only tasks, ask for:

- platform username
- platform password

For reports, also ask for:

- student name
- student number
- grade
- major
- instructor
- course name

Course ID is only needed when the account has more than one course or the user wants a specific course.
