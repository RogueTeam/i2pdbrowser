I2Pd Browser for Windows
=====

How to use
-----
Start `StartI2PdBrowser.bat`. The first time it downloads Firefox and the fonts, and adds the settings.

To update, run `build.cmd` in the folder `build`.

Where i2pd comes from
-----
If Podman is available, i2pd runs in its official container. Otherwise `build.cmd` downloads i2pd. Set `I2PD_NO_PODMAN=1` to never use Podman.

Windows can only run one i2pd at a time. If you have your own, close it before you start the browser without Podman.

Programs in the folder `build`
-----
* 7z: http://7-zip.org/
* Curl: https://curl.se/, only used if Windows has none
* CA Root Certificates: https://raw.githubusercontent.com/bagder/ca-bundle/master/ca-bundle.crt
