# Linux Lab Autosubmit Skill -- Comprehensive Test Suite
# Run: powershell -ExecutionPolicy Bypass -File tests\test_skill.ps1

$ErrorActionPreference = 'Continue'
$ScriptRoot = Split-Path -Parent $PSScriptRoot
$TestDir = "$PSScriptRoot"
$TestsPassed = 0
$TestsFailed = 0
$TestsSkipped = 0

function Assert-Equal {
    param($Actual, $Expected, $TestName)
    if ($Actual -eq $Expected) {
        Write-Host "  PASS: $TestName" -ForegroundColor Green
        $script:TestsPassed++
    } else {
        Write-Host "  FAIL: $TestName" -ForegroundColor Red
        Write-Host "    Expected: $Expected" -ForegroundColor Red
        Write-Host "    Actual:   $Actual" -ForegroundColor Red
        $script:TestsFailed++
    }
}

function Assert-True {
    param($Condition, $TestName)
    if ($Condition) {
        Write-Host "  PASS: $TestName" -ForegroundColor Green
        $script:TestsPassed++
    } else {
        Write-Host "  FAIL: $TestName" -ForegroundColor Red
        $script:TestsFailed++
    }
}

function Assert-FileExists {
    param($Path, $TestName)
    if (Test-Path $Path) {
        Write-Host "  PASS: $TestName" -ForegroundColor Green
        $script:TestsPassed++
    } else {
        Write-Host "  FAIL: $TestName -- file not found: $Path" -ForegroundColor Red
        $script:TestsFailed++
    }
}

# =============================================================================
# Test Suite 1: File Structure
# =============================================================================
Write-Host "`n=== Test Suite 1: File Structure ===" -ForegroundColor Cyan

Assert-FileExists -Path "$ScriptRoot\.claude\skills\linux-lab-autosubmit.md" -TestName "Skill definition file"
Assert-FileExists -Path "$ScriptRoot\scripts\platform_tasks.ps1" -TestName "platform_tasks.ps1"
Assert-FileExists -Path "$ScriptRoot\scripts\render_report_docx.py" -TestName "render_report_docx.py"
Assert-FileExists -Path "$ScriptRoot\references\report-workflow.md" -TestName "report-workflow.md"
Assert-FileExists -Path "$ScriptRoot\references\environment-discovery.md" -TestName "environment-discovery.md"
Assert-FileExists -Path "$TestDir\create_mock_docx.py" -TestName "create_mock_docx.py (test helper)"
Assert-FileExists -Path "$TestDir\validate_docx.py" -TestName "validate_docx.py (test helper)"

# =============================================================================
# Test Suite 2: platform_tasks.ps1 -- Syntax and Parameters
# =============================================================================
Write-Host "`n=== Test Suite 2: platform_tasks.ps1 Syntax and Parameters ===" -ForegroundColor Cyan

try {
    $null = Get-Command "$ScriptRoot\scripts\platform_tasks.ps1" -ErrorAction Stop
    Write-Host "  PASS: platform_tasks.ps1 is parseable" -ForegroundColor Green
    $TestsPassed++
} catch {
    Write-Host "  FAIL: platform_tasks.ps1 has syntax errors: $_" -ForegroundColor Red
    $TestsFailed++
}

$ast = [System.Management.Automation.Language.Parser]::ParseFile(
    "$ScriptRoot\scripts\platform_tasks.ps1", [ref]$null, [ref]$null
)
$paramBlock = $ast.ParamBlock
Assert-True -Condition ($paramBlock -ne $null) -TestName "Has param block"
if ($paramBlock) {
    $paramNames = $paramBlock.Parameters.Name | ForEach-Object { $_ }
    Assert-True -Condition ($paramNames -contains '$Username') -TestName "Has -Username parameter"
    Assert-True -Condition ($paramNames -contains '$Password') -TestName "Has -Password parameter"
    Assert-True -Condition ($paramNames -contains '$CourseId') -TestName "Has -CourseId parameter"
    Assert-True -Condition ($paramNames -contains '$BaseUrl') -TestName "Has -BaseUrl parameter"
    Assert-True -Condition ($paramNames -contains '$Action') -TestName "Has -Action parameter"
}

$actionParam = $paramBlock.Parameters | Where-Object { $_.Name -eq 'Action' }
if ($actionParam) {
    $hasValidateSet = ($actionParam.Attributes | Where-Object {
        $_ -is [System.Management.Automation.Language.AttributeAst] -and $_.TypeName.Name -eq 'ValidateSet'
    }).Count -gt 0
    Assert-True -Condition $hasValidateSet -TestName "Action has ValidateSet attribute"
}

# =============================================================================
# Test Suite 3: platform_tasks.ps1 -- Regex Patterns
# =============================================================================
Write-Host "`n=== Test Suite 3: platform_tasks.ps1 Regex Patterns ===" -ForegroundColor Cyan

# Auth token regex
$loginHtml = '<input type="hidden" name="authenticity_token" value="abc123token" />'
$tokenMatch = [regex]::Match($loginHtml, 'name="authenticity_token" value="([^"]+)"')
Assert-Equal $tokenMatch.Groups[1].Value "abc123token" "Auth token regex"

# Course ID regex
$courseMatch = [regex]::Match(
    '<a class="text-plain" href="/courses/63"><span class="course-name">' + "`n    Linux Kernel Lab`n</span>",
    '<a class="text-plain" href="/courses/(?<id>\d+)"><span class="course-name">\s*(?<title>.*?)\s*</span>',
    [System.Text.RegularExpressions.RegexOptions]::Singleline
)
Assert-Equal $courseMatch.Groups['id'].Value "63" "Course ID regex"
Assert-Equal ($courseMatch.Groups['title'].Value -replace '<[^>]+>', '').Trim() "Linux Kernel Lab" "Course title regex"

# Mission ID regex
$missionMatch = [regex]::Match(
    '<a href="/missions/1422"><span class="project-full-name"><span class="namespace-name">' + "`n    Linux syscall experiment`n</span></span></a>some stuff</h3>",
    '<a href="/missions/(?<id>\d+)"><span class="project-full-name"><span class="namespace-name">\s*(?<title>.*?)\s*</span></span></a>(?<tail>.*?)</h3>',
    [System.Text.RegularExpressions.RegexOptions]::Singleline
)
Assert-Equal $missionMatch.Groups['id'].Value "1422" "Mission ID regex"
Assert-Equal ($missionMatch.Groups['title'].Value -replace '<[^>]+>', '').Trim() "Linux syscall experiment" "Mission title regex"

# Report/unclaimed text detection using Unicode codepoints (mirrors platform_tasks.ps1)
$reportWord = [char]0x62A5 + [char]0x544A
$unclaimWord = [char]0x672A + [char]0x9886 + [char]0x53D6

$reportMissionTitle = "Linux lab " + $reportWord
$isReport = $reportMissionTitle.Contains($reportWord) -or ($reportMissionTitle -match 'report')
Assert-True $isReport "Report mission detection"

Assert-True ("experiment report" -match 'report') "Report mission detection (English)"

$unclaimedTail = "some stuff " + $unclaimWord
$isUnclaimed = $unclaimedTail.Contains($unclaimWord)
Assert-True $isUnclaimed "Unclaimed detection (present)"

$claimedTail = "some stuff"
Assert-True (-not $claimedTail.Contains($unclaimWord)) "Claimed detection (absent)"

# Pagination regex
$paginationHtml = '<a rel="next" class="page-link" href="/courses/63?page=2">'
$nextMatch = [regex]::Match($paginationHtml, '<a rel="next" class="page-link" href="(?<href>[^"]+)">')
Assert-Equal $nextMatch.Groups['href'].Value "/courses/63?page=2" "Pagination next page regex"

# Namespace extraction regex
$claimHtml = '<select><option selected="selected" value="user123">user123</option></select>'
$nsMatch = [regex]::Match($claimHtml, 'selected="selected" value="([^"]+)"')
Assert-Equal $nsMatch.Groups[1].Value "user123" "Namespace extraction regex"

# =============================================================================
# Test Suite 4: platform_tasks.ps1 -- Claim Logic
# =============================================================================
Write-Host "`n=== Test Suite 4: platform_tasks.ps1 Claim Logic ===" -ForegroundColor Cyan

$scriptContent = Get-Content "$ScriptRoot\scripts\platform_tasks.ps1" -Raw

Assert-True ($scriptContent -match 'mission\$\(.*?\)-report-') "Report claim tries ASCII path first"
Assert-True ($scriptContent -match 'if \(\$statusCode -ne 500\)') "Report claim continues on HTTP 500"
Assert-True ($scriptContent -match 'Start-Sleep -Seconds 61') "61-second cooldown between claims"
Assert-True ($scriptContent.Contains('0x9886')) "Claim button text uses Unicode encoding"

$candidateCount = [regex]::Matches($scriptContent, '@\{ Name = [^}]+Path = [^}]+\}').Count
Assert-True ($candidateCount -ge 8) "Adequate claim candidate fallbacks (found $candidateCount)"

# =============================================================================
# Test Suite 5: render_report_docx.py -- Syntax and Parameters
# =============================================================================
Write-Host "`n=== Test Suite 5: render_report_docx.py Syntax and Parameters ===" -ForegroundColor Cyan

$pyPath = "$ScriptRoot\scripts\render_report_docx.py"

# Check Python syntax via py_compile
$pyCompileCmd = "import py_compile; py_compile.compile(r'" + $pyPath + "', doraise=True)"
$pySyntaxResult = & python -c $pyCompileCmd 2>&1
if ($LASTEXITCODE -eq 0) {
    Write-Host "  PASS: render_report_docx.py compiles without syntax errors" -ForegroundColor Green
    $TestsPassed++
} else {
    Write-Host "  FAIL: render_report_docx.py has syntax errors" -ForegroundColor Red
    Write-Host "    $pySyntaxResult" -ForegroundColor Red
    $TestsFailed++
}

$pyScript = Get-Content "$ScriptRoot\scripts\render_report_docx.py" -Raw

$requiredArgs = @(
    '--template', '--content', '--output',
    '--student-name', '--student-number', '--grade',
    '--major', '--instructor', '--course-name', '--report-date'
)
foreach ($arg in $requiredArgs) {
    Assert-True ($pyScript -match [regex]::Escape($arg)) "Has $arg parameter"
}

# =============================================================================
# Test Suite 6: render_report_docx.py -- Core Logic
# =============================================================================
Write-Host "`n=== Test Suite 6: render_report_docx.py Core Logic ===" -ForegroundColor Cyan

$pyContent = Get-Content "$ScriptRoot\scripts\render_report_docx.py" -Raw

# Check for the 6 standard report section labels
# The Python file uses \uXXXX escape sequences, not literal Chinese characters
$sectionEscapes = @(
    '实验目的',
    '实验内容',
    '实验步骤',
    '运行结果',
    '流程图',
    '实验体会'
)
$sectionIdx = 0
foreach ($esc in $sectionEscapes) {
    Assert-True ($pyContent -match $esc) "Report section $sectionIdx referenced in script (\\u escape)"
    $sectionIdx++
}

Assert-True ($pyScript -match 'copy_images_and_rewrite_rids') "Image copy and RID rewrite function"
Assert-True ($pyScript -match 'replace_placeholder_runs') "Placeholder replacement function"
Assert-True ($pyScript -match 'replace_grade_run') "Grade replacement function"
Assert-True ($pyScript -match 'FONT_HEITI|FONT_SONGTI') "Chinese font definitions"
Assert-True ($pyScript -match 'apply_run_style') "Run style application function"
Assert-True ($pyScript -match 'apply_paragraph_style') "Paragraph style application function"

# =============================================================================
# Test Suite 7: render_report_docx.py -- Functional Test
# =============================================================================
Write-Host "`n=== Test Suite 7: render_report_docx.py Functional Test ===" -ForegroundColor Cyan

$workDir = "$TestDir\temp"
if (Test-Path $workDir) { Remove-Item -Recurse -Force $workDir }
New-Item -ItemType Directory -Force $workDir | Out-Null

try {
    $templatePath = "$workDir\template.docx"
    $contentPath = "$workDir\content.docx"
    $outputPath = "$workDir\output.docx"

    # Step 1: Create mock DOCX files
    $createResult = & python "$TestDir\create_mock_docx.py" $templatePath $contentPath 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  PASS: Mock DOCX files created" -ForegroundColor Green
        $TestsPassed++
    } else {
        Write-Host "  FAIL: Could not create mock DOCX: $createResult" -ForegroundColor Red
        $TestsFailed++
        throw "Cannot continue functional test"
    }

    # Step 2: Run render_report_docx.py with mock data
    $renderArgs = @(
        '--template', $templatePath,
        '--content', $contentPath,
        '--output', $outputPath,
        '--student-name', 'TestStudent',
        '--student-number', '2024001',
        '--grade', '2024',
        '--major', 'ComputerScience',
        '--instructor', 'ProfTest',
        '--course-name', 'LinuxKernelLab',
        '--report-date', '2026-05-25'
    )
    $renderResult = & python "$ScriptRoot\scripts\render_report_docx.py" @renderArgs 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  PASS: render_report_docx.py executed successfully" -ForegroundColor Green
        $TestsPassed++
    } else {
        Write-Host "  FAIL: render_report_docx.py execution failed: $renderResult" -ForegroundColor Red
        $TestsFailed++
    }

    # Step 3: Validate output is a valid ZIP archive
    if (Test-Path $outputPath) {
        try {
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            $zip = [System.IO.Compression.ZipFile]::OpenRead($outputPath)
            $zip.Dispose()
            Write-Host "  PASS: Output DOCX is a valid ZIP archive" -ForegroundColor Green
            $TestsPassed++
        } catch {
            Write-Host "  FAIL: Output DOCX is not a valid ZIP: $_" -ForegroundColor Red
            $TestsFailed++
        }
    } else {
        Write-Host "  FAIL: Output DOCX file was not created" -ForegroundColor Red
        $TestsFailed++
    }

    # Step 4: Validate metadata content
    $validateResult = & python "$TestDir\validate_docx.py" $outputPath 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  PASS: Output DOCX metadata validation" -ForegroundColor Green
        $TestsPassed++
    } else {
        Write-Host "  FAIL: Output DOCX metadata check failed" -ForegroundColor Red
        Write-Host "    $validateResult" -ForegroundColor Red
        $TestsFailed++
    }

} catch {
    Write-Host "  SKIP: Functional DOCX test skipped: $_" -ForegroundColor Yellow
    $TestsSkipped++
} finally {
    if (Test-Path $workDir) { Remove-Item -Recurse -Force $workDir }
}

# =============================================================================
# Test Suite 8: Skill Definition Validation
# =============================================================================
Write-Host "`n=== Test Suite 8: Skill Definition Validation ===" -ForegroundColor Cyan

$skillContent = Get-Content "$ScriptRoot\.claude\skills\linux-lab-autosubmit.md" -Raw

Assert-True ($skillContent -match 'When to Use') "Has 'When to Use' section"
Assert-True ($skillContent -match 'Required Inputs') "Has 'Required Inputs' section"
Assert-True ($skillContent -match 'Defaults and Environment Discovery') "Has defaults section"
Assert-True ($skillContent -match 'Workflow') "Has 'Workflow' section"
Assert-True ($skillContent -match 'Platform Automation') "Has 'Platform Automation' section"
Assert-True ($skillContent -match 'Coding Rules') "Has 'Coding Rules' section"
Assert-True ($skillContent -match 'Verification Checklist') "Has 'Verification Checklist' section"

Assert-True ($skillContent -match 'platform_tasks\.ps1.*-Action list') "Documents list action"
Assert-True ($skillContent -match 'platform_tasks\.ps1.*-Action claim-code') "Documents claim-code action"
Assert-True ($skillContent -match 'platform_tasks\.ps1.*-Action claim-report') "Documents claim-report action"

Assert-True ($skillContent -match 'report-workflow\.md') "References report-workflow.md"
Assert-True ($skillContent -match 'environment-discovery\.md') "References environment-discovery.md"

# =============================================================================
# Test Suite 9: Edge Cases and Gotchas
# =============================================================================
Write-Host "`n=== Test Suite 9: Edge Cases and Gotchas ===" -ForegroundColor Cyan

Assert-True ($skillContent -match 'HTTP 500') "Documents HTTP 500 report mission gotcha"
Assert-True ($skillContent -match 'ASCII|ascii') "Documents ASCII name fallback for reports"
Assert-True ($skillContent -match 'credential-free|credential') "Documents credential cleanup"
Assert-True ($skillContent -match '61 seconds|cooldown|throttle') "Documents platform cooldown"
Assert-True ($skillContent -match 'sys\.h') "References sys.h for syscall additions"
Assert-True ($skillContent -match 'unistd\.h') "References unistd.h"
Assert-True ($skillContent -match 'system_call\.s') "References system_call.s"

# =============================================================================
# Test Suite 10: Reference Document Validation
# =============================================================================
Write-Host "`n=== Test Suite 10: Reference Document Validation ===" -ForegroundColor Cyan

$reportRef = Get-Content "$ScriptRoot\references\report-workflow.md" -Raw
Assert-True ($reportRef -match 'Required Metadata') "report-workflow.md has metadata section"
Assert-True ($reportRef -match 'Template Rules') "report-workflow.md has template rules"
Assert-True ($reportRef -match 'Formatting Rules') "report-workflow.md has formatting rules"
Assert-True ($reportRef -match 'Content Rules') "report-workflow.md has content rules"
Assert-True ($reportRef -match 'lab-report\.docx') "report-workflow.md references lab-report.docx"

$envRef = Get-Content "$ScriptRoot\references\environment-discovery.md" -Raw
Assert-True ($envRef -match 'Required Local Files') "environment-discovery.md has files section"
Assert-True ($envRef -match 'vscode') "environment-discovery.md references vscode directory"
Assert-True ($envRef -match '\.docx') "environment-discovery.md references .docx tutorial files"

# =============================================================================
# Test Suite 11: Error Handling (No Network Required)
# =============================================================================
Write-Host "`n=== Test Suite 11: platform_tasks.ps1 Error Handling ===" -ForegroundColor Cyan

$helpResult = & powershell -NoProfile -ExecutionPolicy Bypass -File "$ScriptRoot\scripts\platform_tasks.ps1" 2>&1
$helpExit = $LASTEXITCODE
$missingParamOk = ($helpExit -ne 0) -or ($helpResult -match 'Username|Password|Parameter|Missing|Mandatory')
Assert-True $missingParamOk "Fails gracefully without parameters"

$invalidResult = & powershell -NoProfile -ExecutionPolicy Bypass -File "$ScriptRoot\scripts\platform_tasks.ps1" -Username "test" -Password "test" -Action "invalid" 2>&1
$invalidExit = $LASTEXITCODE
$invalidOk = ($invalidExit -ne 0) -or ($invalidResult -match 'ValidateSet|invalid|Cannot|valid')
Assert-True $invalidOk "Rejects invalid Action value"

# =============================================================================
# Summary
# =============================================================================
Write-Host ""
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "TEST SUMMARY" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
$total = $TestsPassed + $TestsFailed + $TestsSkipped
Write-Host "  Total:   $total"
Write-Host "  Passed:  $TestsPassed" -ForegroundColor Green
if ($TestsFailed -gt 0) {
    Write-Host "  Failed:  $TestsFailed" -ForegroundColor Red
} else {
    Write-Host "  Failed:  $TestsFailed" -ForegroundColor Green
}
Write-Host "  Skipped: $TestsSkipped" -ForegroundColor Yellow
Write-Host "============================================================" -ForegroundColor Cyan

if ($TestsFailed -gt 0) {
    Write-Host "`nSOME TESTS FAILED. Review the output above." -ForegroundColor Red
    exit 1
} else {
    Write-Host "`nAll tests passed!" -ForegroundColor Green
    exit 0
}
