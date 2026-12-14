# CardioSense AI - one-time setup for Windows
# Run from the project folder in the VS Code terminal (PowerShell):
#   powershell -ExecutionPolicy Bypass -File .\setup_windows.ps1

$ErrorActionPreference = "Continue"
Set-Location -Path $PSScriptRoot

function Step($text) { Write-Host "`n==> $text" -ForegroundColor Cyan }
function Ok($text)   { Write-Host "    OK  $text" -ForegroundColor Green }
function Fail($text) { Write-Host "    !!  $text" -ForegroundColor Red; exit 1 }

# 1. Python 3.14 (same version the model was trained with)
Step "Checking Python 3.14"
$pyExe = $null; $pyArgs = @()
if (Get-Command py -ErrorAction SilentlyContinue) {
    & py -3.14 --version *> $null
    if ($LASTEXITCODE -eq 0) { $pyExe = "py"; $pyArgs = @("-3.14") }
}
if (-not $pyExe -and (Get-Command python -ErrorAction SilentlyContinue)) {
    $v = (& python --version 2>&1) | Out-String
    if ($v -match "Python 3\.14") { $pyExe = "python" }
}
if (-not $pyExe) { Fail "Python 3.14 not found. Install it (see README), then open a NEW terminal and run this script again." }
Ok ((& $pyExe @pyArgs --version 2>&1) | Out-String).Trim()

# 2. Tesseract OCR
Step "Checking Tesseract OCR"
$tess = Get-Command tesseract -ErrorAction SilentlyContinue
$defaultTess = "C:\Program Files\Tesseract-OCR\tesseract.exe"
if ($tess) { Ok "found on PATH" }
elseif (Test-Path $defaultTess) { Ok "found at $defaultTess" }
else { Write-Host "    !!  Tesseract not found. The app works, but photo/scan upload needs it (see README)." -ForegroundColor Yellow }

# 3. Virtual environment
Step "Creating virtual environment (venv)"
if (-not (Test-Path ".\venv\Scripts\python.exe")) {
    & $pyExe @pyArgs -m venv venv
    Ok "venv created"
} else { Ok "venv already exists" }
$venvPy = ".\venv\Scripts\python.exe"

# 4. Libraries
Step "Installing libraries (this can take several minutes)"
& $venvPy -m pip install --upgrade pip --quiet
& $venvPy -m pip install --timeout 120 --resume-retries 10 -r requirements.txt
if ($LASTEXITCODE -ne 0) { Fail "Library install failed. Check your internet and run this script again (finished downloads are kept)." }
Ok "libraries installed"

# 5. Secret key (.env) - written by Python so the file encoding is correct
Step "Creating .env secret key"
if (-not (Test-Path ".\.env")) {
    & $venvPy -c "import secrets, pathlib; pathlib.Path('.env').write_text('SECRET_KEY=' + secrets.token_hex(32) + '\n', encoding='utf-8')"
    Ok ".env created"
} else { Ok ".env already exists (kept)" }

# 6. Folders
New-Item -ItemType Directory -Force -Path "uploads" | Out-Null

# 7. Self-check
Step "Checking that everything works"
& $venvPy -c "import flask, pandas, sklearn, reportlab, pdfplumber, pytesseract; from utils.predict import predict_risk; r = predict_risk(age=54, gender='male', height_cm=172, weight_kg=86, systolic=150, diastolic=95, cholesterol_mg=245, glucose_mg=105, smoke=True, alcohol=False, active=False); print('    OK  model works, test risk =', r['risk'], '%')"
if ($LASTEXITCODE -ne 0) { Fail "Self-check failed. Send the error above to Claude." }
& $venvPy -c "import utils.ocr, pytesseract; print('    OK  Tesseract', pytesseract.get_tesseract_version())" *> $null
if ($LASTEXITCODE -eq 0) { Ok "OCR (Tesseract) works" }
if ($LASTEXITCODE -ne 0) { Write-Host "    !!  OCR not ready yet (install Tesseract to read photos)." -ForegroundColor Yellow }

Write-Host "`nSetup complete! Start the app with:" -ForegroundColor Green
Write-Host "    .\run_windows.bat" -ForegroundColor White
Write-Host "Then open http://127.0.0.1:5000 in your browser.`n"
