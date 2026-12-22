@echo off
where php >nul 2>nul
if errorlevel 1 (
  echo PHP tidak ditemukan. Pasang PHP atau tambahkan ke PATH.
  pause
  exit /b 1
)
start "SampahKu PHP Server" /D "%~dp0" php -S 127.0.0.1:8000 -t "%~dp0"
timeout /t 2 /nobreak >nul
start "" "http://127.0.0.1:8000/login.php"
