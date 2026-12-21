# Outline HaNix application

This repository packages the existing Outline notes service as a registry
application. The app image is pinned to the observed Outline 1.13.0 digest.
The scheduler owns the `outline.service` unit; PostgreSQL and Redis are
separate declared dependencies, uploads use the ZFS-backed fleet storage
contract, and secrets are supplied through a SOPS-managed environment file.

The upstream image registry requires authentication. The private fleet must
provide the authorized image to its test nodes before enabling this app; this
repository contains no registry credential or database data.
