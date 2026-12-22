# Outline HaNix application

This repository packages the existing Outline notes service as a registry
application. The app image is pinned to the observed Outline 1.13.0 digest,
verified against the matching public Docker Hub image and bundled in the Nix
package for isolated nodes without external registry access.
The scheduler owns `outline.service` and its loopback-only
`redis-outline.service` companion. Redis AOF files and Outline uploads use the
declared ZFS-backed fleet path; PostgreSQL remains a separate registered
dependency. Secrets are supplied through a SOPS-managed environment file.

The package contains no registry credential or database data.
