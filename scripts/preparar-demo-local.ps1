#Requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
$baseUrl = "http://localhost:8080"
$apiUrl = "$baseUrl/api/v1"
$webSession = New-Object Microsoft.PowerShell.Commands.WebRequestSession
$demoPassword = "SicomatDemo2026!"
$demoPin = "482913"

$configuredDbUrl = $env:DB_URL
if ([string]::IsNullOrWhiteSpace($configuredDbUrl)) {
    $envFile = Join-Path (Split-Path $PSScriptRoot -Parent) ".env"
    if (Test-Path -LiteralPath $envFile) {
        $dbLine = Get-Content -LiteralPath $envFile | Where-Object { $_ -match '^\s*DB_URL\s*=' } | Select-Object -First 1
        if ($dbLine) {
            $configuredDbUrl = ($dbLine -replace '^\s*DB_URL\s*=\s*', '').Trim().Trim('"').Trim("'")
        }
    }
}
if ([string]::IsNullOrWhiteSpace($configuredDbUrl) -or
    $configuredDbUrl -notmatch '^jdbc:postgresql://(localhost|127\.0\.0\.1|\[::1\])(:\d+)?/') {
    throw "Por segurança, esta carga só funciona quando DB_URL aponta para PostgreSQL local (localhost/127.0.0.1). Confira o .env sem compartilhar seus valores."
}

function New-BasicHeader([PSCredential] $Credential) {
    $plainPassword = $Credential.GetNetworkCredential().Password
    $bytes = [System.Text.Encoding]::UTF8.GetBytes("$($Credential.UserName):$plainPassword")
    return "Basic $([Convert]::ToBase64String($bytes))"
}

function Invoke-SicomatApi {
    param(
        [Parameter(Mandatory = $true)][string] $Path,
        [Parameter(Mandatory = $true)][PSCredential] $Credential,
        [ValidateSet("GET", "POST", "PATCH", "PUT")][string] $Method = "GET",
        [object] $Body
    )

    $headers = @{
        Authorization = New-BasicHeader $Credential
        Accept = "application/json"
    }

    if ($Method -notin @("GET", "HEAD", "OPTIONS")) {
        $csrf = Invoke-RestMethod -Uri "$apiUrl/csrf" -Method GET -Headers $headers -WebSession $webSession
        $headers[$csrf.headerName] = $csrf.token
    }

    $request = @{
        Uri = "$apiUrl$Path"
        Method = $Method
        Headers = $headers
        WebSession = $webSession
    }
    if ($null -ne $Body) {
        $request.ContentType = "application/json; charset=utf-8"
        $request.Body = ConvertTo-Json -InputObject $Body -Depth 10 -Compress
    }

    return Invoke-RestMethod @request
}

function Get-OrCreateDemoUser {
    param(
        [array] $Users,
        [PSCredential] $SystemCredential,
        [string] $Name,
        [string] $Registration,
        [string] $Role,
        [string] $Sector
    )

    $found = $Users | Where-Object { $_.matricula -eq $Registration } | Select-Object -First 1
    if ($null -ne $found) {
        if (-not $found.ativo -or $found.perfil -ne $Role -or $found.setor -ne $Sector) {
            throw "A matrícula $Registration já existe com perfil, setor ou situação diferente. Não alterei essa conta."
        }
        return $found
    }

    return Invoke-SicomatApi -Path "/usuarios" -Credential $SystemCredential -Method POST -Body @{
        nome = $Name
        matricula = $Registration
        senhaInicial = $demoPassword
        perfil = $Role
        setor = $Sector
        turno = "Demonstração"
    }
}

Write-Host "Preparação de dados fictícios para demonstração local do SICOMAT" -ForegroundColor Cyan
Write-Host "A API usada será $baseUrl. Nenhum dado será apagado."
$confirmation = Read-Host "Digite DEMO para continuar e adicionar os registros fictícios ao banco local"
if ($confirmation -cne "DEMO") {
    Write-Host "Cancelado; nenhum registro foi criado."
    return
}
$systemCredential = Get-Credential -Message "Informe a matrícula e a senha do Administrador do Sistema"

try {
    $account = Invoke-SicomatApi -Path "/conta" -Credential $systemCredential
} catch {
    throw "Não consegui autenticar no SICOMAT local. Confirme que a aplicação está aberta em $baseUrl e que as credenciais estão corretas."
}
if ($account.perfil -ne "ADMINISTRADOR_SISTEMA") {
    throw "A conta informada não é Administrador do Sistema. O script parou sem criar dados."
}

$users = @(Invoke-SicomatApi -Path "/usuarios" -Credential $systemCredential)
$stockAdmin = Get-OrCreateDemoUser -Users $users -SystemCredential $systemCredential `
    -Name "Administrador do Estoque - Demonstração" -Registration "DEMO-ESTOQUE" `
    -Role "ADMINISTRADOR_ESTOQUE" -Sector $account.setor
$users += $stockAdmin
$operator = Get-OrCreateDemoUser -Users $users -SystemCredential $systemCredential `
    -Name "Operador do Estoque - Demonstração" -Registration "DEMO-OPERADOR" `
    -Role "OPERADOR_ESTOQUE" -Sector $account.setor

$demoSecurePassword = ConvertTo-SecureString $demoPassword -AsPlainText -Force
$stockAdminCredential = [PSCredential]::new("DEMO-ESTOQUE", $demoSecurePassword)
$operatorCredential = [PSCredential]::new("DEMO-OPERADOR", $demoSecurePassword)
try {
    $null = Invoke-SicomatApi -Path "/conta" -Credential $stockAdminCredential
    $null = Invoke-SicomatApi -Path "/conta" -Credential $operatorCredential
} catch {
    throw "As contas de demonstração existem, mas não aceitam a senha demonstrativa esperada. Não alterei senhas; peça ao Administrador do Sistema para redefini-las ou use uma base local nova."
}

$receivers = @(Invoke-SicomatApi -Path "/recebedores" -Credential $systemCredential)
$demoReceivers = @(
    @{ Name = "Alex Silva (Demonstração)"; Registration = "REC-DEMO-01" },
    @{ Name = "Bruno Martins (Demonstração)"; Registration = "REC-DEMO-02" },
    @{ Name = "Carla Nunes (Demonstração)"; Registration = "REC-DEMO-03" },
    @{ Name = "Diego Oliveira (Demonstração)"; Registration = "REC-DEMO-04" },
    @{ Name = "Fernanda Costa (Demonstração)"; Registration = "REC-DEMO-05" },
    @{ Name = "Gustavo Lima (Demonstração)"; Registration = "REC-DEMO-06" },
    @{ Name = "Helena Rocha (Demonstração)"; Registration = "REC-DEMO-07" },
    @{ Name = "João Pedro (Demonstração)"; Registration = "REC-DEMO-08" },
    @{ Name = "Larissa Alves (Demonstração)"; Registration = "REC-DEMO-09" },
    @{ Name = "Patrícia Souza (Demonstração)"; Registration = "REC-DEMO-10" }
)
foreach ($demoReceiver in $demoReceivers) {
    $receiver = $receivers | Where-Object { $_.matricula -eq $demoReceiver.Registration } | Select-Object -First 1
    if ($null -eq $receiver) {
        $receiver = Invoke-SicomatApi -Path "/recebedores" -Credential $systemCredential -Method POST -Body @{
            nome = $demoReceiver.Name
            matricula = $demoReceiver.Registration
            pinInicial = $demoPin
        }
        $receivers += $receiver
    }
}

$materials = @(Invoke-SicomatApi -Path "/materiais" -Credential $stockAdminCredential)
$demoMaterials = @(
    @{ Name = "HT"; CreateName = "HT (Demonstração)"; Prefix = "HT-DEMO" },
    @{ Name = "Tonfa"; CreateName = "Tonfa (Demonstração)"; Prefix = "TON-DEMO" },
    @{ Name = "TPD (Demonstração)"; CreateName = "TPD (Demonstração)"; Prefix = "TPD-DEMO" },
    @{ Name = "Impressora (Demonstração)"; CreateName = "Impressora (Demonstração)"; Prefix = "IMP-DEMO" },
    @{ Name = "Taser (Demonstração)"; CreateName = "Taser (Demonstração)"; Prefix = "TAS-DEMO" },
    @{ Name = "Câmera (Demonstração)"; CreateName = "Câmera (Demonstração)"; Prefix = "CAM-DEMO" }
)

$allItems = @(Invoke-SicomatApi -Path "/itens" -Credential $stockAdminCredential)
$availableItems = @(Invoke-SicomatApi -Path "/itens/disponiveis" -Credential $stockAdminCredential)

foreach ($demoMaterial in $demoMaterials) {
    $material = $materials | Where-Object { $_.nome -eq $demoMaterial.Name } | Select-Object -First 1
    if ($null -eq $material -and $demoMaterial.CreateName -ne $demoMaterial.Name) {
        $material = $materials | Where-Object { $_.nome -eq $demoMaterial.CreateName } | Select-Object -First 1
    }
    if ($null -eq $material) {
        $material = Invoke-SicomatApi -Path "/materiais" -Credential $stockAdminCredential -Method POST -Body @{
            nome = $demoMaterial.CreateName
            quantidadeMinima = 0
        }
        $materials += $material
    }

    $availableForMaterial = @($availableItems | Where-Object { $_.nomeMaterial -eq $demoMaterial.Name })
    if ($availableForMaterial.Count -eq 0 -and $demoMaterial.CreateName -ne $demoMaterial.Name) {
        $availableForMaterial = @($availableItems | Where-Object { $_.nomeMaterial -eq $demoMaterial.CreateName })
    }
    $nextNumber = 1
    while ($availableForMaterial.Count -lt 10) {
        if ($nextNumber -gt 99) {
            throw "Não consegui preparar dez itens disponíveis para $($demoMaterial.Name)."
        }
        $assetTag = "{0}-{1:D3}" -f $demoMaterial.Prefix, $nextNumber
        $existingItem = $allItems | Where-Object { $_.numeroPatrimonio -eq $assetTag } | Select-Object -First 1
        if ($null -ne $existingItem) {
            if ($existingItem.nomeMaterial -ne $demoMaterial.Name) {
                throw "O patrimônio fictício $assetTag já está associado a outro material. Não alterei esse item."
            }
        } else {
            $newItem = Invoke-SicomatApi -Path "/materiais/$($material.id)/itens" `
                -Credential $stockAdminCredential -Method POST -Body @{ numeroPatrimonio = $assetTag }
            $allItems += $newItem
            $availableItems += $newItem
        }
        $availableForMaterial = @($availableItems | Where-Object { $_.nomeMaterial -eq $demoMaterial.Name })
        if ($availableForMaterial.Count -eq 0 -and $demoMaterial.CreateName -ne $demoMaterial.Name) {
            $availableForMaterial = @($availableItems | Where-Object { $_.nomeMaterial -eq $demoMaterial.CreateName })
        }
        $nextNumber++
    }
}

$teams = @(Invoke-SicomatApi -Path "/equipes" -Credential $stockAdminCredential)
$team = $teams | Where-Object { $_.nome -in @("1º Pelotão", "2º Pelotão", "3º Pelotão") } | Select-Object -First 1
if ($null -eq $team) {
    $team = $teams | Where-Object { $_.nome -eq "Equipe Alfa (Demonstração)" } | Select-Object -First 1
}
if ($null -eq $team) {
    $team = Invoke-SicomatApi -Path "/equipes" -Credential $stockAdminCredential -Method POST -Body @{
        nome = "Equipe Alfa (Demonstração)"
    }
}

Write-Host ""
Write-Host "Dados de demonstração preparados no setor '$($account.setor)':" -ForegroundColor Green
Write-Host "  Administrador do estoque: DEMO-ESTOQUE / $demoPassword"
Write-Host "  Operador do estoque:     DEMO-OPERADOR / $demoPassword"
Write-Host "  Recebedores:             10 fictícios (matrículas REC-DEMO-01 a REC-DEMO-10; PIN $demoPin)"
Write-Host "  Equipe para o exemplo:   $($team.nome)"
Write-Host "  Materiais:               HT, Tonfa, TPD, Impressora, Taser e Câmera"
Write-Host "  Estoque demo:            10 patrimônios disponíveis por material"
Write-Host ""
Write-Host "Na gravação, entre como DEMO-OPERADOR, crie o empenho, confirme com o PIN e depois registre a devolução."
Write-Host "Essas credenciais são públicas e servem somente para demonstrações locais; não use em rede ou produção."
