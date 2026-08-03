# DMAG Studio

DMAG Studio is a custom 3D slicer for DMAG printers, built on top of the open-source [OrcaSlicer](https://github.com/SoftFever/OrcaSlicer) project.

## Supported Printers

- DMAG Nova
- DMAG Nova 250
- DMAG Nova 250 Storm
- DMAG Nova Max
- DMAG Nova Mini
- DMAG Pulsar 250
- DMAG Pulsar 300
- DMAG Pulsar 400
- DMAG Pulsar V2 Storm 250
- DMAG Vajra 350
- DMAG Vajra 500

## Download & Installation

Installers are published on the [Releases](https://github.com/Dmag-3d/DMAGStudio/releases) page.

### Windows

1. Download the `.exe` installer from [Releases](https://github.com/Dmag-3d/DMAGStudio/releases).
2. Run the installer. The required C++ runtime is bundled, so no extra installs are needed.

### macOS (Apple Silicon)

1. Download the `.dmg` from [Releases](https://github.com/Dmag-3d/DMAGStudio/releases).
2. Open the `.dmg` and drag **DMAGStudio** into your **Applications** folder.
3. This build is not yet signed with an Apple Developer certificate, so macOS will block it on first launch. To allow it, open **Terminal** and run:

   ```bash
   xattr -cr /Applications/DMAGStudio.app
   ```

   Then open the app normally. This is a one-time step.

   *A signed, one-click version is planned for a future release.*

## Attribution & License

DMAG Studio is a fork of [OrcaSlicer](https://github.com/SoftFever/OrcaSlicer) by SoftFever, itself descended from BambuStudio, PrusaSlicer, and Slic3r. We're deeply grateful to the OrcaSlicer maintainers and community for the engineering that makes this project possible.

In accordance with OrcaSlicer's license, DMAG Studio is distributed under the **GNU Affero General Public License v3.0 (AGPL-3.0)**. See [LICENSE.txt](LICENSE.txt) for the full license text.

## Links & Contact

- **Releases:** https://github.com/Dmag-3d/DMAGStudio/releases
- **Instagram:** [@d_mag_3d](https://instagram.com/d_mag_3d)
- **Email:** dmagwholesale@gmail.com
