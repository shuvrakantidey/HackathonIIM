@echo off
cd /d "%~dp0"
where node >nul 2>nul || (echo Install Node.js from nodejs.org first, then run this again. & pause & exit)
where py >nul 2>nul || (echo Install Python from python.org first, tick "Add to PATH", then run this again. & pause & exit)
py -m pip install -q -r requirements-road-detector.txt
start "Saarthi server" /min cmd /c "node server.js"
start "Road detector" /min cmd /c "py road_detector_server.py"
timeout /t 3 >nul
start "" chrome --app=http://localhost:3000