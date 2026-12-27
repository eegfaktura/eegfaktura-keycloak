# syntax=docker/dockerfile:1
# vfeeg-keycloak EDA backend EEGFaktura
# Copyright (C) 2023  Matthias Poettinger
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as
# published by the Free Software Foundation, either version 3 of the
# License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU Affero General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.
#

FROM quay.io/keycloak/keycloak:26.8.4-0 AS builder

# Enable health and metrics support
ENV KC_HEALTH_ENABLED=true
ENV KC_METRICS_ENABLED=true
# SCIM API (default since 26.8) is not used; switched off as a build option, set in both stages
ENV KC_FEATURES_DISABLED=scim-api

# Configure a database vendor
ENV KC_DB=postgres

WORKDIR /opt/keycloak
RUN /opt/keycloak/bin/kc.sh build

FROM quay.io/keycloak/keycloak:26.8.4-0
LABEL org.vfeeg.vendor="Verein zur Förderung von Erneuerbaren Energiegemeinschaften"
LABEL org.vfeeg.image.authors="eegfaktura@vfeeg.org"
LABEL org.opencontainers.image.vendor="Verein zur Förderung von Erneuerbaren Energiegemeinschaften"
LABEL org.opencontainers.image.authors="eegfaktura@vfeeg.org"
LABEL org.opencontainers.image.title="eegfaktura-keycloak"
LABEL org.opencontainers.image.description="EEG Faktura keycloak auth"
LABEL org.opencontainers.image.licenses=AGPL-3.0
LABEL org.opencontainers.image.source=https://github.com/eegfaktura/eegfaktura-keycloak
LABEL org.opencontainers.image.base.name=quay.io/keycloak/keycloak:26.8.4-0
LABEL description="EEG Faktura keycloak auth"
COPY --from=builder /opt/keycloak/ /opt/keycloak/
COPY themes/ /opt/keycloak/themes/

ENV KC_HEALTH_ENABLED=true
ENV KC_METRICS_ENABLED=true
ENV KC_FEATURES_DISABLED=scim-api
ENV KC_DB=postgres
ENV KC_DB_URL=jdbc:postgresql://eegfaktura-postgresql:5432/keycloak
ENV KEYCLOAK_ADMIN=admin
ENV KC_HOSTNAME_STRICT=false
ENV KC_HTTP_ENABLED=true

# The base image already runs as the keycloak user (uid 1000, group root); stated explicitly so
# the final stage never runs as root by accident.
USER 1000

# ENTRYPOINT/CMD-Split: ENTRYPOINT bleibt das kc.sh-Binary, CMD ist der
# Default-Subcommand. K8s-Manifeste setzen `args:`, was CMD ueberschreibt
# (nicht ENTRYPOINT). So funktioniert k8s args=["start", "--import-realm"]
# -> kc.sh start --import-realm (statt vorher kc.sh start start --import-realm
# das "Unknown option: 'start'" oder doppeltes-start-Augmentation triggert).
ENTRYPOINT ["/opt/keycloak/bin/kc.sh"]
CMD ["start"]

