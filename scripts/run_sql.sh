#!/usr/bin/env bash
# Run a SQL file against the local NovaStore SQL Server container.
# Usage: scripts/run_sql.sh sql/02_create_tables.sql
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH"
set -a; . ./.env; set +a
docker exec -i novastore-sql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -b -W -s " | " < "$1"
