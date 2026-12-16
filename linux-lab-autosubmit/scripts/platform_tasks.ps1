param(
    [string]$BaseUrl = 'http://202.119.201.215',
    [int]$CourseId,
    [Parameter(Mandatory = $true)][string]$Username,
    [Parameter(Mandatory = $true)][string]$Password,
    [ValidateSet('list', 'claim-code', 'claim-report')][string]$Action = 'list'
)

$ErrorActionPreference = 'Stop'
$session = New-Object Microsoft.PowerShell.Commands.WebRequestSession
$claimText = ([string][char]0x9886 + [string][char]0x53D6 + [string][char]0x4EFB + [string][char]0x52A1)
$reportText = ([string][char]0x62A5 + [string][char]0x544A)
$unclaimedText = ([string][char]0x672A + [string][char]0x9886 + [string][char]0x53D6)

function Login {
    $login = Invoke-WebRequest -UseBasicParsing "$BaseUrl/users/sign_in" -WebSession $session
    $token = [regex]::Match($login.Content, 'name="authenticity_token" value="([^"]+)"').Groups[1].Value
    $body = @{
        authenticity_token = $token
        'user[login]' = $Username
        'user[password]' = $Password
    }
    Invoke-WebRequest -UseBasicParsing "$BaseUrl/users/sign_in" -Method Post -Body $body -WebSession $session | Out-Null
}

function Get-Courses {
    $page = Invoke-WebRequest -UseBasicParsing "$BaseUrl/dashboard/courses" -WebSession $session
    $matches = [regex]::Matches(
        $page.Content,
        '<a class="text-plain" href="/courses/(?<id>\d+)"><span class="course-name">\s*(?<title>.*?)\s*</span>',
        [System.Text.RegularExpressions.RegexOptions]::Singleline
    )
    foreach ($match in $matches) {
        [pscustomobject]@{
            Id = [int]$match.Groups['id'].Value
            Title = ($match.Groups['title'].Value -replace '<[^>]+>', '').Trim()
        }
    }
}

function Resolve-CourseId {
    if ($CourseId) {
        return $CourseId
    }

    $courses = @(Get-Courses)
    if ($courses.Count -eq 1) {
        return $courses[0].Id
    }
    if ($courses.Count -eq 0) {
        throw 'No courses found for this account.'
    }

    $summary = ($courses | ForEach-Object { "$($_.Id): $($_.Title)" }) -join '; '
    throw "Multiple courses found. Re-run with -CourseId. Available courses: $summary"
}

function Get-Missions {
    $nextPath = "/courses/$CourseId"
    while ($nextPath) {
        $page = Invoke-WebRequest -UseBasicParsing "$BaseUrl$nextPath" -WebSession $session
        $matches = [regex]::Matches(
            $page.Content,
            '<a href="/missions/(?<id>\d+)"><span class="project-full-name"><span class="namespace-name">\s*(?<title>.*?)\s*</span></span></a>(?<tail>.*?)</h3>',
            [System.Text.RegularExpressions.RegexOptions]::Singleline
        )
        foreach ($match in $matches) {
            $title = ($match.Groups['title'].Value -replace '<[^>]+>', '').Trim()
            $tail = $match.Groups['tail'].Value
            [pscustomobject]@{
                Id = [int]$match.Groups['id'].Value
                Title = $title
                IsReport = $title.Contains($reportText) -or ($title -match 'report')
                IsClaimed = -not $tail.Contains($unclaimedText)
            }
        }

        $nextMatch = [regex]::Match($page.Content, '<a rel="next" class="page-link" href="(?<href>[^"]+)">')
        $nextPath = if ($nextMatch.Success) { $nextMatch.Groups['href'].Value } else { $null }
    }
}

function Claim-Mission($mission) {
    $page = Invoke-WebRequest -UseBasicParsing "$BaseUrl/missions/$($mission.Id)/getmissionbynew" -WebSession $session
    $token = [regex]::Match($page.Content, 'name="authenticity_token" value="([^"]+)"').Groups[1].Value
    $namespace = [regex]::Match($page.Content, 'selected="selected" value="([^"]+)"').Groups[1].Value
    $name = [regex]::Match($page.Content, 'name="project\[name\]".*?value="([^"]+)"').Groups[1].Value
    $stamp = [DateTime]::UtcNow.ToString('yyyyMMddHHmmss')

    if ($mission.IsReport) {
        $candidates = @(
            @{ Name = "mission$($mission.Id)-report-$stamp"; Path = "mission$($mission.Id)-report-$stamp" },
            @{ Name = $name; Path = "mission$($mission.Id)" },
            @{ Name = "$name-temp"; Path = "mission$($mission.Id)-temp" },
            @{ Name = "$name-temp2"; Path = "mission$($mission.Id)-temp2" },
            @{ Name = "$name-temp3"; Path = "mission$($mission.Id)-temp3" },
            @{ Name = "$name-$stamp"; Path = "mission$($mission.Id)-$stamp" }
        )
    } else {
        $candidates = @(
            @{ Name = $name; Path = "mission$($mission.Id)" },
            @{ Name = "$name-temp"; Path = "mission$($mission.Id)-temp" },
            @{ Name = "$name-temp2"; Path = "mission$($mission.Id)-temp2" },
            @{ Name = "$name-temp3"; Path = "mission$($mission.Id)-temp3" },
            @{ Name = "mission$($mission.Id)-$stamp"; Path = "mission$($mission.Id)-$stamp" }
        )
    }

    foreach ($candidate in $candidates) {
        $body = @{
            utf8 = '&#x2713;'
            authenticity_token = $token
            'project[name]' = $candidate.Name
            'project[namespace_id]' = $namespace
            'project[path]' = $candidate.Path
            commit = $claimText
        }
        try {
            $response = Invoke-WebRequest -UseBasicParsing "$BaseUrl/missions/$($mission.Id)/creatmissionproject" -Method Post -Body $body -WebSession $session
            return [pscustomobject]@{
                Id = $mission.Id
                Title = $mission.Title
                Path = $candidate.Path
                Url = $response.BaseResponse.ResponseUri.AbsoluteUri
                Status = 'claimed'
            }
        } catch {
            $statusCode = $_.Exception.Response.StatusCode.value__
            if ($statusCode -ne 500) {
                throw
            }
        }
    }

    [pscustomobject]@{
        Id = $mission.Id
        Title = $mission.Title
        Path = $null
        Url = $null
        Status = 'failed-500'
    }
}

Login
$CourseId = Resolve-CourseId
$missions = @(Get-Missions)

if ($Action -eq 'list') {
    $missions | Format-Table -AutoSize
    exit 0
}

$targets = if ($Action -eq 'claim-report') {
    @($missions | Where-Object { $_.IsReport -and -not $_.IsClaimed })
} else {
    @($missions | Where-Object { -not $_.IsReport -and -not $_.IsClaimed })
}

$results = @()
foreach ($mission in $targets) {
    $results += Claim-Mission $mission
    if ($mission -ne $targets[-1]) {
        Start-Sleep -Seconds 61
    }
}
$results | Format-Table -AutoSize
