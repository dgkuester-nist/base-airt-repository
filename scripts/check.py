"""Check that the environment is working. Run with: pixi run check"""

from __future__ import annotations

import shutil
import subprocess
import sys

failures = 0


def report(name: str, ok: bool, detail: str = '', required: bool = True):
    global failures
    if ok:
        label = ' ok '
    elif required:
        label = 'FAIL'
        failures += 1
    else:
        label = 'skip'
    print(f'[{label}] {name}' + (f': {detail}' if detail else ''))


def check_python():
    version = '.'.join(str(n) for n in sys.version_info[:3])
    report('Python', sys.version_info[:2] == (3, 9), version)


def check_radio():
    try:
        import SoapySDR
    except Exception as ex:  # noqa: BLE001
        report('SoapySDR', False, f'could not be imported ({ex})')
        return

    report('SoapySDR', True, SoapySDR.getAPIVersion())

    try:
        found = SoapySDR.Device.enumerate({'driver': 'SoapyAIRT'})
    except Exception as ex:  # noqa: BLE001
        report('AirT radio', False, str(ex))
        return

    report('AirT radio', len(found) > 0, 'found' if found else 'not found')


def check_package():
    try:
        import airt_base  # noqa: F401
    except Exception as ex:  # noqa: BLE001
        report('airt_base package', False, str(ex))
    else:
        report('airt_base package', True)


def check_spyder():
    try:
        import spyder
    except Exception as ex:  # noqa: BLE001
        report('Spyder', False, f'could not be imported ({ex})')
    else:
        report('Spyder', True, spyder.__version__)


def check_compiler():
    for tool in ('g++', 'cmake'):
        path = shutil.which(tool)
        if path is None:
            report(tool, False, 'not found')
            continue
        out = subprocess.run(
            [path, '--version'], check=False, capture_output=True, text=True
        )
        lines = out.stdout.splitlines()
        report(tool, out.returncode == 0, lines[0] if lines else '')


def check_gpu():
    try:
        import cupy
    except ImportError:
        report('GPU (cupy)', False, 'not installed in this environment', required=False)
        return

    try:
        total = int(cupy.arange(3).sum())
    except Exception as ex:  # noqa: BLE001
        report('GPU (cupy)', False, str(ex))
    else:
        report('GPU (cupy)', total == 3, cupy.__version__)


if __name__ == '__main__':
    check_python()
    check_radio()
    check_package()
    check_spyder()
    check_compiler()
    check_gpu()

    if failures:
        print(f'\n{failures} check(s) failed.')
        sys.exit(1)
    print('\nEverything looks good.')
