param(
    [string]$BaseUrl = "http://localhost:3000",
    [string]$DatabaseName = "Pet Sales Analytics",
    [string]$CollectionName = "Аналитика продаж Pet Sales"
)

$ErrorActionPreference = "Stop"

$email = Read-Host "Metabase email"
$password = Read-Host "Metabase password" -AsSecureString

$body = @{
    username = $email
    password = [System.Net.NetworkCredential]::new(
        "", $password
    ).Password
} | ConvertTo-Json

$session = Invoke-RestMethod `
    -Method Post `
    -Uri "$BaseUrl/api/session" `
    -ContentType "application/json" `
    -Body $body

$headers = @{
    "X-Metabase-Session" = $session.id
}

Remove-Variable body, password

function Request {
    param(
        [string]$Method,
        [string]$Path,
        $Data = $null
    )

    $params = @{
        Method = $Method
        Uri = "$BaseUrl/api/$Path"
        Headers = $headers
        ContentType = "application/json; charset=utf-8"
    }

    if ($null -ne $Data) {
        $json = $Data | ConvertTo-Json -Depth 100
        $params.Body = [System.Text.Encoding]::UTF8.GetBytes($json)
    }

    Invoke-RestMethod @params
}

$questions = Get-Content `
    "$PSScriptRoot/questions.json" `
    -Raw -Encoding UTF8 | ConvertFrom-Json

$dashboards = Get-Content `
    "$PSScriptRoot/dashboards.json" `
    -Raw -Encoding UTF8 | ConvertFrom-Json

Write-Host "Loaded questions:" $questions.Count
Write-Host "Loaded dashboards:" $dashboards.Count

if ($questions.Count -ne 39) {
    throw "Expected 39 questions"
}

if ($dashboards.Count -ne 6) {
    throw "Expected 6 dashboards"
}

$databases = Request "GET" "database"

$database = $databases.data |
    Where-Object { $_.name -eq $DatabaseName } |
    Select-Object -First 1

if (-not $database) {
    throw "Database not found: $DatabaseName"
}

Write-Host "Database ID:" $database.id

$collections = Request "GET" "collection"

$existing = $collections |
    Where-Object {
        $_.name -eq $CollectionName -and
        -not $_.archived
    }

if ($existing) {
    throw "Collection already exists: $CollectionName"
}

$collection = Request "POST" "collection" @{
    name = $CollectionName
    description = "BigDataNiFi lab"
    color = "#509EE3"
}

$cardIds = @{}

foreach ($question in $questions) {

    $query = @{
        database = [int]$database.id
        type = $question.dataset_query.type
        native = $question.dataset_query.native
    }

    $payload = @{
        name = $question.name
        description = $question.description
        display = $question.display
        dataset_query = $query
        visualization_settings = $question.visualization_settings
        collection_id = $collection.id
    }

    if ($null -ne $question.parameters) {
        $payload.parameters = @($question.parameters)
    }

    $created = Request "POST" "card" $payload

    $cardIds[[string]$question.id] = $created.id

    Write-Host "Question created:" $question.name
}

foreach ($dashboard in $dashboards) {

    $created = Request "POST" "dashboard" @{
        name = $dashboard.name
        description = $dashboard.description
        collection_id = $collection.id
        parameters = @(
            $dashboard.parameters |
                Where-Object { $null -ne $_ }
        )
    }

    $tabIds = @{}
    $tabs = @()
    $nextTabId = -1

    foreach ($tab in $dashboard.tabs) {

        if ($null -eq $tab.id) {
            continue
        }

        $tabIds[[string]$tab.id] = $nextTabId

        $tabs += @{
            id = $nextTabId
            name = $tab.name
        }

        $nextTabId--
    }

    $dashcards = @()
    $nextCardId = -1

    foreach ($dc in $dashboard.dashcards) {

        $newCardId = $null
        $newTabId = $null

        if ($null -ne $dc.card_id) {

            $newCardId = $cardIds[[string]$dc.card_id]

            if ($null -eq $newCardId) {
                throw "Question ID not found: $($dc.card_id)"
            }
        }

        if ($null -ne $dc.dashboard_tab_id) {
            $newTabId = $tabIds[[string]$dc.dashboard_tab_id]
        }

        $dashcards += @{
            id = $nextCardId
            card_id = $newCardId
            dashboard_tab_id = $newTabId
            row = $dc.row
            col = $dc.col
            size_x = $dc.size_x
            size_y = $dc.size_y
            visualization_settings = $dc.visualization_settings
            parameter_mappings = @(
                $dc.parameter_mappings |
                    Where-Object { $null -ne $_ }
            )
            series = @()
        }

        $nextCardId--
    }

    $result = Request "PUT" "dashboard/$($created.id)" @{
        tabs = $tabs
        dashcards = $dashcards
    }

    $check = Request "GET" "dashboard/$($created.id)"

    if ($check.dashcards.Count -ne $dashboard.dashcards.Count) {
        throw "Dashboard card count mismatch: $($dashboard.name)"
    }

    Write-Host "Dashboard created:" $dashboard.name
    Write-Host "Cards:" $check.dashcards.Count
}

Write-Host ""
Write-Host "Restore completed"
Write-Host "Questions:" $cardIds.Count
Write-Host "Dashboards:" $dashboards.Count