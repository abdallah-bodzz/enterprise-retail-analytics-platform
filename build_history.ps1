# ============================================================
#  Enterprise Retail Analytics Platform - Git History Builder
# ============================================================

$ErrorActionPreference = "Stop"

if (-not (Test-Path ".git")) {
    Write-Host "Not a git repo. Run git init first." -ForegroundColor Red
    exit 1
}

function Stage([string[]]$Paths) {
    foreach ($p in $Paths) {
        if (Test-Path $p) {
            git add $p
        } else {
            Write-Host "  skip: $p" -ForegroundColor DarkGray
        }
    }
}

function Commit([string]$Message) {
    $staged = git diff --cached --name-only
    if ($staged) {
        git commit -m $Message
        Write-Host "OK  $Message" -ForegroundColor Green
    } else {
        Write-Host "--  Nothing to commit for: $Message" -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "Building commit history..." -ForegroundColor Cyan
Write-Host ""

Stage @(".gitignore","requirements.txt","LICENSE","CITATION.cff","README.md","sql/00_setup","sql/01_staging")
Commit "1. feat: initialize project with SQL schemas and staging"

Stage @("sql/02_warehouse","sql/06_verify","sql/07_indexes","sql/08_post_deploy","sql/warehouse")
Commit "2. feat: implement warehouse layer with SCD Type 2"

Stage @("sql/03_mart")
Commit "3. feat: build mart star schema for analytics"

Stage @("sql/04_views","sql/05_procedures")
Commit "4. feat: add analytical views and stored procedures"

Stage @("python","notebooks")
Commit "5. feat: create Python analytics layer (ABC + segmentation)"

Stage @("reports")
Commit "6. feat: implement data quality validation framework"

Stage @("powerbi")
Commit "7. feat: build Power BI dashboards (6 pages)"

Stage @("docs/diagrams","docs/DB Schema Diagram.md","docs/Mart Layer Reference.md","docs/Power BI Development Reference Document.md","docs/Power BI Relationship Reference.md")
Commit "8. docs: add architecture diagrams and ERD"

Stage @("docs/data_dictionary.md","docs/project_documentation.md","docs/python_layer_technical_guide.md")
Commit "9. docs: complete project documentation"

Stage @("case_study","odoo")
Commit "10. docs: add business case study and executive report"

$remaining = git status --porcelain
if ($remaining) {
    git add .
    Commit "11. chore: remaining untracked files"
}

Write-Host ""
git log --oneline
Write-Host ""
Write-Host "Done." -ForegroundColor Green
