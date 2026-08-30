# Local Dev Container Features

Each subdirectory is a devcontainer feature (`devcontainer-feature.json` + `install.sh`), referenced from
`devcontainer.json` as `./features/<name>`. Features are the cross-repo reuse unit: consuming repos copy
the feature directory (nothing is published to a registry), so `install.sh` must not depend on this
repo's workspace image.
