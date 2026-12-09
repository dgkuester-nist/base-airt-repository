# AirT development starter

A ready-made Python and C++ development environment for the Deepwave AirT, with the Spyder IDE, the radio driver (SoapySDR), GPU packages, and the g++ compiler. One setup script installs everything, adds a Spyder icon to the desktop, and makes the environment active in every new terminal.

## First-time setup

Do this once, on the AirT, with the network connected.

1. Open a terminal (press `Ctrl+Alt+T`).
2. Download this repository and go into its folder:

   ```sh
   cd ~
   git clone https://github.com/dgkuester-nist/base-airt-repository airt-base
   cd airt-base
   ```

3. Run the setup script:

   ```sh
   scripts/setup.sh
   ```

   This downloads several GB, so expect it to take 10 minutes or more. It does not need `sudo`. When it finishes it prints a short list of checks, each marked `ok` or `FAIL`.

4. Close the terminal.

Setup makes three changes outside this folder: it installs the `pixi` tool into `~/.pixi`, adds a marked block to the end of `~/.bashrc` (your original is saved as `~/.bashrc.airt-base.bak`), and creates the desktop icon. `scripts/uninstall.sh` removes the last two.

## Starting Spyder

Either:

- double-click **Spyder (AirT)** on the desktop (the first time, choose "Trust and Launch" if asked), or
- open a new terminal and type `spyder`.

To try the radio, open `examples/capture_iq.py` in Spyder and press `F5`. It captures samples from receive channel 0 and plots their spectrum.

## pixi, if you know conda

The environment is managed by [pixi](https://pixi.sh) instead of conda. It installs the same conda-forge packages, but the environment belongs to this folder: it is described by `pixi.toml` and stored in `.pixi/` here.

| With conda | With pixi, from inside this folder |
|---|---|
| `conda activate myenv` | Nothing: new terminals are already activated. The prompt starts with `(airt-base`. |
| `conda install scikit-learn` | `PIXI_FROZEN=false pixi add scikit-learn` |
| `pip install some-package` | `PIXI_FROZEN=false pixi add --pypi some-package` |
| `conda list` | `pixi list` |
| `conda remove scikit-learn` | `PIXI_FROZEN=false pixi remove scikit-learn` |
| `environment.yml` | `pixi.toml` (what you asked for) and `pixi.lock` (the exact versions installed) |

Do not use `conda install` or `pip install` in this environment; pixi will not know about those packages and may remove them.

Everyday use needs no network connection: terminals and Spyder use the packages already installed, at the exact versions recorded in `pixi.lock`. Adding or removing packages is the exception. It needs the network, and the `PIXI_FROZEN=false` prefix tells pixi it may change the installed versions for that one command.

After adding a package, restart Spyder so it sees the change.

## Your own Python code

- Put modules in `src/airt_base/`. They can be imported from anywhere as `import airt_base`, and edits take effect without reinstalling.
- `src/airt_base/radio.py` has two small functions to start from: `open_radio()` and `capture()`.
- Put scripts wherever you like; `examples/` is a reasonable place.

## C++

The environment includes `g++`, `cmake`, `make`, and `gdb`. A small example in `cpp/` captures samples from the radio:

```sh
pixi run cpp-build    # compile cpp/capture.cpp into build/capture
pixi run cpp-run      # compile if needed, then run it
```

To start your own program, edit `cpp/capture.cpp`, or add more `.cpp` files and list them in `cpp/CMakeLists.txt`. Programs built here use the SoapySDR headers and library from the environment, so run them from a terminal where the environment is active.

## Everyday commands

Run these from inside this folder.

| Command | What it does |
|---|---|
| `pixi run check` | Check that Python, the radio, Spyder, the compiler, and the GPU are working |
| `pixi run example` | Run `examples/capture_iq.py` without Spyder |
| `pixi run spyder` | Start Spyder |
| `git pull` then `pixi install` | Update to the newest version of this repository |
| `scripts/setup.sh` | Repeat the setup; safe to run again at any time |
| `scripts/uninstall.sh` | Remove the `~/.bashrc` block and the desktop icon |

### Without the GPU packages

`scripts/setup.sh nogpu` installs a smaller environment that leaves out cupy, pycuda, and numba. Everything else is identical. Running `scripts/setup.sh` again later switches back to the full environment.

## If something goes wrong

- **The desktop icon does nothing.** Look at `~/.cache/airt-base/spyder.log`, or start Spyder from a terminal with `pixi run spyder` to see the error.
- **The icon shows as a text file, or asks about trust.** Right-click it and choose "Allow Launching" or "Trust and Launch".
- **A new terminal does not show `(airt-base` at the start of the prompt.** Run `scripts/setup.sh` again and open a new terminal.
- **Setup fails while downloading.** Check the network connection and run `scripts/setup.sh` again; it continues where it stopped. On the NIST network, conda-forge downloads are already redirected to a mirror that the firewall allows (`.pixi/config.toml`). If the error mentions certificates or TLS for `pypi.org`, create `~/.config/pixi/config.toml` containing:

  ```toml
  [pypi-config]
  allow-insecure-host = ["pypi.org", "files.pythonhosted.org"]
  ```

- **`pixi run check` reports `AirT radio: not found`.** Another program may be using the radio. Close other Spyder consoles or programs that opened it and try again.

## For maintainers

- The environment only solves on an AirT, because the first channel in `pixi.toml` is a folder on the device (`/opt/deepwave/conda-channels/airstack-conda`). After changing `pixi.toml`, run `PIXI_FROZEN=false pixi install` on an AirT and commit the updated `pixi.lock`.
- Python is fixed at 3.9 and several packages are held at old versions by the Jetson TX2's CUDA 10.2 (see the comments in `pixi.toml`). Spyder 6.0 is the newest series that supports Python 3.9.
- `pixi.toml` declares glibc 2.27 and pins the compiler sysroot to 2.17 so that nothing is selected or built for a newer system than the AirT's Ubuntu 18.04.

## License

This software was developed by employees of the National Institute of Standards and Technology and is in the public domain. See [LICENSE.md](LICENSE.md).
