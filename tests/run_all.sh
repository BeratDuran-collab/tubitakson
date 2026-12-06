#!/usr/bin/env bash
# Streamlit kurulu olmadan çalışan testler (proje kökünden: bash tests/run_all.sh)
set -e
python3 -m py_compile *.py
python3 tests/test_nlu.py | tail -1
PYTHONPATH=tests/stubs:. python3 tests/test_auth.py | tail -1
python3 tests/test_ecg.py | tail -1
python3 tests/smoke_app.py > /dev/null && echo "smoke OK"
