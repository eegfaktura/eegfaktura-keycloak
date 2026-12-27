### Fixed
- **CI also pushes the image with the tag `sha-<short commit>`** (platform#206), like the other components. The preview and
  feature-environment deployments pin exactly this tag; it did not exist, so they could not pull the image.
